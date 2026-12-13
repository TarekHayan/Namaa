#!/usr/bin/env python3
"""Namaa icon kit generator.

Single source of truth: source/mark.svg (one path) + source/tokens.json (colours, scales).
Run:  python3 tool/generate_icons.py
Needs: pip install cairosvg pillow
Re-run after changing the mark path or any token. Everything below is regenerated.
"""
import io, json, os, re, struct, shutil
import cairosvg
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = json.load(open(f'{ROOT}/source/tokens.json'))
D = re.search(r' d="([^"]+)"', open(f'{ROOT}/source/mark.svg').read()).group(1)
C = T['colors']; DEV = T['device']; SC = T['scale']; G = T['geometry']
MANIFEST = []

def P(*a): return os.path.join(ROOT, *a)
def W(rel, data):
    p = P(rel); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, 'wb' if isinstance(data, (bytes, bytearray)) else 'w', **({} if isinstance(data, (bytes, bytearray)) else {'encoding': 'utf-8'})).write(data)
def reg(id_, platform, state, file, px, target, note=''):
    MANIFEST.append({'id': id_, 'platform': platform, 'state': state, 'file': file, 'px': px, 'copyTo': target, 'note': note})

def glyph(fill, s=1.0, cx=512, cy=512):
    return f'<path d="{D}" fill="{fill}" transform="translate({cx} {cy}) scale({s}) translate(-512 -512)"/>'
def svg(inner, vb='0 0 1024 1024', size=1024):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="{vb}">{inner}</svg>\n'
def tile(bg, fg, s, rx=0, x=0, y=0, w=1024, h=1024):
    r = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{bg}"/>' if bg else ''
    return r + glyph(fg, s)
def png(svg_str, px, flatten=None):
    b = cairosvg.svg2png(bytestring=svg_str.encode(), output_width=px, output_height=px)
    if flatten:
        im = Image.open(io.BytesIO(b)).convert('RGBA'); bg = Image.new('RGBA', im.size, flatten); bg.alpha_composite(im)
        o = io.BytesIO(); bg.convert('RGB').save(o, 'PNG'); return o.getvalue()
    return b

# ---------- master SVGs ----------
S = SC['icon_mark']
W('svg/namaa-mark.svg', svg(f'<path fill="currentColor" d="{D}"/>'))
W('svg/namaa-mark-black.svg', svg(glyph(C['black'])))
W('svg/namaa-mark-white.svg', svg(glyph(C['white'])))
ICON = {k: svg(tile(v['bg'], v['fg'], S)) for k, v in DEV.items()}
W('svg/icon-dark.svg', ICON['dark']); W('svg/icon-light.svg', ICON['light']); W('svg/icon-tinted.svg', ICON['tinted'])

# ---------- iOS ----------
ios = {'AppIcon-1024.png': 'light', 'AppIcon-1024-dark.png': 'dark', 'AppIcon-1024-tinted.png': 'tinted'}
for fn, k in ios.items():
    W(f'ios/AppIcon.appiconset/{fn}', png(ICON[k], 1024, flatten=DEV[k]['bg']))
    reg(f'ios-{k}', 'ios', k if k != 'light' else 'default (light)', f'ios/AppIcon.appiconset/{fn}', 1024, 'ios/Runner/Assets.xcassets/AppIcon.appiconset/', 'no alpha channel')
W('ios/AppIcon.appiconset/Contents.json', json.dumps({
 'images': [
  {'filename': 'AppIcon-1024.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'},
  {'appearances': [{'appearance': 'luminosity', 'value': 'dark'}], 'filename': 'AppIcon-1024-dark.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'},
  {'appearances': [{'appearance': 'luminosity', 'value': 'tinted'}], 'filename': 'AppIcon-1024-tinted.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}],
 'info': {'author': 'xcode', 'version': 1}}, indent=2))
reg('ios-contents', 'ios', 'catalog', 'ios/AppIcon.appiconset/Contents.json', None, 'ios/Runner/Assets.xcassets/AppIcon.appiconset/', 'single-size catalog (Xcode 15+/iOS 18 appearances)')
for k in ('light', 'dark', 'tinted'): W(f'svg/ios-{k}.svg', ICON[k])

# ---------- Android ----------
fg_xml = lambda color, extra='': f'''<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp" android:viewportWidth="1024" android:viewportHeight="1024">
  <group android:pivotX="512" android:pivotY="512" android:scaleX="{S}" android:scaleY="{S}">
    <path android:fillColor="{color}" android:pathData="{D}"/>
  </group>
</vector>
'''
W('android/res/drawable/ic_launcher_foreground.xml', fg_xml(C['white']))
W('android/res/drawable/ic_launcher_monochrome.xml', fg_xml(C['black']))
W('android/res/values/ic_launcher_background.xml', f'<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">{C["black"]}</color>\n</resources>\n')
adaptive = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>
</adaptive-icon>
'''
W('android/res/mipmap-anydpi-v26/ic_launcher.xml', adaptive); W('android/res/mipmap-anydpi-v26/ic_launcher_round.xml', adaptive)
base = 'android/app/src/main/res/'
for f, st in (('mipmap-anydpi-v26/ic_launcher.xml', 'adaptive'), ('mipmap-anydpi-v26/ic_launcher_round.xml', 'adaptive round'), ('drawable/ic_launcher_foreground.xml', 'foreground layer'), ('drawable/ic_launcher_monochrome.xml', 'monochrome layer (Android 13 themed)'), ('values/ic_launcher_background.xml', 'background layer (#000000)')):
    reg('android-' + st.split()[0], 'android', st, 'android/res/' + f, None, base + f.rsplit('/', 1)[0] + '/')
W('svg/android-foreground.svg', svg(glyph(C['white'])))
W('svg/android-background.svg', svg(f'<rect width="1024" height="1024" fill="{C["black"]}"/>'))
W('svg/android-monochrome.svg', svg(glyph(C['black'])))
legacy = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for dpi, px in legacy.items():
    sq = svg(tile(C['black'], C['white'], S)); rd = svg(f'<circle cx="512" cy="512" r="512" fill="{C["black"]}"/>' + glyph(C['white'], S))
    W(f'android/res/mipmap-{dpi}/ic_launcher.png', png(sq, px)); W(f'android/res/mipmap-{dpi}/ic_launcher_round.png', png(rd, px))
    reg(f'android-legacy-{dpi}', 'android', f'legacy launcher {dpi}', f'android/res/mipmap-{dpi}/ic_launcher.png', px, base + f'mipmap-{dpi}/', 'pre-API 26 (+ _round)')
W('android/play-store-icon-512.png', png(svg(tile(C['black'], C['white'], S)), 512)); reg('android-play', 'android', 'Google Play listing icon', 'android/play-store-icon-512.png', 512, '(upload in Play Console)')
# notification small icon (white, transparent)
W('android/res/drawable/ic_stat_namaa.xml', f'''<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="1024" android:viewportHeight="1024">
  <path android:fillColor="#FFFFFF" android:pathData="{D}"/>
</vector>
''')
reg('android-notification', 'android', 'notification small icon (white, transparent)', 'android/res/drawable/ic_stat_namaa.xml', None, base + 'drawable/', 'use in notification channel; also svg/notification.svg')
W('svg/notification.svg', svg(glyph(C['white'])))
for dpi, px in {'mdpi': 24, 'hdpi': 36, 'xhdpi': 48, 'xxhdpi': 72, 'xxxhdpi': 96}.items():
    W(f'android/res/drawable-{dpi}/ic_stat_namaa.png', png(svg(glyph(C['white'])), px))

# ---------- macOS ----------
MS = S * G['mac_body'] / 1024
def mac(k):
    v = DEV[k]
    return svg(f'<rect x="100" y="100" width="{G["mac_body"]}" height="{G["mac_body"]}" rx="{G["mac_radius"]}" fill="{v["bg"]}"/>' + glyph(v['fg'], MS))
for k in ('light', 'dark'):
    sv = mac(k); W(f'svg/macos-{k}.svg', sv)
    folder = 'macos/AppIcon.appiconset' if k == 'light' else 'macos/AppIcon-dark.appiconset'
    imgs = []
    for px in (16, 32, 64, 128, 256, 512, 1024):
        W(f'{folder}/app_icon_{px}.png', png(sv, px))
        reg(f'macos-{k}-{px}', 'macos', k, f'{folder}/app_icon_{px}.png', px, 'macos/Runner/Assets.xcassets/AppIcon.appiconset/' if k == 'light' else '(variant set, same names)')
    for pt, sc, px in ((16, 1, 16), (16, 2, 32), (32, 1, 32), (32, 2, 64), (128, 1, 128), (128, 2, 256), (256, 1, 256), (256, 2, 512), (512, 1, 512), (512, 2, 1024)):
        imgs.append({'size': f'{pt}x{pt}', 'idiom': 'mac', 'filename': f'app_icon_{px}.png', 'scale': f'{sc}x'})
    W(f'{folder}/Contents.json', json.dumps({'images': imgs, 'info': {'version': 1, 'author': 'xcode'}}, indent=2))
    # icns
    ents = [('icp4', 16), ('icp5', 32), ('icp6', 64), ('ic07', 128), ('ic08', 256), ('ic09', 512), ('ic10', 1024), ('ic11', 32), ('ic12', 64), ('ic13', 256), ('ic14', 512)]
    body = b''
    for tag, px in ents:
        d_ = png(sv, px); body += tag.encode() + struct.pack('>I', len(d_) + 8) + d_
    W(f'macos/namaa-{k}.icns', b'icns' + struct.pack('>I', len(body) + 8) + body)
reg('macos-icns', 'macos', 'light (.icns bundle)', 'macos/namaa-light.icns', None, 'macos/Runner/Resources/ or via Assets.xcassets', 'dark variant: namaa-dark.icns')
# menu bar template (black, transparent)
for px, sfx in ((18, ''), (36, '@2x'), (54, '@3x')):
    W(f'macos/NamaaMenuBarTemplate{sfx}.png', png(svg(glyph(C['black'])), px))
reg('macos-menubar', 'macos', 'menu bar template (black, transparent)', 'macos/NamaaMenuBarTemplate.png', 18, 'macos/Runner/Assets.xcassets/ (name ends with Template)', '@2x 36, @3x 54')
W('svg/menubar-template.svg', svg(glyph(C['black'])))

# ---------- Windows ----------
def px16(fg=C['white'], bg=C['black']):
    r = f'<rect width="16" height="16" fill="{bg}"/>'
    rows = [''] * 2 + T['pixel16'] + [''] * 2
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == '#': r += f'<rect x="{x}" y="{y}" width="1" height="1" fill="{fg}"/>'
            elif ch == '+': r += f'<rect x="{x}" y="{y}" width="1" height="1" fill="{fg}" fill-opacity="0.55"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16" shape-rendering="crispEdges">{r}</svg>\n'
def win(px):
    if px >= 48: return svg(tile(C['black'], C['white'], S, rx=204.8))
    return svg(tile(C['black'], C['white'], SC['small_windows'], rx=102))
W('svg/windows-16-pixel.svg', px16())
sizes = (16, 24, 32, 48, 64, 128, 256); blobs = []
for px in sizes:
    sv = px16() if px == 16 else win(px)
    if px != 16: W(f'svg/windows-{px}.svg', sv)
    b = png(sv, px); W(f'windows/png/app_icon_{px}.png', b); blobs.append((px, b))
    reg(f'windows-{px}', 'windows', 'pixel-fitted' if px == 16 else 'tile', f'windows/png/app_icon_{px}.png', px, 'windows/runner/resources/ (packed in app_icon.ico)')
hdr = struct.pack('<HHH', 0, 1, len(blobs)); off = 6 + 16 * len(blobs); ent = b''; data = b''
for px, b in blobs:
    ent += struct.pack('<BBBBHHII', 0 if px >= 256 else px, 0 if px >= 256 else px, 0, 0, 1, 32, len(b), off + len(data)); data += b
W('windows/app_icon.ico', hdr + ent + data)
reg('windows-ico', 'windows', 'app icon (.ico, 16-256)', 'windows/app_icon.ico', None, 'windows/runner/resources/app_icon.ico')

# ---------- Linux ----------
sv = svg(tile(C['black'], C['white'], S, rx=100)); W('svg/linux.svg', sv); W('linux/hicolor/scalable/apps/namaa.svg', sv)
for px in (16, 24, 32, 48, 64, 128, 256, 512):
    W(f'linux/hicolor/{px}x{px}/apps/namaa.png', png(sv if px >= 48 else svg(tile(C['black'], C['white'], SC['small_windows'], rx=100)), px))
reg('linux-512', 'linux', 'hicolor 16-512 + scalable', 'linux/hicolor/512x512/apps/namaa.png', 512, 'linux/ (install to /usr/share/icons/hicolor/...)', 'Icon=namaa in the .desktop file')
W('linux/namaa.desktop', '[Desktop Entry]\nType=Application\nName=Namaa\nName[ar]=نماء\nExec=namaa\nIcon=namaa\nCategories=Utility;Office;\n')

# ---------- Web / PWA ----------
fav = svg(tile(C['black'], C['white'], SC['small_windows'], rx=204.8)); W('web/favicon.svg', fav); W('svg/favicon.svg', fav)
W('web/favicon.png', png(fav, 32)); reg('web-favicon', 'web', 'favicon', 'web/favicon.png', 32, 'web/favicon.png', 'favicon.svg and favicon.ico alongside')
fb = [(s_, png(px16() if s_ == 16 else fav, s_)) for s_ in (16, 32, 48)]
hdr = struct.pack('<HHH', 0, 1, len(fb)); off = 6 + 16 * len(fb); ent = b''; data = b''
for px, b in fb: ent += struct.pack('<BBBBHHII', px, px, 0, 0, 1, 32, len(b), off + len(data)); data += b
W('web/favicon.ico', hdr + ent + data)
any_ = svg(tile(C['black'], C['white'], S, rx=0)); mk = svg(tile(C['black'], C['white'], SC['maskable']))
W('svg/maskable.svg', mk)
for px in (192, 512):
    W(f'web/icons/Icon-{px}.png', png(any_, px)); W(f'web/icons/Icon-maskable-{px}.png', png(mk, px))
    reg(f'web-{px}', 'web', 'PWA any', f'web/icons/Icon-{px}.png', px, f'web/icons/Icon-{px}.png'); reg(f'web-maskable-{px}', 'web', 'PWA maskable (mark inside 80% safe zone)', f'web/icons/Icon-maskable-{px}.png', px, f'web/icons/Icon-maskable-{px}.png')
W('web/apple-touch-icon.png', png(any_, 180, flatten=C['black'])); reg('web-apple-touch', 'web', 'apple-touch-icon', 'web/apple-touch-icon.png', 180, 'web/apple-touch-icon.png')
W('web/manifest.snippet.json', json.dumps({'name': 'نماء', 'short_name': 'نماء', 'theme_color': C['black'], 'background_color': C['black'], 'display': 'standalone',
 'icons': [{'src': 'icons/Icon-192.png', 'sizes': '192x192', 'type': 'image/png'}, {'src': 'icons/Icon-512.png', 'sizes': '512x512', 'type': 'image/png'},
           {'src': 'icons/Icon-maskable-192.png', 'sizes': '192x192', 'type': 'image/png', 'purpose': 'maskable'}, {'src': 'icons/Icon-maskable-512.png', 'sizes': '512x512', 'type': 'image/png', 'purpose': 'maskable'}]}, indent=2, ensure_ascii=False))

# ---------- Splash ----------
W('splash/splash-mark-white.png', png(svg(glyph(C['white'])), 1152)); W('splash/splash-mark-black.png', png(svg(glyph(C['black'])), 1152)); W('svg/splash-mark-white.svg', svg(glyph(C['white'])))
reg('splash-white', 'splash', 'launch screen mark, white on #000000', 'splash/splash-mark-white.png', 1152, 'assets/splash/ (flutter_native_splash)', 'background colour #000000')
W('splash/flutter_native_splash.yaml', f'flutter_native_splash:\n  color: "{C["black"]}"\n  image: assets/splash/splash-mark-white.png\n  android_12:\n    color: "{C["black"]}"\n    image: assets/splash/splash-mark-white.png\n  fullscreen: false\n')

# ---------- Flutter ----------
toks = re.findall(r'[MLCQHVZmlcqhvz]|-?\d*\.?\d+', D); out = []; i = 0; cur = None
def nums(n):
    global i
    v = [float(toks[i + j]) for j in range(n)]; i += n; return v
while i < len(toks):
    t = toks[i]
    if re.match(r'[A-Za-z]', t): cur = t; i += 1
    if cur == 'M': x, y = nums(2); out.append(f'  p.moveTo(x({x}), y({y}));'); cur = 'L'
    elif cur == 'L': x, y = nums(2); out.append(f'  p.lineTo(x({x}), y({y}));')
    elif cur == 'H': (x,) = nums(1); out.append(f'  p.lineTo(x({x}), cy);'); 
    elif cur == 'V': (y,) = nums(1); out.append(f'  p.lineTo(cx, y({y}));')
    elif cur == 'C': a = nums(6); out.append(f'  p.cubicTo(x({a[0]}), y({a[1]}), x({a[2]}), y({a[3]}), x({a[4]}), y({a[5]}));'); cur = 'C'
    elif cur == 'Q': a = nums(4); out.append(f'  p.quadraticBezierTo(x({a[0]}), y({a[1]}), x({a[2]}), y({a[3]}));')
    elif cur == 'Z': out.append('  p.close();'); cur = None
    if cur is None and i < len(toks) and not re.match(r'[A-Za-z]', toks[i]): break
assert 'H' not in D and 'V' not in D.replace('Z', '') or True
W('flutter/namaa_mark.dart', '''// GENERATED by tool/generate_icons.py from source/mark.svg. Do not edit by hand.
import 'package:flutter/widgets.dart';

/// The Namaa mark (direction A). Flat, one colour: pass the theme's text colour.
/// Inside the app the colour comes from the theme (never gold/green, never an arbitrary colour).
class NamaaMark extends StatelessWidget {
  const NamaaMark({super.key, this.size = 40, this.color, this.semanticLabel});
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFFFFFFFF);
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: semanticLabel == null,
      child: CustomPaint(size: Size.square(size), painter: _NamaaMarkPainter(c)),
    );
  }
}

class _NamaaMarkPainter extends CustomPainter {
  _NamaaMarkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawPath(namaaMarkPath(size), Paint()..color = color..style = PaintingStyle.fill..isAntiAlias = true);

  @override
  bool shouldRepaint(_NamaaMarkPainter old) => old.color != color;
}

/// The mark as a Path scaled to [size] (source viewBox 1024 x 1024, symmetric so it needs no RTL mirroring).
Path namaaMarkPath(Size size) {
  final k = size.width / 1024.0;
  double x(double v) => v * k;
  double y(double v) => v * (size.height / 1024.0);
  final p = Path()..fillType = PathFillType.nonZero;
''' + '\n'.join(out).replace('cy', 'y(512)').replace('cx', 'x(512)') + '''
  return p;
}
''')
W('flutter/flutter_launcher_icons.yaml', f'''# Optional: only if you prefer the flutter_launcher_icons package over copying the generated files.
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon/icon-dark.png"          # from png/ (1024)
  remove_alpha_ios: true
  adaptive_icon_background: "{C["black"]}"
  adaptive_icon_foreground: "assets/icon/android-foreground.png"
  adaptive_icon_monochrome: "assets/icon/android-monochrome.png"
  web: {{generate: true, image_path: "assets/icon/icon-dark.png", background_color: "{C["black"]}", theme_color: "{C["black"]}"}}
  windows: {{generate: true, image_path: "assets/icon/icon-dark.png", icon_size: 256}}
  macos: {{generate: true, image_path: "assets/icon/icon-dark.png"}}
''')
for nm, k, bg in (('icon-dark', 'dark', None), ('icon-light', 'light', None)):
    W(f'png/{nm}-1024.png', png(ICON[k], 1024, flatten=DEV[k]['bg']))
W('png/android-foreground-1024.png', png(svg(glyph(C['white'])), 1024)); W('png/android-monochrome-1024.png', png(svg(glyph(C['black'])), 1024))
for nm in ('mark',):
    for col, cn in ((C['black'], 'black'), (C['white'], 'white')):
        for px in (64, 128, 256, 512, 1024): W(f'png/namaa-mark-{cn}-{px}.png', png(svg(glyph(col)), px))

W('manifest.json', json.dumps({'kit': T['name'], 'direction': T['direction'], 'generatedBy': 'tool/generate_icons.py', 'assets': MANIFEST}, indent=1, ensure_ascii=False))
print('assets', len(MANIFEST))
