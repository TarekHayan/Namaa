import 'package:flutter/material.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';

/// The Focus countdown (`mm:ss` or `h:mm:ss`, Latin digits, always LTR) drawn
/// in fixed-width cells.
///
/// Thmanyah Sans has no tabular figures (`tnum`) and its digits differ in
/// width ("1" is much narrower than "0"), so a plain [Text] shifts sideways
/// each second. Here every digit sits centred in a cell as wide as the widest
/// digit for [style] and the current text scale, and the colon has its own
/// cell, so only the changing digit changes. The semantics are one node with
/// [semanticsLabel]; the drawn characters are excluded.
class FocusCountdownText extends StatelessWidget {
  const FocusCountdownText({
    super.key,
    required this.remaining,
    required this.style,
    required this.semanticsLabel,
  });

  final Duration remaining;
  final TextStyle style;
  final String Function(int wholeMinutes) semanticsLabel;

  /// The displayed string, for example `25:00`.
  String get text => AppCountdownFormat.format(remaining);

  static double _width(String glyph, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: glyph, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    var digitCell = 0.0;
    for (var d = 0; d < 10; d++) {
      final w = _width('$d', style, scaler);
      if (w > digitCell) digitCell = w;
    }
    final colonCell = _width(':', style, scaler);
    final shown = text;
    return Semantics(
      container: true,
      label: semanticsLabel(AppCountdownFormat.spokenMinutes(remaining)),
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final glyph in shown.split(''))
                    SizedBox(
                      width: glyph == ':' ? colonCell : digitCell,
                      child: Text(
                        glyph,
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        style: style,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
