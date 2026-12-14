/// Fixed app-owned owner entry requests. No account or business payload travels
/// through route extras; the route gate still resolves the current owner.
library;

import 'package:flutter/widgets.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';

export 'package:namma_project/core/application/navigation/owner_entry_intent.dart';

final class OwnerEntryIntentScope extends InheritedWidget {
  const OwnerEntryIntentScope({
    super.key,
    required this.intent,
    required super.child,
    this.mapRequest,
    this.projectRequest,
  });

  final OwnerEntryIntent? intent;

  /// The pending request to open the latest map, when there is one.
  final OpenLatestMapRequest? mapRequest;

  /// The pending request to open a project's page in the Tasks tab.
  final OpenProjectRequest? projectRequest;

  static OpenProjectRequest? projectRequestOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<OwnerEntryIntentScope>()
      ?.projectRequest;

  static OpenLatestMapRequest? mapRequestOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<OwnerEntryIntentScope>()
      ?.mapRequest;

  static OwnerEntryIntent? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<OwnerEntryIntentScope>()
      ?.intent;

  @override
  bool updateShouldNotify(OwnerEntryIntentScope oldWidget) =>
      intent != oldWidget.intent ||
      mapRequest != oldWidget.mapRequest ||
      projectRequest != oldWidget.projectRequest;
}
