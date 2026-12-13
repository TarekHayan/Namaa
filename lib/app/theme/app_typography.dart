import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show Bidi;

import 'app_colors.dart';

const String kProjectFontFamily = 'ThmanyahSans';

/// The approved type scale (Claude Design tokens board). Every new screen and
/// shared widget picks one of these by name instead of a literal size.
enum AppTextRole {
  /// 32 / 40, bold: a world's name on its welcome, large numbers.
  display,

  /// 24 / 32, bold: page titles.
  title,

  /// 20 / 28, bold: section and sheet headings.
  heading,

  /// 16 / 24, regular: body text.
  body,

  /// 16 / 24, bold: list item titles, emphasized body.
  bodyStrong,

  /// 14 / 20, medium: labels, meta lines, secondary text.
  label,

  /// 14 / 20, bold: chips, buttons, tab labels.
  labelStrong,

  /// 12 / 16, medium: captions and the bottom-bar labels.
  caption,

  /// 12 / 16, bold: tags, badges and group labels.
  captionStrong,
}

abstract final class AppTypography {
  /// Width adjusts the layout hierarchy; the user's text scale still applies
  /// independently through Flutter's MediaQuery text scaler.
  static double scaleForWidth(double width) {
    if (width < 360) return 0.95;
    if (width < 600) return 1;
    if (width < 1024) return 1.05;
    return 1.10;
  }

  static TextTheme textTheme(AppColors colors, double width) {
    final scale = scaleForWidth(width);
    TextStyle style(double size, FontWeight weight, {double height = 1.35}) =>
        TextStyle(
          fontFamily: kProjectFontFamily,
          fontSize: size * scale,
          fontWeight: weight,
          height: height,
          color: colors.textPrimary,
        );

    return TextTheme(
      displayLarge: style(42, FontWeight.w800, height: 1.15),
      displayMedium: style(36, FontWeight.w800, height: 1.18),
      displaySmall: style(32, FontWeight.w800, height: 1.2),
      headlineLarge: style(30, FontWeight.w800, height: 1.2),
      headlineMedium: style(26, FontWeight.w800, height: 1.22),
      headlineSmall: style(22, FontWeight.w800, height: 1.25),
      titleLarge: style(20, FontWeight.w700, height: 1.3),
      titleMedium: style(17, FontWeight.w700, height: 1.3),
      titleSmall: style(15, FontWeight.w700, height: 1.3),
      bodyLarge: style(16, FontWeight.w400),
      bodyMedium: style(14, FontWeight.w400),
      bodySmall: style(12, FontWeight.w400),
      labelLarge: style(14, FontWeight.w700, height: 1.2),
      labelMedium: style(12, FontWeight.w700, height: 1.2),
      labelSmall: style(11, FontWeight.w700, height: 1.2),
    );
  }

  /// A style at an exact design size: only the size, weight, color and line
  /// height. The font family comes from the theme, and the user's text scale
  /// still applies through the ambient `MediaQuery`. Unlike the text theme it
  /// does not follow the width breakpoints.
  static TextStyle fixed(
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.5,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  /// The text direction of user-entered text, taken from its first strong
  /// character, so mixed Arabic and Latin text keeps a readable direction.
  /// Text with no strong character keeps [fallback].
  static TextDirection directionFor(String text, TextDirection fallback) {
    if (Bidi.startsWithRtl(text)) return TextDirection.rtl;
    if (Bidi.startsWithLtr(text)) return TextDirection.ltr;
    return fallback;
  }

  /// The style of [role] in [color]. The font family comes from the theme and
  /// the user's text scale still applies through the ambient `MediaQuery`.
  static TextStyle role(AppTextRole role, Color color) =>
      _roles[role]!.copyWith(color: color);

  /// The base font size of [role].
  static double fontSizeOf(AppTextRole role) => _roles[role]!.fontSize!;

  /// Tight line height for compact segmented controls.
  static const double compactLineHeight = 1.3;

  /// The style of [role] in the theme's primary text color.
  static TextStyle style(BuildContext context, AppTextRole role) =>
      AppTypography.role(role, AppColors.of(context).textPrimary);

  static const Map<AppTextRole, TextStyle> _roles = {
    AppTextRole.display: TextStyle(
      fontSize: 32,
      height: 40 / 32,
      fontWeight: FontWeight.w700,
    ),
    AppTextRole.title: TextStyle(
      fontSize: 24,
      height: 32 / 24,
      fontWeight: FontWeight.w700,
    ),
    AppTextRole.heading: TextStyle(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: FontWeight.w700,
    ),
    AppTextRole.body: TextStyle(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w400,
    ),
    AppTextRole.bodyStrong: TextStyle(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w700,
    ),
    AppTextRole.label: TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w500,
    ),
    AppTextRole.labelStrong: TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w700,
    ),
    AppTextRole.caption: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w500,
    ),
    AppTextRole.captionStrong: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w700,
    ),
  };
}

class AppText extends StatelessWidget {
  const AppText(
    this.value, {
    super.key,
    this.role = AppTextRole.body,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String value;
  final AppTextRole role;
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => Text(
    value,
    style: AppTypography.style(context, role).copyWith(color: color),
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}
