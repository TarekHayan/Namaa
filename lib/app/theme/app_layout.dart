import 'package:flutter/widgets.dart';

/// How the app shell lays out navigation at a window width.
enum AppNavigationLayout {
  /// Below [AppLayout.railBreakpoint]: the bottom bar.
  bottomBar,

  /// From [AppLayout.railBreakpoint] up to [AppLayout.sideBarBreakpoint].
  rail,

  /// From [AppLayout.sideBarBreakpoint]: the side bar (expanded by default).
  sideBar,
}

/// Layout breakpoints and widths shared by every screen. A redesign changes
/// them here, once.
abstract final class AppLayout {
  /// The width from which a screen uses its wide layout: forms open as
  /// dialogs instead of bottom sheets, and readers show keyboard hints.
  static const double wideBreakpoint = 720;

  /// The readable column width on wide windows.
  static const double columnMaxWidth = 720;

  /// Window width below which Habit layout switches to compact stacking.
  static const double habitCompactWidth = 340;

  /// From this width the bottom bar gives way to the rail.
  static const double railBreakpoint = 600;

  /// From this width the rail gives way to the side bar.
  static const double sideBarBreakpoint = 1100;

  /// From this width two-column desktop layouts apply (e.g. Focus card ring sizing).
  static const double desktopBreakpoint = 1024;

  /// Window width below which the Focus primary button spans the full card width.
  static const double focusCompactWidth = 340;

  /// Window width below which 200% scaled text expands the Focus primary button.
  static const double focusScaledCompactWidth = 520;

  /// Window width below which 200% scaled text stacks Focus history rows.
  static const double focusHistoryStackWidth = 400;

  /// Start-column width of the two-column desktop Focus layout.
  static const double focusDesktopLeftWidth = 460;

  /// The bottom bar's height (five equal slots).
  static const double bottomBarHeight = 72;

  /// The expanded side bar's width.
  static const double sideBarWidth = 280;

  /// The rail's (and the collapsed side bar's) width.
  static const double railWidth = 72;

  /// A world's header and its tab strip.
  static const double worldHeaderHeight = 56;
  static const double worldTabsHeight = 48;

  /// The «إنجاز» overview v2: widest container, compact stacking threshold,
  /// page paddings (phone, 1024, desktop), grid gaps and column flex weights.
  static const double overviewMaxWidth = 1040;
  static const double overviewCompactWidth = 360;
  static const double overviewScaledCompactWidth = 480;
  static const double overviewPaddingPhoneH = 16;
  static const double overviewPaddingPhoneTop = 16;
  static const double overviewPaddingPhoneBottom = 32;
  static const double overviewPadding1024H = 24;
  static const double overviewPadding1024Top = 20;
  static const double overviewPadding1024Bottom = 32;
  static const double overviewPaddingDesktopH = 32;
  static const double overviewPaddingDesktopTop = 24;
  static const double overviewPaddingDesktopBottom = 40;
  static const double overviewColumnGapDesktop = 28;
  static const double overviewColumnGap1024 = 22;
  static const double overviewSectionGap = 22;
  static const double overviewSectionGapDesktop = 26;
  static const int overviewTodayFlex = 11;
  static const int overviewSecondaryFlex = 10;
  static const double overviewNumbersGridGap = 12;

  /// A small confirmation dialog's largest width.
  static const double compactDialogMaxWidth = 340;

  /// An intro pop-up's card: its widest on a phone (it keeps
  /// [AppSpacing.s4] to the window edges), and its width from the middle
  /// layout up.
  static const double introCardPhone = 358;
  static const double introCardWide = 540;

  /// A dialog's largest width and its distance from the window edges.
  static const double dialogMaxWidth = 520;
  static const double dialogInset = 40;

  /// A form or details side panel on wide windows (the task and habit sheets).
  static const double sidePanelWidth = 440;

  /// A form sheet as a dialog: its width, its tallest height, and a phone
  /// bottom sheet's share of the window height.
  static const double sheetDialogWidth = 560;
  static const double sheetDialogMaxHeight = 860;
  static const double tallSheetHeightFactor = 0.92;
  static const double habitSheetHeightFactor = 0.88;

  /// Content-sized picker sheet geometry on phones and dialogs.
  static const double pickerDialogWidth = 480;

  /// Below this width the two «خريطة جديدة» options stack instead of sitting
  /// side by side.
  static const double mapChoiceRowMinWidth = 320;
  static const double pickerPhoneMaxHeightFactor = 0.9;
  static const double pickerDialogMaxHeightFactor = 0.8;

  /// Page padding: phone, middle, wide.
  static const double pagePaddingPhone = 20;
  static const double pagePaddingMiddle = 24;
  static const double pagePaddingWide = 40;

  /// Whether the window is wide enough for the wide layout.
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideBreakpoint;

  /// The navigation layout for a window [width].
  static AppNavigationLayout navigationFor(double width) =>
      width >= sideBarBreakpoint
      ? AppNavigationLayout.sideBar
      : width >= railBreakpoint
      ? AppNavigationLayout.rail
      : AppNavigationLayout.bottomBar;

  /// The page padding for a window [width].
  static double pagePaddingFor(double width) => switch (navigationFor(width)) {
    AppNavigationLayout.bottomBar => pagePaddingPhone,
    AppNavigationLayout.rail => pagePaddingMiddle,
    AppNavigationLayout.sideBar => pagePaddingWide,
  };
}
