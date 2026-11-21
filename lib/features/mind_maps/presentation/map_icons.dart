import 'package:flutter/widgets.dart';
import 'package:namma_project/app/theme/app_icons.dart';

/// The ids of the icon an idea can show, in the picker's order. A new choice
/// stores one of these (or [mapIconNone]).
const List<String> kMapIconChoices = [
  'target',
  'flag',
  'sparkle',
  'list',
  'calendar',
  'clock',
  'home',
  'text',
  'tag',
  'sun',
  'moon',
  'globe',
  'user',
  'pencil',
  'check',
  'maps',
];

/// The stored id of an idea with no icon.
const String mapIconNone = 'none';

/// What earlier maps stored, each drawn with the nearest current icon. The
/// stored value stays until the person picks another icon. The default icon
/// of every new idea, `idea`, is among them.
const Map<String, String> _legacyIcons = {
  'book': 'text',
  'code': 'text',
  'sparkles': 'sparkle',
  'star': 'sparkle',
  'lightbulb': 'sparkle',
  'idea': 'sparkle',
  'compass': 'globe',
  'layers': 'list',
  'briefcase': 'tag',
  'heart': 'user',
  'zap': 'sun',
  'folder': 'list',
  'award': 'check',
  'rocket': 'flag',
  'coffee': 'sun',
  'task': 'check',
  'note': 'text',
};

/// The id of the current icon a stored [id] stands for: the id itself when it
/// is current, the nearest current icon for an old id, and the default sparkle
/// for anything unknown. [mapIconNone] stays as it is.
String canonicalMapIcon(String id) {
  if (id == mapIconNone || kMapIconChoices.contains(id)) return id;
  return _legacyIcons[id] ?? 'sparkle';
}

/// The glyph of a stored icon [id], or null when the idea has no icon.
IconData? mapIconData(String id) => switch (canonicalMapIcon(id)) {
  'target' => AppIcons.target,
  'flag' => AppIcons.deadline,
  'sparkle' => AppIcons.sparkle,
  'list' => AppIcons.list,
  'calendar' => AppIcons.calendar,
  'clock' => AppIcons.time,
  'home' => AppIcons.home,
  'text' => AppIcons.text,
  'tag' => AppIcons.category,
  'sun' => AppIcons.theme,
  'moon' => AppIcons.qiyam,
  'globe' => AppIcons.globe,
  'user' => AppIcons.user,
  'pencil' => AppIcons.edit,
  'check' => AppIcons.check,
  'maps' => AppIcons.mindMaps,
  _ => null,
};
