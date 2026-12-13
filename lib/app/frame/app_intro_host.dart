/// Shows a world's intros when the user navigates: the welcome when a world
/// is entered, a tab's card when the tab is opened.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';

import '../l10n/generated/app_localizations.dart';
import '../widgets/app_intro_dialog.dart';
import 'app_frame_destinations.dart';
import 'app_intro_content.dart';

/// Watches the frame's [location] and shows the intro that belongs to a
/// navigation, over the page (which keeps loading behind the scrim).
///
/// - Entering a world through the navigation shows that world's welcome, if
///   it has one and it was not dismissed.
/// - Opening a tab of the world shows that tab's card, if it has one and it
///   was not dismissed.
/// - Never two at once: when the welcome shows, the landing tab's card is
///   skipped for this visit.
/// - Nothing shows when the same page comes back (a sheet closing, the map
///   editor closing) or when the frame rebuilds, because the location did not
///   change; nor on the first location of a session, nor while a full-screen
///   page (the map editor) is up.
///
/// Each intro shows every time until its own «لا تعرض هذا مرة أخرى» was
/// ticked when it closed. Without a [store] nothing shows.
class AppIntroHost extends StatefulWidget {
  const AppIntroHost({
    super.key,
    required this.location,
    required this.store,
    required this.fullScreen,
    required this.child,
  });

  /// The path of the page on screen.
  final String location;

  /// Where the dismissed intros are remembered; null turns intros off.
  final IntroStorePort? store;

  /// How many full-screen pages are up; an intro neither opens nor stays
  /// while there is one.
  final ValueListenable<int> fullScreen;
  final Widget child;

  @override
  State<AppIntroHost> createState() => _AppIntroHostState();
}

class _AppIntroHostState extends State<AppIntroHost> {
  bool _open = false;

  /// The open intro, so a full-screen page can close it.
  AppIntroHandle? _handle;

  @override
  void initState() {
    super.initState();
    widget.fullScreen.addListener(_fullScreenChanged);
  }

  @override
  void didUpdateWidget(AppIntroHost old) {
    super.didUpdateWidget(old);
    if (!identical(old.fullScreen, widget.fullScreen)) {
      old.fullScreen.removeListener(_fullScreenChanged);
      widget.fullScreen.addListener(_fullScreenChanged);
    }
    if (old.location != widget.location) {
      final target = widget.location;
      final from = AppFrameDestinations.worldFor(old.location);
      final to = AppFrameDestinations.worldFor(target);
      if (to == null) return;
      final entered = from?.world != to.world;
      // What the user was on (the tab or slot they used) is read now, before
      // the pages change under it.
      final opener = FocusManager.instance.primaryFocus;
      // After this frame, so the page is already on its way.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) =>
            unawaited(_present(to, target, entered: entered, opener: opener)),
      );
    }
  }

  @override
  void dispose() {
    widget.fullScreen.removeListener(_fullScreenChanged);
    super.dispose();
  }

  void _fullScreenChanged() {
    if (widget.fullScreen.value == 0) return;
    _handle?.dismiss();
  }

  /// Whether this navigation still stands and nothing is in the way.
  bool _ready(String target) =>
      mounted &&
      !_open &&
      widget.location == target &&
      widget.fullScreen.value == 0;

  Future<void> _present(
    AppFrameWorld frame,
    String target, {
    required bool entered,
    required FocusNode? opener,
  }) async {
    final store = widget.store;
    final intro = AppIntroContent.of(frame.world);
    if (store == null || intro == null || !_ready(target)) return;
    final l = FoundationLocalizations.of(context);
    if (entered && !await store.isDismissed(intro.welcomeId)) {
      if (!_ready(target) || !mounted) return;
      await _show(
        intro,
        intro.welcome(l, frame),
        id: intro.welcomeId,
        store: store,
        opener: opener,
      );
      return;
    }
    final card = intro.cards[target];
    if (card == null || await store.isDismissed(intro.cardId(target))) return;
    if (!_ready(target) || !mounted) return;
    // The strings are read again: the language may have changed meanwhile.
    final strings = FoundationLocalizations.of(context);
    await _show(
      intro,
      [card(strings)],
      id: intro.cardId(target),
      store: store,
      opener: opener,
    );
  }

  Future<void> _show(
    AppWorldIntro intro,
    List<AppIntroPage> pages, {
    required String id,
    required IntroStorePort store,
    required FocusNode? opener,
  }) async {
    _open = true;
    final handle = showAppIntro(
      context: context,
      world: intro.world,
      pages: pages,
      labels: AppIntroContent.labels(
        FoundationLocalizations.of(context),
        intro,
      ),
    );
    _handle = handle;
    final ticked = await handle.closed;
    _handle = null;
    if (ticked) await store.dismiss([id]);
    await handle.gone;
    _open = false;
    // Focus returns to what opened the intro, when it is still there.
    if (opener != null && opener.context?.mounted == true) {
      opener.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
