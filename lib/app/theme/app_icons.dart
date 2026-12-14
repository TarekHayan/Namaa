/// Namaa's icon set (Lucide: 24 px grid, 2 px stroke, round caps).
///
/// Widgets name an icon by its role here, never a Lucide or Material glyph
/// directly, so the icon set can change in one place. Directional icons use
/// the `Dir` variants, which mirror in right-to-left text.
library;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_world.dart';

abstract final class AppIcons {
  /// The icon of a world (navigation, covers, side-bar group headers).
  static IconData world(AppWorld world) => switch (world) {
    AppWorld.home => home,
    AppWorld.achieve => achieve,
    AppWorld.serenity => serenity,
    AppWorld.balance => balance,
    AppWorld.wellbeing => wellbeing,
  };

  // Worlds and navigation.
  static const IconData home = LucideIcons.house;
  static const IconData achieve = LucideIcons.squareCheckBig;
  static const IconData serenity = LucideIcons.mosque;
  static const IconData balance = LucideIcons.scale;
  static const IconData wellbeing = LucideIcons.activity;
  static const IconData more = LucideIcons.ellipsis;
  static const IconData preferences = LucideIcons.slidersHorizontal;
  static const IconData sideBarCollapse = LucideIcons.panelLeftCloseDir;
  static const IconData sideBarExpand = LucideIcons.panelLeftOpenDir;
  static const IconData notFound = LucideIcons.compass;

  // Achieve tools.
  static const IconData overview = LucideIcons.layoutDashboard;
  static const IconData tasks = LucideIcons.listChecks;
  static const IconData matrix = LucideIcons.grid2x2;
  static const IconData habits = LucideIcons.repeat2;
  static const IconData mindMaps = LucideIcons.network;
  static const IconData focus = LucideIcons.hourglass;

  // Serenity tools.
  static const IconData prayer = LucideIcons.sunrise;
  static const IconData adhkar = LucideIcons.bookOpen;
  static const IconData qiyam = LucideIcons.moon;
  static const IconData quran = LucideIcons.bookMarked;
  static const IconData counters = LucideIcons.hash;

  // Actions.
  static const IconData add = LucideIcons.plus;
  static const IconData minus = LucideIcons.minus;
  static const IconData search = LucideIcons.search;
  static const IconData check = LucideIcons.check;
  static const IconData menu = LucideIcons.ellipsisVertical;
  static const IconData delete = LucideIcons.trash2;
  static const IconData close = LucideIcons.x;
  static const IconData edit = LucideIcons.pencil;
  static const IconData copy = LucideIcons.copy;
  static const IconData undo = LucideIcons.undo2;
  static const IconData redo = LucideIcons.redo2;
  static const IconData play = LucideIcons.play;
  static const IconData pause = LucideIcons.pause;
  static const IconData reset = LucideIcons.rotateCcw;
  static const IconData skip = LucideIcons.skipForwardDir;
  static const IconData soundOn = LucideIcons.volume2;
  static const IconData soundOff = LucideIcons.volumeX;
  static const IconData focusTimer = LucideIcons.timer;
  static const IconData breakTimer = LucideIcons.coffee;
  static const IconData unlink = LucideIcons.unlink;
  static const IconData sync = LucideIcons.refreshCw;
  static const IconData offline = LucideIcons.cloudOff;
  static const IconData dragHandle = LucideIcons.gripVertical;

  /// Takes a view to the whole screen (the Focus full-screen timer).
  static const IconData fullscreen = LucideIcons.maximize;

  /// Leaves the whole-screen view.
  static const IconData exitFullscreen = LucideIcons.minimize;

  /// Opens a list below a field.
  static const IconData expand = LucideIcons.chevronDown;

  /// Points to the end of the line (a row that opens something).
  static const IconData chevronForward = LucideIcons.chevronRightDir;

  /// Points to the start of the line (an in-page back link).
  static const IconData back = LucideIcons.arrowRightDir;

  /// The back link's arrow in left-to-right text (points left) and in
  /// right-to-left text (points right): toward where the line starts. Plain
  /// icons, so they never mirror a second time.
  static const IconData backLtr = LucideIcons.arrowLeft;
  static const IconData backRtl = LucideIcons.arrowRight;

  // Values and states.
  static const IconData calendar = LucideIcons.calendar;
  static const IconData time = LucideIcons.clock;
  static const IconData reminder = LucideIcons.bell;
  static const IconData duration = LucideIcons.hourglass;
  static const IconData deadline = LucideIcons.flag;
  static const IconData link = LucideIcons.link;
  static const IconData streak = LucideIcons.flame;
  static const IconData locked = LucideIcons.lock;
  static const IconData list = LucideIcons.list;
  static const IconData text = LucideIcons.alignLeftDir;
  static const IconData category = LucideIcons.tag;
  static const IconData target = LucideIcons.target;
  static const IconData sparkle = LucideIcons.sparkles;
  static const IconData alert = LucideIcons.circleAlert;
  static const IconData info = LucideIcons.info;
  static const IconData theme = LucideIcons.sun;

  // Priorities (the Eisenhower matrix): do first, plan, delegate, ignore.
  static const IconData priorityDo = LucideIcons.zap;
  static const IconData prioritySchedule = LucideIcons.target;
  static const IconData priorityDelegate = LucideIcons.arrowRightDir;
  static const IconData priorityEliminate = LucideIcons.archive;

  /// Folds a list that «عرض الكل» opened.
  static const IconData collapse = LucideIcons.chevronUp;

  // Projects (011).
  /// A project.
  static const IconData project = LucideIcons.folderOpen;

  /// A note inside a project.
  static const IconData note = LucideIcons.stickyNote;

  /// A sub-task of a project (a branch).
  static const IconData branch = LucideIcons.listTree;

  /// Moves a row under a sub-task.
  static const IconData moveInto = LucideIcons.cornerDownRight;
}
