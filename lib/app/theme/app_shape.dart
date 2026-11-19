/// Namaa's shape and spacing tokens. Widgets use these names, never literal
/// radii or gaps, so a redesign changes them here, once.
library;

import 'package:flutter/widgets.dart';

/// Corner radii: one value per role.
abstract final class AppRadii {
  /// Tags, tooltips, key caps.
  static const double sm = 8;

  /// Navigation items, buttons, inputs, chips' inner tray.
  static const double md = 12;

  /// Cards and rows.
  static const double lg = 16;

  /// Sheets, dialogs, large covers.
  static const double xl = 24;

  /// Pills and round markers.
  static const double full = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));

  /// The top corners of a bottom sheet.
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Spacing on a 4 px base.
abstract final class AppSpacing {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;
}

/// Fixed control sizes.
abstract final class AppSizes {
  /// The smallest touch target.
  static const double touchTarget = 48;

  /// The visible height of a filter chip (inside a [touchTarget] tap area).
  static const double chip = 36;

  /// The refined button heights: small, medium, large.
  static const double buttonSmall = 48;
  static const double buttonMedium = 52;
  static const double buttonLarge = 58;

  /// The completion button of a task row.
  static const double completeButton = 52;

  /// Icon sizes.
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double icon = 24;
  static const double iconLg = 28;

  /// The square icon tile of a side-bar group header.
  static const double worldTileSm = 28;

  /// The icon tile on a world cover (phone, wide).
  static const double worldTile = 36;
  static const double worldTileLg = 48;

  /// The drag handle at the top of a bottom sheet.
  static const double sheetHandleWidth = 40;
  static const double sheetHandleHeight = 4;

  /// The pill behind a navigation icon (bottom bar and rail).
  static const double navPillWidth = 56;
  static const double navPillHeight = 32;

  /// A collapsed side bar's world group line.
  static const double groupLineWidth = 24;

  /// The "coming soon" dot on a navigation icon.
  static const double soonDot = 6;

  /// The active-tab indicator under a world tab.
  static const double tabIndicator = 3;
}
