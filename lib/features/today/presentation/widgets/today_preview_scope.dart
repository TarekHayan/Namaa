import 'package:flutter/widgets.dart';

import '../dashboard_preview_data.dart';

/// How Home's sample cards open the page of a section that is not built yet
/// (or a section's own page). The app decides where each feature lives; Home
/// only names the feature.
class TodayPreviewScope extends InheritedWidget {
  const TodayPreviewScope({
    super.key,
    required this.onOpen,
    required super.child,
  });

  final ValueChanged<DashboardPreviewFeature> onOpen;

  /// Opens [feature]'s page; does nothing outside a scope.
  static void open(BuildContext context, DashboardPreviewFeature feature) =>
      context.getInheritedWidgetOfExactType<TodayPreviewScope>()?.onOpen(
        feature,
      );

  @override
  bool updateShouldNotify(TodayPreviewScope oldWidget) =>
      onOpen != oldWidget.onOpen;
}
