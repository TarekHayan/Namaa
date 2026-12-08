import 'dart:ui';

/// Turns SVG path data (`M10 2 L12 5 ...`) into a [Path], so the world
/// symbols and scenes drawn on the design canvas can be painted with the
/// theme's colors instead of being shipped as images.
///
/// It reads the commands M, L, H, V, C, S, Q, A and Z in absolute and relative
/// form, with the implicit repetition of a command's arguments. The arc flags
/// must be written as separate numbers (`a8 8 0 1 0 0 16`), which is how the
/// design's data is written.
abstract final class AppSvgPath {
  static final Map<String, Path> _cache = {};
  static final RegExp _token = RegExp(
    r'[MmLlHhVvCcSsQqAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
  );

  /// The path of [data]. Results are cached by their text: a path is shared,
  /// so a caller must not change it.
  static Path parse(String data) =>
      _cache.putIfAbsent(data, () => _build(data));

  static Path _build(String data) {
    final tokens = _token.allMatches(data).map((m) => m.group(0)!).toList();
    final path = Path();
    var i = 0;
    var x = 0.0;
    var y = 0.0;
    var startX = 0.0;
    var startY = 0.0;
    // The last cubic control point, for the smooth command.
    double? lastCx;
    double? lastCy;
    String? command;

    double next() => double.parse(tokens[i++]);
    bool isNumber() => i < tokens.length && !_isCommand(tokens[i]);

    while (i < tokens.length) {
      if (_isCommand(tokens[i])) command = tokens[i++];
      if (command == null) break;
      final relative = command == command.toLowerCase();
      switch (command.toUpperCase()) {
        case 'Z':
          path.close();
          x = startX;
          y = startY;
          lastCx = lastCy = null;
          continue;
        case 'M':
          var first = true;
          while (isNumber()) {
            final nx = next() + (relative ? x : 0);
            final ny = next() + (relative ? y : 0);
            if (first) {
              path.moveTo(nx, ny);
              startX = nx;
              startY = ny;
              first = false;
            } else {
              path.lineTo(nx, ny);
            }
            x = nx;
            y = ny;
          }
          // Extra pairs after a move are line-tos of the same kind.
          command = relative ? 'l' : 'L';
          lastCx = lastCy = null;
        case 'L':
          while (isNumber()) {
            x = next() + (relative ? x : 0);
            y = next() + (relative ? y : 0);
            path.lineTo(x, y);
          }
          lastCx = lastCy = null;
        case 'H':
          while (isNumber()) {
            x = next() + (relative ? x : 0);
            path.lineTo(x, y);
          }
          lastCx = lastCy = null;
        case 'V':
          while (isNumber()) {
            y = next() + (relative ? y : 0);
            path.lineTo(x, y);
          }
          lastCx = lastCy = null;
        case 'C':
          while (isNumber()) {
            final x1 = next() + (relative ? x : 0);
            final y1 = next() + (relative ? y : 0);
            final x2 = next() + (relative ? x : 0);
            final y2 = next() + (relative ? y : 0);
            final nx = next() + (relative ? x : 0);
            final ny = next() + (relative ? y : 0);
            path.cubicTo(x1, y1, x2, y2, nx, ny);
            lastCx = x2;
            lastCy = y2;
            x = nx;
            y = ny;
          }
        case 'S':
          while (isNumber()) {
            final x1 = lastCx == null ? x : 2 * x - lastCx;
            final y1 = lastCy == null ? y : 2 * y - lastCy;
            final x2 = next() + (relative ? x : 0);
            final y2 = next() + (relative ? y : 0);
            final nx = next() + (relative ? x : 0);
            final ny = next() + (relative ? y : 0);
            path.cubicTo(x1, y1, x2, y2, nx, ny);
            lastCx = x2;
            lastCy = y2;
            x = nx;
            y = ny;
          }
        case 'Q':
          while (isNumber()) {
            final x1 = next() + (relative ? x : 0);
            final y1 = next() + (relative ? y : 0);
            final nx = next() + (relative ? x : 0);
            final ny = next() + (relative ? y : 0);
            path.quadraticBezierTo(x1, y1, nx, ny);
            x = nx;
            y = ny;
          }
          lastCx = lastCy = null;
        case 'A':
          while (isNumber()) {
            final rx = next();
            final ry = next();
            final rotation = next();
            final large = next() != 0;
            final sweep = next() != 0;
            final nx = next() + (relative ? x : 0);
            final ny = next() + (relative ? y : 0);
            if (rx == 0 || ry == 0) {
              path.lineTo(nx, ny);
            } else {
              path.arcToPoint(
                Offset(nx, ny),
                radius: Radius.elliptical(rx.abs(), ry.abs()),
                rotation: rotation,
                largeArc: large,
                clockwise: sweep,
              );
            }
            x = nx;
            y = ny;
          }
          lastCx = lastCy = null;
        default:
          i++;
      }
    }
    return path;
  }

  static bool _isCommand(String token) =>
      token.length == 1 && RegExp('[A-Za-z]').hasMatch(token);
}
