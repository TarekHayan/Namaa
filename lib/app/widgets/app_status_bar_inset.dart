import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Keeps the whole app below the phone's status bar (the clock, the notch,
/// the notifications) on every phone, Android or iOS, without any page
/// having to think about it. The strip above takes the app's background.
/// Below it the top inset is zero, so a page or header never adds it again.
class AppStatusBarInset extends StatelessWidget {
  const AppStatusBarInset({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.of(context).background,
    child: SafeArea(bottom: false, left: false, right: false, child: child),
  );
}
