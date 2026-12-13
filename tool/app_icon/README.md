# The Namaa mark and app icon

One source for the mark and every platform's app icon.

- `source/mark.svg`: the mark, one path on a 1024 view box (a «ن» shaped
  like a bowl with a leaf growing above it).
- `source/tokens.json`: the icon colors, the mark's scale per platform and the
  16 px pixel map.
- `tool/generate_icons.py`: writes every size and format from the two files
  above into this folder. The outputs are not tracked (see `.gitignore`).

The icon follows the device: a black background with a white mark when the
device is dark, the inverse when it is light. iOS switches by itself between
its default, dark and tinted icons. Android does not switch with dark mode; it
keeps the black icon and has a monochrome layer for Android 13 themed icons.
macOS, Windows and Linux use the black icon.

## Change the mark or its colors

1. Edit `source/mark.svg` (the `d` attribute) or `source/tokens.json`.
2. Generate (Python 3):

   ```
   pip install cairosvg pillow
   python tool/generate_icons.py
   ```

3. Copy what the app uses:

   | Generated | In the project |
   |---|---|
   | `ios/AppIcon.appiconset/*` | `ios/Runner/Assets.xcassets/AppIcon.appiconset/` |
   | `android/res/mipmap-*/ic_launcher*.png`, `mipmap-anydpi-v26/*.xml`, `drawable/ic_launcher_foreground.xml`, `drawable/ic_launcher_monochrome.xml`, `values/ic_launcher_background.xml` | the same folders under `android/app/src/main/res/` |
   | `macos/AppIcon-dark.appiconset/*.png` | `macos/Runner/Assets.xcassets/AppIcon.appiconset/` (keep its `Contents.json`) |
   | `windows/app_icon.ico` | `windows/runner/resources/app_icon.ico` |

4. If the path changed, update the path data in
   `lib/app/widgets/app_namaa_mark.dart` (`namaaMarkPath`), which draws the
   same mark inside the app in the theme's color.

The generator also writes files the app does not use yet (splash, web,
notification and macOS menu bar icons). They are not copied until the app has
those features.

Never outline, stretch, shade, add a gradient to the mark, or color it outside
the theme.
