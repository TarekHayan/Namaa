// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class FoundationLocalizationsAr extends FoundationLocalizations {
  FoundationLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'نماء';

  @override
  String get todayTitle => 'اليوم';

  @override
  String get todayXp => 'نقاط اليوم';

  @override
  String get todayOpen => 'المتبقي';

  @override
  String get todayCompleted => 'المكتمل';

  @override
  String get todayStreak => 'سلسلة الإنجاز';

  @override
  String get todayDoFirst => 'ابدأ بالأهم';

  @override
  String get todayOverdue => 'المتأخر';

  @override
  String get todayNoTasks => 'لا توجد مهام مجدولة اليوم';

  @override
  String get todayNoHabits => 'لا توجد عادات مستحقة اليوم';

  @override
  String get todayShowMore => 'عرض المزيد';

  @override
  String get todayLoading => 'جارٍ تحميل هذا القسم…';

  @override
  String get todaySourceUnavailable => 'هذا القسم غير متاح الآن.';

  @override
  String get todayOutdated => 'المعلومات المعروضة قديمة. حاول مجددًا لتحديثها.';

  @override
  String get todayPreferences => 'التفضيلات';

  @override
  String get todayLanguage => 'اللغة';

  @override
  String get todayEnglish => 'English';

  @override
  String get todayArabic => 'العربية';

  @override
  String get foundationReady => 'نماء جاهز';

  @override
  String get foundationBootstrapRecoverable =>
      'تعذر إكمال بدء نماء. حاول مرة أخرى.';

  @override
  String get foundationBootstrapBlocking => 'تعذر بدء نماء بأمان.';

  @override
  String get foundationLocaleRecoverable => 'تعذر حفظ تفضيل اللغة.';

  @override
  String get foundationRouteUnavailable => 'هذا المسار غير متاح.';

  @override
  String get foundationPlatformRecoverable => 'تعذر التحقق من قدرة هذه المنصة.';

  @override
  String get foundationGenericFailure => 'يحتاج نماء إلى معالجة قبل المتابعة.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get tasksSignInRequired => 'سجّل الدخول للوصول إلى مهامك.';

  @override
  String get tasksTitle => 'المهام';

  @override
  String get tasksEmptyHint =>
      'اكتب أول مهمة في الحقل أعلاه واضغط Enter، أو افتح النموذج الكامل.';

  @override
  String get tasksFilterToday => 'اليوم';

  @override
  String get tasksFilterAll => 'الكل';

  @override
  String get tasksFilterCompleted => 'المكتملة';

  @override
  String get tasksCategoryFilter => 'التصنيف';

  @override
  String get taskCategoryWork => 'عمل';

  @override
  String get taskCategoryStudy => 'دراسة';

  @override
  String get taskCategoryPersonal => 'شخصي';

  @override
  String get taskCategoryHealth => 'صحة';

  @override
  String get taskCategorySpiritual => 'إيماني';

  @override
  String get taskCategoryFinance => 'مالي';

  @override
  String get taskCategoryOther => 'أخرى';

  @override
  String get quadrantUrgentImportant => 'عاجل ومهم';

  @override
  String get quadrantNotUrgentImportant => 'مهم وغير عاجل';

  @override
  String get quadrantUrgentNotImportant => 'عاجل وغير مهم';

  @override
  String get quadrantNotUrgentNotImportant => 'غير عاجل وغير مهم';

  @override
  String get quadrantDo => 'افعل أولاً';

  @override
  String get quadrantSchedule => 'خطط له';

  @override
  String get quadrantDelegate => 'فوّض';

  @override
  String get quadrantEliminate => 'تجاهل';

  @override
  String get taskCreate => 'مهمة جديدة';

  @override
  String get taskEdit => 'تعديل المهمة';

  @override
  String get taskDelete => 'حذف';

  @override
  String get taskComplete => 'إنجاز';

  @override
  String get taskReopen => 'إعادة الفتح';

  @override
  String taskCompletedAt(String timestamp) {
    return 'اكتملت في $timestamp';
  }

  @override
  String get taskSave => 'حفظ';

  @override
  String get taskCancel => 'إلغاء';

  @override
  String get taskMoreDetails => 'تفاصيل إضافية';

  @override
  String get taskTitleLabel => 'العنوان';

  @override
  String get taskTitleHint => 'ما الذي ترغب في إنجازه اليوم؟';

  @override
  String get taskDescriptionLabel => 'الوصف';

  @override
  String get taskDescriptionHint => 'اختياري';

  @override
  String get taskDurationLabel => 'المدة التقديرية';

  @override
  String get taskDurationUnit => 'دقيقة';

  @override
  String get taskDurationNone => 'بلا مدة';

  @override
  String get taskDurationMinus => 'إنقاص 5 دقائق';

  @override
  String get taskDurationPlus => 'إضافة 5 دقائق';

  @override
  String get taskScheduledDateLabel => 'التاريخ المجدول';

  @override
  String get taskScheduledTimeLabel => 'الوقت';

  @override
  String get taskDeadlineLabel => 'الموعد النهائي';

  @override
  String get taskDeadlineTimeLabel => 'وقت الموعد النهائي';

  @override
  String get taskClear => 'مسح';

  @override
  String get taskCategoryLabel => 'التصنيف';

  @override
  String get taskQuadrantLabel => 'الأولوية';

  @override
  String get taskTitleRequired => 'العنوان مطلوب';

  @override
  String get taskDurationInvalid => 'يجب أن تكون المدة إيجابية';

  @override
  String taskDurationSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $count جلسة تركيز',
      many: '≈ $count جلسة تركيز',
      few: '≈ $count جلسات تركيز',
      two: '≈ جلستا تركيز',
      one: '≈ جلسة تركيز واحدة',
    );
    return '$_temp0';
  }

  @override
  String get taskFocusSetupTitle => 'إعداد التركيز';

  @override
  String get taskFocusSetupNeedDuration => 'حدّد المدة الأول';

  @override
  String get taskFocusSetupClamped => 'اتظبط وقت التركيز على مدة المهمة';

  @override
  String get taskFocusSetupFocus => 'وقت التركيز';

  @override
  String get taskFocusSetupShortBreak => 'الاستراحة القصيرة';

  @override
  String get taskFocusSetupLongBreak => 'الاستراحة الطويلة';

  @override
  String get taskFocusSetupEvery => 'استراحة طويلة بعد كل … جلسات';

  @override
  String taskFocusSetupRangeError(int min, int max) {
    return 'أدخل رقمًا من $min إلى $max';
  }

  @override
  String taskFocusSetupMinus(String name) {
    return 'إنقاص · $name';
  }

  @override
  String taskFocusSetupPlus(String name) {
    return 'زيادة · $name';
  }

  @override
  String get tasksEmpty => 'لا توجد مهام حتى الآن';

  @override
  String get tasksFailure => 'تعذّر تحميل المهام.';

  @override
  String get tasksConflictNotice => 'اختلفت نسختان من مهمة واحدة بين أجهزتك.';

  @override
  String get tasksLoading => 'جارٍ تحميل المهام…';

  @override
  String get tasksQuickAdd => 'أضف مهمة…';

  @override
  String get tasksQuickAddButton => 'إضافة';

  @override
  String get tasksQuickAddDetails => 'مهمة بتفاصيل كاملة';

  @override
  String get tasksFilters => 'تصفية المهام';

  @override
  String tasksTodayHeading(String date) {
    return 'اليوم · $date';
  }

  @override
  String tasksProgress(int done, int total) {
    return '$done من $total مكتملة';
  }

  @override
  String get tasksCompletedToday => 'مكتملة اليوم';

  @override
  String tasksEarlierDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة من أيام سابقة',
      many: '$count مهمة من أيام سابقة',
      few: '$count مهام من أيام سابقة',
      two: 'مهمتان من أيام سابقة',
      one: 'مهمة واحدة من أيام سابقة',
    );
    return '$_temp0';
  }

  @override
  String get tasksSyncing => 'جارٍ المزامنة…';

  @override
  String get tasksSyncFailed =>
      'تعذّرت المزامنة؛ تغييراتك محفوظة على هذا الجهاز وستُعاد المحاولة تلقائيًا.';

  @override
  String get tasksConflictView => 'عرض الاختلافات';

  @override
  String get tasksConflictsTitle => 'اختلافات المزامنة';

  @override
  String get tasksConflictsBack => 'العودة إلى المهام';

  @override
  String get tasksConflictEntry => 'مهمة';

  @override
  String get tasksConflictActive => 'النسخة النشطة';

  @override
  String get tasksConflictSaved => 'النسخة المحفوظة';

  @override
  String get tasksConflictsFooter => 'للعرض فقط؛ لا يوجد إجراء.';

  @override
  String get tasksAllDone => 'أنجزت كل مهام اليوم';

  @override
  String get tasksAllDoneBody => 'يوم مرتب. خذ استراحة، أو جهّز شيئًا للغد.';

  @override
  String get tasksCompletedEmpty => 'لا مهام مكتملة بعد';

  @override
  String get tasksCompletedEmptyBody => 'تظهر هنا المهام التي تنجزها.';

  @override
  String tasksCategoryEmptyToday(String category) {
    return 'لا مهام في «$category» اليوم';
  }

  @override
  String tasksCategoryEmpty(String category) {
    return 'لا مهام في «$category»';
  }

  @override
  String get tasksClearCategory => 'مسح التصنيف';

  @override
  String get tasksMatrixEmpty => 'لا مهام مفتوحة';

  @override
  String get tasksMatrixEmptyBody => 'أضف مهمة وحدد أولويتها لتظهر هنا.';

  @override
  String tasksMatrixQuadrantEmpty(String name) {
    return 'لا مهام في «$name»';
  }

  @override
  String get tasksMatrixAddHere => 'أضف مهمة هنا';

  @override
  String tasksMatrixAddIn(String name) {
    return 'أضف مهمة في «$name»';
  }

  @override
  String tasksMatrixMore(int count) {
    return '+ $count أخرى';
  }

  @override
  String tasksMatrixShowAll(int count) {
    return 'عرض الكل ($count)';
  }

  @override
  String get tasksMatrixAll => 'الكل';

  @override
  String get tasksMatrixAllTasks => 'كل المهام';

  @override
  String get tasksMatrixBack => 'العودة إلى المصفوفة';

  @override
  String get tasksMatrixTileEmpty => 'لا مهام';

  @override
  String get tasksMatrixQuietDoFirst => 'أنجزت الأهم. خذ نفسًا.';

  @override
  String get tasksMatrixQuietSchedule => 'لا شيء ينتظر التخطيط.';

  @override
  String get tasksMatrixQuietDelegate => 'لا شيء للتفويض.';

  @override
  String get tasksMatrixQuietEliminate => 'كل شيء نظيف.';

  @override
  String get tasksMatrixEmptyQuiet => 'اضغط + لإضافة مهمة هنا';

  @override
  String get tasksMatrixShowLess => 'إخفاء';

  @override
  String tasksMatrixQuickAddHint(String name) {
    return 'أضف إلى «$name»';
  }

  @override
  String get tasksMatrixUrgent => 'عاجل';

  @override
  String get tasksMatrixNotUrgent => 'غير عاجل';

  @override
  String get tasksMatrixImportant => 'مهم';

  @override
  String get tasksMatrixNotImportant => 'غير مهم';

  @override
  String tasksMatrixDropHere(String name) {
    return 'أفلت هنا لنقلها إلى «$name»';
  }

  @override
  String get tasksFailureBody => 'مهامك محفوظة على هذا الجهاز؛ حاول مرة أخرى.';

  @override
  String get taskSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String get taskStaleDay =>
      'بدأ يوم جديد فتحدّثت القائمة، ولم يُحفظ الإنجاز. حاول مرة أخرى.';

  @override
  String taskToastCompletedXp(int xp) {
    return 'أحسنت! +$xp XP';
  }

  @override
  String get taskToastCompleted => 'اكتملت المهمة';

  @override
  String get taskUndo => 'تراجع';

  @override
  String get tasksMoreActions => 'إجراءات أخرى';

  @override
  String get tasksSideTasks => 'مهام';

  @override
  String get tasksSideProjects => 'مشاريع';

  @override
  String get tasksSideLabel => 'عرض المهام أو المشاريع';

  @override
  String get tasksNewProject => 'مشروع جديد';

  @override
  String get preferencesCompletionSounds => 'أصوات الإنجاز';

  @override
  String get taskNoDate => 'بلا تاريخ';

  @override
  String get taskEditAction => 'تعديل';

  @override
  String get taskMovePriority => 'نقل الأولوية';

  @override
  String get taskCompleteAction => 'إنجاز المهمة';

  @override
  String get taskPointsKept =>
      'نقاط الإنجاز تبقى محفوظة، ولا تتكرر عند الإنجاز مرة أخرى.';

  @override
  String get taskChangedElsewhere =>
      'تغيّرت هذه المهمة على جهاز آخر. تعديلاتك هنا باقية، و«حفظ» يعتمدها.';

  @override
  String taskTodayDay(String day) {
    return 'اليوم، $day';
  }

  @override
  String get taskNoTime => 'بلا وقت';

  @override
  String get taskNoDeadline => 'بلا موعد';

  @override
  String get taskDeadlineBeforeStart => 'الموعد النهائي لازم يكون بعد البداية';

  @override
  String get taskDeadlineClearedBeforeStart =>
      'اتشال الموعد النهائي لأنه بقى قبل البداية، اختار موعد جديد';

  @override
  String get taskMoreDetailsHint => 'الوصف، الموعد، المدة';

  @override
  String get taskDeleteTask => 'حذف المهمة';

  @override
  String get taskDeleteQuestion => 'حذف هذه المهمة؟';

  @override
  String get taskDiscardQuestion => 'تجاهل التغييرات؟';

  @override
  String get taskDiscard => 'تجاهل';

  @override
  String get taskKeepEditing => 'متابعة التعديل';

  @override
  String get taskSaving => 'جارٍ الحفظ…';

  @override
  String get taskClose => 'إغلاق';

  @override
  String taskMinutesShort(int count) {
    return '$count د';
  }

  @override
  String taskFocusStatsMeta(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions جلسة',
      many: '$sessions جلسة',
      few: '$sessions جلسات',
      two: 'جلستان',
      one: 'جلسة',
    );
    return '$_temp0 · $minutes د';
  }

  @override
  String get taskFocusStatsTitle => 'التركيز';

  @override
  String get taskOpenProject => 'فتح المشروع';

  @override
  String taskFocusStatsLast(String when) {
    return 'آخر جلسة: $when';
  }

  @override
  String taskDeadlineMeta(String when) {
    return 'الموعد النهائي $when';
  }

  @override
  String taskOverdueWeekday(String weekday) {
    return 'من يوم $weekday';
  }

  @override
  String taskOverdueDate(String date) {
    return 'من $date';
  }

  @override
  String taskOverdueDeadline(String time) {
    return 'انتهى الموعد $time';
  }

  @override
  String get tasksDayPattern => 'EEEE d MMMM';

  @override
  String taskDayTime(String day, String time) {
    return '$day، $time';
  }

  @override
  String taskXpBadge(int xp) {
    return '+$xp XP';
  }

  @override
  String get habitsTitle => 'العادات';

  @override
  String get habitsSignInRequired => 'سجّل الدخول للوصول إلى عاداتك.';

  @override
  String get habitsCreate => 'عادة جديدة';

  @override
  String get habitEdit => 'تعديل العادة';

  @override
  String get habitsEmpty => 'لا توجد عادات بعد';

  @override
  String get habitsEmptyHint => 'ابدأ بعادة صغيرة واحدة، يكفي أن تتكرر.';

  @override
  String get habitsLoading => 'جارٍ تحميل العادات…';

  @override
  String get habitsLoadFailure => 'تعذّر تحميل العادات.';

  @override
  String get habitsLoadFailureBody =>
      'عاداتك محفوظة على هذا الجهاز؛ حاول مرة أخرى.';

  @override
  String get habitsSyncing => 'جارٍ المزامنة…';

  @override
  String get habitsSyncFailed =>
      'تعذّرت المزامنة؛ تغييراتك محفوظة على هذا الجهاز وستُعاد المحاولة تلقائيًا.';

  @override
  String get habitsConflictNotice => 'اختلفت نسختان من عادة واحدة بين أجهزتك.';

  @override
  String get habitsConflictView => 'عرض الاختلافات';

  @override
  String get habitsConflictsTitle => 'اختلافات المزامنة';

  @override
  String get habitsConflictsBack => 'العودة إلى العادات';

  @override
  String get habitsConflictEntry => 'عادة';

  @override
  String get habitsConflictActive => 'النسخة النشطة';

  @override
  String get habitsConflictSaved => 'النسخة المحفوظة';

  @override
  String get habitsConflictsFooter => 'للعرض فقط؛ لا يوجد إجراء.';

  @override
  String get habitsSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String habitsSummary(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'أنجزت $done من $total عادة مطلوبة اليوم',
      many: 'أنجزت $done من $total عادة مطلوبة اليوم',
      few: 'أنجزت $done من $total عادات مطلوبة اليوم',
      two: 'أنجزت $done من عادتين مطلوبتين اليوم',
      one: 'أنجزت $done من عادة واحدة مطلوبة اليوم',
    );
    return '$_temp0';
  }

  @override
  String get habitsNoneDue => 'لا عادات مطلوبة اليوم';

  @override
  String get habitsAllDone => 'أنجزت كل عادات اليوم';

  @override
  String habitOfTotal(int total) {
    return 'من $total';
  }

  @override
  String get habitsGroupDue => 'مطلوبة اليوم';

  @override
  String get habitsGroupNotDue => 'غير مطلوبة اليوم';

  @override
  String habitStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سلسلة $count يوم',
      many: 'سلسلة $count يومًا',
      few: 'سلسلة $count أيام',
      two: 'سلسلة يومين',
      one: 'سلسلة يوم واحد',
      zero: 'سلسلة 0 أيام',
    );
    return '$_temp0';
  }

  @override
  String get habitStreakStartsToday => 'السلسلة تبدأ اليوم';

  @override
  String habitRowLine(String days, String streak) {
    return '$days · $streak';
  }

  @override
  String get habitEveryDay => 'كل يوم';

  @override
  String get habitEveryDaySentence => 'كل يوم';

  @override
  String habitDayRange(String from, String to) {
    return '$from–$to';
  }

  @override
  String habitDayRangeSentence(String from, String to) {
    return '$from إلى $to';
  }

  @override
  String get habitDaySeparator => '، ';

  @override
  String get habitMonday => 'الاثنين';

  @override
  String get habitTuesday => 'الثلاثاء';

  @override
  String get habitWednesday => 'الأربعاء';

  @override
  String get habitThursday => 'الخميس';

  @override
  String get habitFriday => 'الجمعة';

  @override
  String get habitSaturday => 'السبت';

  @override
  String get habitSunday => 'الأحد';

  @override
  String habitWeekdayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'الاثنين',
      'tue': 'الثلاثاء',
      'wed': 'الأربعاء',
      'thu': 'الخميس',
      'fri': 'الجمعة',
      'sat': 'السبت',
      'sun': 'الأحد',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String habitWeekdayLetter(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'ن',
      'tue': 'ث',
      'wed': 'ر',
      'thu': 'خ',
      'fri': 'ج',
      'sat': 'س',
      'sun': 'ح',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get habitCheckIn => 'سجّل اليوم';

  @override
  String get habitUndoCheckIn => 'التراجع عن إنجاز اليوم';

  @override
  String get habitUndoOne => 'التراجع عن زيادة واحدة';

  @override
  String get habitAddOne => 'زِد واحدًا  ⁦+1⁩';

  @override
  String get habitDoneButton => 'تم';

  @override
  String get habitPlusOne => 'زيادة 1';

  @override
  String get habitMinusOne => 'إنقاص 1';

  @override
  String get habitPlusFive => 'زيادة 5';

  @override
  String get habitReset => 'تصفير';

  @override
  String habitCountOf(int count, int target) {
    return '$count من $target';
  }

  @override
  String habitCountToday(int count, int target) {
    return '$count من $target اليوم';
  }

  @override
  String get habitNotCheckedIn => 'لم تُسجّل اليوم بعد';

  @override
  String habitNotDueLine(String days) {
    return 'غير مطلوبة اليوم · $days';
  }

  @override
  String get habitClose => 'إغلاق';

  @override
  String get habitSave => 'حفظ';

  @override
  String get habitSaving => 'جارٍ الحفظ…';

  @override
  String get habitCancel => 'إلغاء';

  @override
  String get habitDiscardQuestion => 'تجاهل التغييرات؟';

  @override
  String get habitDiscard => 'تجاهل';

  @override
  String get habitKeepEditing => 'متابعة التعديل';

  @override
  String get habitChangedElsewhere =>
      'تغيّرت هذه العادة على جهاز آخر. تعديلاتك هنا باقية، و«حفظ» يعتمدها.';

  @override
  String get habitToday => 'اليوم';

  @override
  String get habitDoneToday => 'تم اليوم';

  @override
  String get habitNameLabel => 'اسم العادة';

  @override
  String get habitNamePlaceholder => 'مثال: قراءة 10 صفحات';

  @override
  String get habitNameRequired => 'اكتب اسم العادة';

  @override
  String get habitDaysLabel => 'أيام التكرار';

  @override
  String get habitDaysRequired => 'اختر يومًا واحدًا على الأقل';

  @override
  String get habitScheduleNote =>
      'تغيير الأيام يبدأ جدولًا جديدًا من اليوم؛ الأيام الماضية تبقى على جدولها القديم.';

  @override
  String get habitTargetLabel => 'الهدف اليومي';

  @override
  String get habitTargetDecreaseTen => 'إنقاص 10';

  @override
  String get habitTargetDecrease => 'إنقاص';

  @override
  String get habitTargetIncrease => 'زيادة';

  @override
  String get habitTargetIncreaseTen => 'زيادة 10';

  @override
  String get habitTargetInvalid => 'اكتب هدفًا من 1 إلى 9999';

  @override
  String get habitTargetHelp =>
      'الهدف 1 يعني إنجاز اليوم مرة واحدة، وما فوقه عدّاد.';

  @override
  String get habitTargetFixed =>
      'يُحدَّد الهدف عند إنشاء العادة ولا يتغير بعدها.';

  @override
  String habitTargetPerDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count في اليوم',
      one: 'مرة واحدة في اليوم',
    );
    return '$_temp0';
  }

  @override
  String habitPerDaySentence(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count في اليوم',
      one: 'مرة واحدة في اليوم',
    );
    return '$_temp0';
  }

  @override
  String get habitReminderLabel => 'وقت التذكير (اختياري)';

  @override
  String get habitReminderNone => 'بلا وقت';

  @override
  String get habitReminderClear => 'مسح الوقت';

  @override
  String get habitReminderNote =>
      'الإشعارات غير مفعّلة بعد. سيُحفظ الوقت المختار لتفعيلها لاحقًا.';

  @override
  String get habitHistory => 'السجل والسلسلة';

  @override
  String get habitCurrentStreak => 'السلسلة الحالية';

  @override
  String get habitNoCompletedDays => 'لا توجد أيام مكتملة بعد';

  @override
  String get habitLegendDone => 'مكتمل';

  @override
  String get habitLegendOpen => 'مطلوب ولم يكتمل';

  @override
  String get habitLegendNotDue => 'غير مطلوب';

  @override
  String get habitLegendToday => 'اليوم';

  @override
  String habitCellLabel(String date, String state) {
    return '$date، $state';
  }

  @override
  String habitStarted(String days, String perDay) {
    return 'بدأت العادة: $days، $perDay';
  }

  @override
  String habitDaysChanged(String days, String previous) {
    return 'تغيّرت الأيام إلى $days (كانت $previous)';
  }

  @override
  String habitFromDate(String date) {
    return 'من $date';
  }

  @override
  String get habitDatePattern => 'EEEE d MMMM';

  @override
  String get habitDeleteAction => 'حذف العادة';

  @override
  String get habitDeleteQuestion => 'حذف هذه العادة؟';

  @override
  String get habitDeleteConfirmPrompt => 'حذف العادة وسجلها؟';

  @override
  String get habitDeleteConfirm => 'حذف';

  @override
  String get habitKeepAction => 'إبقاء العادة';

  @override
  String get mindMapsTitle => 'الخرائط الذهنية';

  @override
  String get mindMapsCreate => 'خريطة جديدة';

  @override
  String get mindMapsSearch => 'ابحث في الخرائط';

  @override
  String get mindMapsClearSearch => 'مسح البحث';

  @override
  String get mindMapsEmptyLibrary => 'لا توجد خرائط بعد. أنشئ خريطتك الأولى.';

  @override
  String get mindMapsEmptyHint =>
      'رتّب فكرة كبيرة في عقد صغيرة، واربطها بمهامك.';

  @override
  String mindMapsEmptySearch(String query) {
    return 'لا توجد خرائط تطابق «$query».';
  }

  @override
  String get mindMapsEmptySearchHint => 'جرّب كلمة أخرى من العنوان أو الوصف.';

  @override
  String get mindMapsLoading => 'جارٍ تحميل الخرائط…';

  @override
  String get mindMapsLoadFailure => 'تعذر تحميل الخرائط. حاول مرة أخرى.';

  @override
  String get mindMapsRetry => 'إعادة المحاولة';

  @override
  String get mindMapsNotFound => 'هذه الخريطة لم تعد متاحة.';

  @override
  String get mindMapsSignInRequired => 'سجّل الدخول للوصول إلى خرائطك الذهنية.';

  @override
  String get mindMapSaveFailed => 'تعذر حفظ التعديل. حاول مرة أخرى.';

  @override
  String mindMapEditedToday(String time) {
    return 'عُدّلت اليوم $time';
  }

  @override
  String get mindMapEditedYesterday => 'عُدّلت أمس';

  @override
  String mindMapEditedOn(String date) {
    return 'عُدّلت $date';
  }

  @override
  String get mindMapCardMenu => 'إجراءات أخرى';

  @override
  String get mindMapRename => 'تغيير الاسم';

  @override
  String get mindMapEditDescription => 'تعديل الوصف';

  @override
  String get mindMapDuplicate => 'نسخ الخريطة';

  @override
  String get mindMapDelete => 'حذف';

  @override
  String get mindMapDuplicated => 'نُسخت الخريطة';

  @override
  String mindMapDeleteMapQuestion(String title) {
    return 'حذف «$title»؟';
  }

  @override
  String get mindMapDeleteMapBody => 'ستُحذف الخريطة وكل أفكارها.';

  @override
  String get mindMapDeleteLinkedMapBody =>
      'الخريطة مرتبطة بمشروع. يمكنك حذفها وحدها ويبقى المشروع بكل مهامه، أو حذف الاثنين معًا.';

  @override
  String get mindMapDeleteLinkedMapBoth => 'حذف الخريطة والمشروع';

  @override
  String get mindMapDeleteLinkedMapOnly => 'حذف الخريطة فقط';

  @override
  String get mindMapCancel => 'إلغاء';

  @override
  String get mindMapSyncing => 'جارٍ المزامنة…';

  @override
  String get mindMapSyncFailed =>
      'تعذّرت المزامنة؛ تغييراتك محفوظة على هذا الجهاز وستُعاد المحاولة تلقائيًا.';

  @override
  String get mindMapLibraryConflictNotice =>
      'اختلفت نسختان من خريطة واحدة بين أجهزتك.';

  @override
  String get mindMapEditorConflictNotice =>
      'اختلفت نسختان من هذه الخريطة بين أجهزتك.';

  @override
  String get mindMapConflictView => 'عرض الاختلافات';

  @override
  String get mindMapConflictsTitle => 'اختلافات المزامنة';

  @override
  String get mindMapConflictsBackLibrary => 'العودة إلى الخرائط';

  @override
  String get mindMapConflictsBackEditor => 'العودة إلى الخريطة';

  @override
  String get mindMapConflictEntry => 'خريطة';

  @override
  String get mindMapConflictActive => 'النسخة النشطة';

  @override
  String get mindMapConflictSaved => 'النسخة المحفوظة';

  @override
  String get mindMapConflictsFooter => 'للعرض فقط؛ لا يوجد إجراء.';

  @override
  String get mindMapSheetCreate => 'خريطة جديدة';

  @override
  String get mindMapSheetEdit => 'الخريطة';

  @override
  String get mindMapTitleLabel => 'عنوان الخريطة';

  @override
  String get mindMapTitleHint => 'مثال: خطة الموقع الجديد';

  @override
  String get mindMapTitleRequired => 'اكتب عنوانًا للخريطة';

  @override
  String get mindMapDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get mindMapDescriptionHint => 'عمّ تدور هذه الخريطة؟';

  @override
  String get mindMapClose => 'إغلاق';

  @override
  String get mindMapSave => 'حفظ';

  @override
  String get mindMapSaving => 'جارٍ الحفظ…';

  @override
  String get mindMapCreateAction => 'إنشاء';

  @override
  String get mindMapDiscardQuestion => 'تجاهل التغييرات؟';

  @override
  String get mindMapDiscard => 'تجاهل';

  @override
  String get mindMapKeepEditing => 'متابعة التعديل';

  @override
  String get mindMapAllMaps => 'كل الخرائط';

  @override
  String get mindMapUndo => 'تراجع';

  @override
  String get mindMapRedo => 'إعادة';

  @override
  String get mindMapArrangeAndAppearance => 'الترتيب والمظهر';

  @override
  String get mindMapMoreOptions => 'خيارات أخرى';

  @override
  String get mindMapDone => 'تم';

  @override
  String get mindMapAutoArrange => 'ترتيب تلقائي';

  @override
  String get mindMapLayoutRadial => 'دائري';

  @override
  String get mindMapLayoutTree => 'شجري';

  @override
  String get mindMapLayoutHorizontal => 'أفقي';

  @override
  String get mindMapLayoutVertical => 'رأسي';

  @override
  String get mindMapLayoutFreeform => 'حر';

  @override
  String mindMapProgressLine(int done, int total, int percent) {
    return '$done من $total · $percent%';
  }

  @override
  String mindMapCentralProgress(int done, int total) {
    return '$done من $total';
  }

  @override
  String get mindMapCentralNoTasks => 'لا مهام بعد';

  @override
  String get mindMapZoomIn => 'تكبير';

  @override
  String get mindMapZoomOut => 'تصغير';

  @override
  String get mindMapFit => 'احتواء الخريطة';

  @override
  String get mindMapCanvasLabel =>
      'مساحة الخريطة. استخدم الأسهم للتنقل بين الأفكار.';

  @override
  String get mindMapCentralHintPhone =>
      'المس الفكرة واضغط «+» لإضافة فكرة رئيسية';

  @override
  String get mindMapCentralHintDesktop => 'اضغط Tab لإضافة فكرة رئيسية';

  @override
  String get mindMapAddMainIdea => 'إضافة فكرة رئيسية';

  @override
  String get mindMapAddBranch => 'إضافة فرع';

  @override
  String get mindMapAddNote => 'إضافة ملاحظة';

  @override
  String get mindMapQuickAddNoteHint => 'اكتب ملاحظة المهمة';

  @override
  String get mindMapEdit => 'تعديل';

  @override
  String get mindMapLink => 'ربط';

  @override
  String get mindMapDeleteIdea => 'حذف العقدة';

  @override
  String get mindMapDeleteIdeaQuestion => 'حذف هذه العقدة؟';

  @override
  String get mindMapDeleteIdeaBelowBody =>
      'تحتها عقد أخرى. إذا حذفتها وحدها، يبقى ما تحتها عقدًا مستقلة.';

  @override
  String get mindMapDeleteIdeaWithBelow => 'حذفها وما تحتها';

  @override
  String get mindMapDeleteIdeaAlone => 'حذفها وحدها';

  @override
  String get mindMapAdd => 'إضافة';

  @override
  String get mindMapIdeaTitle => 'عنوان الفكرة';

  @override
  String get mindMapQuickAddHint => 'عنوان الفكرة…';

  @override
  String get mindMapQuickAddNextHint => 'عنوان الفكرة التالية…';

  @override
  String mindMapQuickAddUnder(String title) {
    return 'تحت «$title»';
  }

  @override
  String get mindMapKindCentral => 'الفكرة المركزية';

  @override
  String get mindMapKindMainIdea => 'فكرة رئيسية';

  @override
  String get mindMapKindBranch => 'فرع';

  @override
  String get mindMapKindTask => 'مهمة';

  @override
  String get mindMapKindNote => 'ملاحظة';

  @override
  String get mindMapRenameLabel => 'إعادة التسمية';

  @override
  String get mindMapIdeaTitleRequired => 'اكتب عنوان العقدة';

  @override
  String mindMapDropUnder(String title) {
    return 'نقل تحت «$title»';
  }

  @override
  String get mindMapDropInvalidBranch => 'لا يمكن النقل تحت أحد فروعها';

  @override
  String get mindMapDropInvalidCentral =>
      'لا يمكن نقل الفكرة المركزية تحت فكرة أخرى';

  @override
  String get mindMapDropInvalidLinked =>
      'لا يمكن النقل تحت فكرة مرتبطة بها برابط';

  @override
  String get mindMapDropInvalidNote => 'لا يمكن نقل فكرة تحت ملاحظة';

  @override
  String get mindMapDropInvalidNoteLimit => 'هذه المهمة لديها ملاحظة بالفعل';

  @override
  String get mindMapDropInvalidTask => 'المهمة لا يوضع تحتها إلا ملاحظة';

  @override
  String get mindMapDropInvalidNoteHome => 'الملاحظة توضع تحت مهمة فقط';

  @override
  String get mindMapLinkedStrip => 'مرتبطة بمشروع';

  @override
  String mindMapLinkedStripProject(String name) {
    return 'مرتبطة بمشروع «$name»';
  }

  @override
  String get mindMapOpenProject => 'فتح المشروع';

  @override
  String get mindMapConvertToProject => 'تحويل لمشروع';

  @override
  String mindMapDeleteLinkedBody(int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: 'تحتها $tasks مهمة من المشروع.',
      many: 'تحتها $tasks مهمة من المشروع.',
      few: 'تحتها $tasks مهام من المشروع.',
      two: 'تحتها مهمتان من المشروع.',
      one: 'تحتها مهمة واحدة من المشروع.',
      zero: 'تحتها عقد أخرى.',
    );
    return '$_temp0 إذا حذفتها وحدها، ينتقل ما تحتها إلى مكانها.';
  }

  @override
  String get mindMapLinkedRuleRefused =>
      'خريطة المشروع لا تسمح بهذا: تُنجَز المهام فقط، ولا يوضع تحت المهمة إلا ملاحظة.';

  @override
  String get mindMapProjectOpenFailed => 'تعذّر فتح المشروع. حاول مرة أخرى.';

  @override
  String get mindMapLinkedCardChip => 'مشروع';

  @override
  String mindMapLinkHint(String title) {
    return 'اختر العقدة اللي هتربطها بـ «$title»';
  }

  @override
  String get mindMapStatusNotDone => 'لم تكتمل';

  @override
  String get mindMapStatusCompleted => 'مكتملة';

  @override
  String mindMapNodeParent(String parent) {
    return 'الأم: $parent';
  }

  @override
  String get mindMapNodeIndependent => 'مستقلة';

  @override
  String mindMapNodeAnnouncement(
    String title,
    String kind,
    String status,
    String parent,
  ) {
    return '$title، $kind، $status، $parent';
  }

  @override
  String get mindMapIdeaSheetTitle => 'العقدة';

  @override
  String get mindMapIdeaTitleLabel => 'العنوان';

  @override
  String get mindMapIdeaDescriptionHint => 'وصف قصير (اختياري)';

  @override
  String get mindMapTaskStart => 'تاريخ البداية';

  @override
  String get mindMapTaskEnd => 'تاريخ النهاية';

  @override
  String get mindMapDatesNeedProject =>
      'تواريخ المهمة وأولويتها تُحفظ في مشروع. حوّل الخريطة إلى مشروع لتحددها هنا، وتظهر المهمة في «اليوم» والمصفوفة.';

  @override
  String get mindMapBack => 'رجوع';

  @override
  String get mindMapNewTitle => 'خريطة جديدة';

  @override
  String get mindMapNewFromScratch => 'من الصفر';

  @override
  String get mindMapNewFromScratchHint => 'ابدأ بخريطة فارغة وابنِها بنفسك';

  @override
  String get mindMapNewFromProject => 'من مشروع';

  @override
  String get mindMapNewFromProjectHint =>
      'يتحول المشروع إلى خريطة، وتصبح فروعه ومهامه وملاحظاته أفكارًا';

  @override
  String get mindMapPickProjectTitle => 'اختر مشروعًا';

  @override
  String get mindMapSearchProjects => 'ابحث في المشاريع';

  @override
  String get mindMapNoProjects => 'لا توجد مشاريع';

  @override
  String get mindMapCreateFromProject => 'إنشاء الخريطة';

  @override
  String get mindMapLinksLabel => 'الروابط';

  @override
  String get mindMapParentIdea => 'العقدة الأم';

  @override
  String get mindMapIndependent => 'مستقلة';

  @override
  String get mindMapUnlinkSide => 'فصل الرابط';

  @override
  String get mindMapAppearanceLabel => 'المظهر';

  @override
  String get mindMapColorLabel => 'اللون';

  @override
  String get mindMapLineShape => 'شكل الخطوط';

  @override
  String get mindMapLineShapeCurved => 'منحنية';

  @override
  String get mindMapLineShapeStraight => 'مستقيمة';

  @override
  String get mindMapLineShapeElbow => 'زوايا';

  @override
  String get mindMapLineShapeHint => 'يتغير شكل كل خطوط الخريطة';

  @override
  String get mindMapColorBlue => 'أزرق';

  @override
  String get mindMapColorPurple => 'بنفسجي';

  @override
  String get mindMapColorRed => 'أحمر';

  @override
  String get mindMapColorOrange => 'برتقالي';

  @override
  String get mindMapColorYellow => 'أصفر';

  @override
  String get mindMapColorGreen => 'أخضر';

  @override
  String get mindMapBackgroundLabel => 'خلفية مساحة الرسم';

  @override
  String get mindMapBackgroundBasic => 'أساسية';

  @override
  String get mindMapBackgroundGrid => 'شبكة';

  @override
  String get mindMapBackgroundDots => 'نقاط';

  @override
  String get mindMapBackgroundDark => 'داكنة';

  @override
  String get mindMapBackgroundPlain => 'سادة';

  @override
  String get mindMapSpacingLabel => 'المسافة بين العقد';

  @override
  String get todayNewTask => 'مهمة جديدة';

  @override
  String get todayNewHabit => 'عادة جديدة';

  @override
  String get todayCompleteTask => 'إنجاز المهمة';

  @override
  String get todayReopenTask => 'إعادة فتح المهمة';

  @override
  String get todayCompleteHabit => 'إنجاز العادة';

  @override
  String get todayUndoHabit => 'التراجع عن إنجاز العادة';

  @override
  String get todaySaving => 'جارٍ الحفظ…';

  @override
  String get todaySaveFailed => 'تعذر الحفظ. راجع العنصر وحاول مرة أخرى.';

  @override
  String get todayUncertain =>
      'نتيجة الحفظ غير مؤكدة. راجع حالة العنصر قبل المحاولة مجددًا.';

  @override
  String get todayStaleDay =>
      'تغير اليوم. راجع عناصر اليوم الحالي قبل التنفيذ.';

  @override
  String get todayAgenda => 'جدول اليوم';

  @override
  String get todayTimed => 'بموعد محدد';

  @override
  String get todayUntimed => 'بدون موعد محدد';

  @override
  String get todayMinuteUnit => 'دقيقة';

  @override
  String get todayNoPriorityTasks =>
      'لا توجد مهام عاجلة ومهمة لليوم أو متأخرة.';

  @override
  String get todayOpenMatrix => 'فتح مصفوفة المهام';

  @override
  String get todayOpenOverdue => 'فتح المهام المتأخرة';

  @override
  String get dashboardGreetingMorning => 'صباح الخير';

  @override
  String get dashboardGreetingLater => 'مساء الخير';

  @override
  String get dashboardSubtitle => 'أولوياتك وإيقاع يومك في مكان واحد.';

  @override
  String get dashboardOverview => 'يومك في لمحة';

  @override
  String get dashboardTasksProgress => 'المهام المنجزة';

  @override
  String get dashboardHabitsProgress => 'العادات المنجزة';

  @override
  String get dashboardXpEarned => 'نقاط اليوم';

  @override
  String get dashboardExplore => 'اكتشف مساحتك';

  @override
  String get dashboardMindMapsHint => 'حوّل أفكارك إلى خطوات واضحة';

  @override
  String get dashboardPreviewDescription =>
      'لمحة عن الأقسام التي نجهزها لاحقًا.';

  @override
  String get dashboardSampleBadge => 'بيانات تجريبية';

  @override
  String get dashboardSidebarTagline => 'مساحتك ليوم متزن';

  @override
  String get dashboardComingSoon => 'قريبًا';

  @override
  String get dashboardPrayerShort => 'الصلوات';

  @override
  String get dashboardXpPendingSync => 'بانتظار تأكيد المزامنة';

  @override
  String get dashboardMore => 'المزيد';

  @override
  String get dashboardQuickAdd => 'إضافة سريعة';

  @override
  String get dashboardPrayer => 'مواقيت الصلاة';

  @override
  String get dashboardPrayerDetail => 'القادمة: العصر · ٣:٢٥ م';

  @override
  String get dashboardQuran => 'ورد القرآن';

  @override
  String get dashboardQuranDetail => '٧ من ٢٠ صفحة هذا الأسبوع';

  @override
  String get dashboardFinance => 'المالية الشخصية';

  @override
  String get dashboardFinanceDetail => 'هدف الشهر · ٤٬٢٥٠ / ٨٬٠٠٠';

  @override
  String get dashboardEncryptedBadge => 'محفوظ محلياً ومشفّر';

  @override
  String get dashboardProductiveDay => 'يوم منتج متزن';

  @override
  String dashboardLevelBadge(int level, int xp) {
    return 'مستوى $level • $xp XP';
  }

  @override
  String get dashboardSampleNotice =>
      'عرض تجريبي للميزة قيد التطوير. البيانات توضيحية.';

  @override
  String get dashboardPrayerTitle => 'مواقيت الصلوات الخمس';

  @override
  String get dashboardPrayerCity => 'الرياض';

  @override
  String get dashboardPrayerFajr => 'الفجر';

  @override
  String get dashboardPrayerDhuhr => 'الظهر';

  @override
  String get dashboardPrayerAsr => 'العصر';

  @override
  String get dashboardPrayerMaghrib => 'المغرب';

  @override
  String get dashboardPrayerIsha => 'العشاء';

  @override
  String get dashboardPrayerNext => 'الصلاة القادمة';

  @override
  String get dashboardPrayerRemaining => 'متبقي ٣:٢٤ س';

  @override
  String get dashboardPrayerDone => 'تمت';

  @override
  String get dashboardPrayerUpcoming => 'انتظار';

  @override
  String get dashboardQuranSectionTitle => 'ورد القرآن الكريم وحفظه';

  @override
  String get dashboardQuranWirdTitle => 'ورد اليوم • سورة الكهف';

  @override
  String get dashboardQuranProgressInfo =>
      'الجزء ١٥ • صفحة ٣٠٢ من ٣٠٤ • ٧٥٪ مكتمل';

  @override
  String get dashboardQuranRemainingPages => 'متبقي صفحتان لختام الورد';

  @override
  String get dashboardQuranAyahQuote =>
      '«وَأَمَّا الْجِدَارُ فَكَانَ لِغُلَامَيْنِ يَتِيمَيْنِ فِي الْمَدِينَةِ وَكَانَ تَحْتَهُ كَنزٌ لَّهُمَا...»';

  @override
  String get dashboardQuranAyahRef => 'سورة الكهف • الآية ٨٢';

  @override
  String get dashboardQuranContinueReading => 'متابعة التلاوة';

  @override
  String get dashboardQuranMemorizationTitle => 'تثبيت الحفظ • سورة الملك';

  @override
  String get dashboardQuranMemorizationDetail =>
      'الآيات (1 - 5 تم بنجاح ✓) • الآيات 6 - 10 بانتظار البدء';

  @override
  String get dashboardQuranStartRecite => 'ابدأ التسميع';

  @override
  String get dashboardFinanceSectionTitle => 'المحفظة والمالية الشخصية';

  @override
  String get dashboardFinanceMonth => 'مثال للشهر الحالي';

  @override
  String get dashboardFinanceTotalBalance => 'الرصيد الإجمالي';

  @override
  String get dashboardFinanceAvailable => 'المتاح للصرف';

  @override
  String get dashboardFinanceSavings => 'المدخرات';

  @override
  String get dashboardFinanceCurrency => 'ر.س';

  @override
  String get dashboardFinanceFlowTitle => 'التدفق لآخر ٧ أيام';

  @override
  String get dashboardFinanceIncome => 'دخل';

  @override
  String get dashboardFinanceExpense => 'مصروف';

  @override
  String get dashboardFinanceBudgetConsumption => 'استهلاك ميزانية الشهر';

  @override
  String get dashboardFinanceBudgetConsumed => '٥٢٪ مستهلك';

  @override
  String get dashboardFinanceSpent => 'المصروف';

  @override
  String get dashboardFinanceRemaining => 'المتبقي';

  @override
  String get dashboardFinanceDaysLeft => '١٦ يوماً متبقية';

  @override
  String get dashboardFinanceAddIncome => '+ دخل';

  @override
  String get dashboardFinanceAddExpense => '- مصروف';

  @override
  String get dashboardFinanceAddSaving => 'ادخار';

  @override
  String get dashboardFocusSectionTitle => 'جلسات التركيز والأوراد الروحية';

  @override
  String get dashboardFocusCompletedToday => '٥٠ دقيقة منجزة اليوم';

  @override
  String get dashboardAdhkarTitle => 'الأوراد الروحية والسنن';

  @override
  String get dashboardAdhkarMorning => 'أذكار الصباح';

  @override
  String get dashboardAdhkarEvening => 'أذكار المساء';

  @override
  String get dashboardAdhkarQiyam => 'الوتر والقيام';

  @override
  String dashboardTrackAdhkarSubtitle(String morning, String evening) {
    return 'الصباح $morning · المساء $evening';
  }

  @override
  String get dashboardTrackQiyamRecorded => 'تم التسجيل';

  @override
  String get dashboardReflectionTitle => 'إشراقة اليوم';

  @override
  String get dashboardReflectionQuote => '«أحب الأعمال إلى الله أدومها وإن قل»';

  @override
  String get dashboardReflectionAction => 'تدوين خاطرة';

  @override
  String get dashboardTrack => 'المتابعة';

  @override
  String get dashboardCounters => 'العدادات';

  @override
  String get dashboardTodayProgress => 'تقدم اليوم';

  @override
  String get dashboardNextPrayer => 'الصلاة القادمة';

  @override
  String get dashboardDailyQuran => 'ورد القرآن اليومي';

  @override
  String get dashboardQuickAccess => 'وصول سريع';

  @override
  String get dashboardDailyTimeline => 'الجدول اليومي';

  @override
  String get dashboardFinancialSummary => 'الملخص المالي';

  @override
  String get dashboardCountersSection => 'لمحة عن العدادات';

  @override
  String get dashboardOverallProgress => 'التقدم العام';

  @override
  String get dashboardLevel => 'المستوى';

  @override
  String get dashboardStreak => 'سلسلة الإنجاز';

  @override
  String get dashboardLiveValue => 'بيانات فعلية';

  @override
  String get dashboardSampleValue => 'بيانات تجريبية';

  @override
  String get dashboardLoadingValue => 'جارٍ تحميل القيمة…';

  @override
  String get dashboardEmptyValue => 'لا توجد قيمة بعد';

  @override
  String get dashboardStaleValue => 'بيانات قديمة';

  @override
  String get dashboardUnavailableValue => 'القيمة غير متاحة';

  @override
  String get dashboardUmmAlQuraCalendar => 'تقويم أم القرى';

  @override
  String get dashboardHijriDateUnavailable => 'التاريخ الهجري غير متاح';

  @override
  String dashboardHijriDate(String day, String month, String year) {
    return '$day $month $year هـ';
  }

  @override
  String get dashboardHijriMuharram => 'محرم';

  @override
  String get dashboardHijriSafar => 'صفر';

  @override
  String get dashboardHijriRabiAlAwwal => 'ربيع الأول';

  @override
  String get dashboardHijriRabiAlThani => 'ربيع الآخر';

  @override
  String get dashboardHijriJumadaAlAwwal => 'جمادى الأولى';

  @override
  String get dashboardHijriJumadaAlThani => 'جمادى الآخرة';

  @override
  String get dashboardHijriRajab => 'رجب';

  @override
  String get dashboardHijriShaban => 'شعبان';

  @override
  String get dashboardHijriRamadan => 'رمضان';

  @override
  String get dashboardHijriShawwal => 'شوال';

  @override
  String get dashboardHijriDhuAlQidah => 'ذو القعدة';

  @override
  String get dashboardHijriDhuAlHijjah => 'ذو الحجة';

  @override
  String get dashboardComingSoonPrayerTitle => 'مواقيت الصلاة';

  @override
  String get dashboardComingSoonQuranTitle => 'القرآن';

  @override
  String get dashboardComingSoonAdhkarTitle => 'الأذكار';

  @override
  String get dashboardComingSoonQiyamTitle => 'القيام';

  @override
  String get dashboardComingSoonCountersTitle => 'العدادات';

  @override
  String get dashboardComingSoonFinanceTitle => 'المالية';

  @override
  String get prayerSaveFailed => 'تعذر الحفظ. حاول مرة أخرى.';

  @override
  String get prayerTitle => 'مواقيت الصلاة';

  @override
  String get prayerSubtitle => 'تابع مواقيت الصلاة وسجّل صلوات اليوم';

  @override
  String get prayerCancel => 'إلغاء';

  @override
  String prayerResidentRakahs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ركعة فرض للمقيم',
      few: '$count ركعات فرض للمقيم',
      two: 'ركعتان فرض للمقيم',
    );
    return '$_temp0';
  }

  @override
  String get prayerRecitationFajr => 'القراءة جهرية في الركعتين.';

  @override
  String get prayerRecitationQuiet => 'القراءة سرية.';

  @override
  String get prayerRecitationMaghrib =>
      'الجهر في الأوليين والإسرار في الثالثة.';

  @override
  String get prayerRecitationIsha => 'الجهر في الأوليين والإسرار في الأخيرتين.';

  @override
  String get prayerOptionalFajr => 'من السنن الراتبة ركعتان قبل الفجر.';

  @override
  String get prayerOptionalDhuhr =>
      'من السنن المروية أربع قبل الظهر وركعتان بعدها.';

  @override
  String get prayerOptionalAsr =>
      'ورد استحباب أربع قبل العصر بعد دخول وقته، وهي نافلة غير راتبة.';

  @override
  String get prayerOptionalMaghrib => 'من السنن الراتبة ركعتان بعد المغرب.';

  @override
  String get prayerOptionalIsha => 'من السنن الراتبة ركعتان بعد العشاء.';

  @override
  String get prayerGuidanceContext =>
      'إرشادات مختصرة للنوافل؛ تختلف بعض التفاصيل باختلاف المذاهب.';

  @override
  String get prayerRecitationHeading => 'الجهر والإسرار';

  @override
  String get prayerJahrTitle => 'الجهر';

  @override
  String get prayerJahrDefinition => 'القراءة بصوت يسمعه من حول المصلي.';

  @override
  String get prayerSirrTitle => 'الإسرار';

  @override
  String get prayerSirrDefinition =>
      'القراءة بصوت خافت، وليست قراءة صامتة بالقلب وحده.';

  @override
  String get prayerGuidanceScope =>
      'توضيح عام لصفة القراءة المعتادة، وليس حكمًا على صحة صلاة المستخدم.';

  @override
  String get prayerGuidanceSource => 'المصدر: دار الإفتاء المصرية';

  @override
  String get prayerStreakSoon => 'سلسلة الصلاة: قريبًا';

  @override
  String prayerProgressBadge(int done, int percent) {
    return '$done/5 مكتمل ($percent%)';
  }

  @override
  String get prayerSetupTitle => 'مواقيت الصلاة حسب موقعك';

  @override
  String get prayerSetupBody =>
      'اسمح بتحديد الموقع أثناء استخدام التطبيق لحساب مواقيت الصلاة حيث أنت. يعمل موقعك المحفوظ دون إنترنت.';

  @override
  String get prayerUseLocation => 'تحديث موقعي';

  @override
  String get prayerCurrentLocation => 'موقعي الحالي';

  @override
  String get prayerLocationDisabled =>
      'خدمة الموقع في الجهاز مغلقة. فعّلها ثم حاول مرة أخرى.';

  @override
  String get prayerLocationDenied =>
      'إذن الموقع مغلق. اسمح به من إعدادات التطبيق للحصول على مواقيت الصلاة.';

  @override
  String get prayerLocationUnavailable =>
      'تعذر تحديد موقع دقيق الآن. حاول مرة أخرى.';

  @override
  String get prayerCityEdit => 'إعدادات الصلاة';

  @override
  String get prayerMethod => 'طريقة الحساب';

  @override
  String get prayerDateZone => 'تاريخ المدينة ومنطقتها الزمنية';

  @override
  String get prayerUnavailable => 'الوقت غير متاح لهذا المكان والتاريخ';

  @override
  String get prayerScheduleUnavailable => 'تعذر حساب المواقيت لهذا اليوم.';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get prayerMiddleNight => 'منتصف الليل';

  @override
  String get prayerLastThird => 'الثلث الأخير من الليل';

  @override
  String get prayerComingSoon => 'قريبًا';

  @override
  String get prayerEgyptian => 'الهيئة المصرية العامة للمساحة';

  @override
  String get prayerMwl => 'رابطة العالم الإسلامي';

  @override
  String get prayerUmmAlQura =>
      'أم القرى (العشاء بعد ٩٠ دقيقة، و١٢٠ دقيقة في رمضان)';

  @override
  String get prayerDubai => 'دبي';

  @override
  String get prayerNorthAmerica => 'أمريكا الشمالية';

  @override
  String get prayerKuwait => 'الكويت';

  @override
  String get prayerQatar => 'قطر (العشاء بعد ٩٠ دقيقة)';

  @override
  String get prayerAttribution =>
      'المواقيت: جدول سنوي من AlAdhan، مع حساب محلي احتياطي موضح.';

  @override
  String get prayerSourceApi =>
      'المواقيت: جدول AlAdhan السنوي المحفوظ على هذا الجهاز';

  @override
  String get prayerSourceLocal =>
      'المواقيت: حساب محلي احتياطي؛ تأكد من مسجد منطقتك';

  @override
  String get prayerSignInRequired => 'افتح مواقيت الصلاة بعد تسجيل الدخول.';

  @override
  String get adhkarSignInRequired => 'افتح الأذكار بعد تسجيل الدخول.';

  @override
  String get qiyamSignInRequired => 'افتح قيام الليل بعد تسجيل الدخول.';

  @override
  String get prayerStatusOnTime => 'في وقتها';

  @override
  String get prayerStatusLate => 'أُديت متأخرًا';

  @override
  String get prayerStatusMissed => 'فاتتني';

  @override
  String get prayerStatusPending => 'غير مسجلة';

  @override
  String get prayerStatusReset => 'إلغاء التسجيل';

  @override
  String get prayerStatusSaving => 'جارٍ الحفظ…';

  @override
  String get prayerStatusSaved => 'حُفظت على هذا الجهاز';

  @override
  String get prayerStatusSaveFailed => 'تعذر حفظ الحالة. حاول مرة أخرى.';

  @override
  String prayerStatusSelected(String status) {
    return 'الحالة المختارة: $status';
  }

  @override
  String get prayerConflicts => 'تغييرات الصلاة للمراجعة';

  @override
  String get prayerConflictActive => 'النسخة الحالية';

  @override
  String get prayerConflictRetained => 'النسخة الأخرى المحفوظة';

  @override
  String get prayerConflictReadOnly => 'سجلات الأيام السابقة للعرض فقط';

  @override
  String get prayerLocationRetry => 'حاول مرة أخرى';

  @override
  String get prayerOpenSettings => 'فتح الإعدادات';

  @override
  String get prayerSettingsSave => 'حفظ';

  @override
  String get adhkarTitle => 'الأذكار';

  @override
  String get adhkarSubtitle =>
      'أذكار الصباح والمساء من الأحاديث النبوية الصحيحة';

  @override
  String get adhkarTabMorning => 'أذكار الصباح';

  @override
  String get adhkarTabEvening => 'أذكار المساء';

  @override
  String adhkarProgress(String list, int count, int total) {
    return '$list ($count / $total)';
  }

  @override
  String adhkarPercent(int percent) {
    return '$percent٪';
  }

  @override
  String adhkarStartsAt(String time) {
    return 'وقتها يبدأ من $time';
  }

  @override
  String get adhkarSetupPrompt => 'فعّل موقع الصلاة لتُطبَّق أوقات الأذكار';

  @override
  String adhkarCountSemantic(int count, int target) {
    return 'عدّ، $count من $target';
  }

  @override
  String adhkarStreak(int days) {
    return 'أيام متتالية: $days';
  }

  @override
  String get quranAttribution =>
      'نص القرآن والخط: مجمع الملك فهد لطباعة المصحف الشريف، مصحف المدينة، برواية حفص — من خلال مؤسسة القرآن.';

  @override
  String get myAdhkarTab => 'أذكاري';

  @override
  String get myAdhkarHeading => 'أذكارك وأدعيتك الخاصة';

  @override
  String get myAdhkarNote =>
      'مجموعتك الشخصية. التطبيق لا يراجعها، وليس لها نقاط ولا أيام متتالية.';

  @override
  String get myAdhkarLoadFailed => 'تعذّر تحميل مجموعتك.';

  @override
  String get myAdhkarCreateGroup => 'إنشاء مجموعة';

  @override
  String get myAdhkarCreateGroupDisabled => 'وصلت إلى الحد الأقصى: 100 مجموعة.';

  @override
  String myAdhkarGroupEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذكر',
      many: '$count ذكرًا',
      few: '$count أذكار',
      two: 'ذكران',
      one: 'ذكر واحد',
      zero: 'لا أذكار',
    );
    return '$_temp0';
  }

  @override
  String get myAdhkarRename => 'إعادة تسمية';

  @override
  String get myAdhkarDelete => 'حذف';

  @override
  String get myAdhkarGroupSheetTitleCreate => 'إنشاء مجموعة';

  @override
  String get myAdhkarGroupSheetTitleRename => 'إعادة تسمية المجموعة';

  @override
  String get myAdhkarGroupNameLabel => 'اسم المجموعة';

  @override
  String myAdhkarCounter(int used, int limit) {
    return '$used / $limit';
  }

  @override
  String get myAdhkarGroupNameInvalid => 'اكتب اسمًا من 1 إلى 60 حرفًا.';

  @override
  String get myAdhkarGroupDeleteTitle => 'حذف هذه المجموعة؟';

  @override
  String myAdhkarGroupDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سيُحذف $count ذكر.',
      many: 'سيُحذف $count ذكرًا.',
      few: 'سيُحذف $count أذكار.',
      two: 'سيُحذف ذكران.',
      one: 'سيُحذف ذكر واحد.',
      zero: 'لن يُحذف أي ذكر.',
    );
    return '$_temp0 الأذكار الموجودة أيضًا في مجموعات أخرى تبقى فيها.';
  }

  @override
  String get myAdhkarCancel => 'إلغاء';

  @override
  String get myAdhkarSave => 'حفظ';

  @override
  String get myAdhkarEmptyTitle => 'ابدأ مجموعتك الخاصة';

  @override
  String get myAdhkarEmptyBody =>
      'أنشئ مجموعات مثل «الفجر» و«رمضان» و«أدعية الكرب»، ثم احفظ فيها أدعيتك وأذكارك.';

  @override
  String get myAdhkarAdd => 'إضافة';

  @override
  String get myAdhkarAddDisabled => 'وصلت إلى الحد الأقصى: 1000 ذكر.';

  @override
  String get myAdhkarGroupEmpty =>
      'لا توجد أذكار في هذه المجموعة بعد. استخدم «إضافة» لحفظ أول ذكر.';

  @override
  String get myAdhkarBackToGroups => 'العودة إلى المجموعات';

  @override
  String myAdhkarOtherGroups(String names) {
    return 'موجود أيضًا في: $names';
  }

  @override
  String get myAdhkarEdit => 'تعديل';

  @override
  String get myAdhkarCopy => 'نسخ';

  @override
  String get myAdhkarCopied => 'تم النسخ';

  @override
  String get myAdhkarEntrySheetTitleAdd => 'إضافة ذكر أو دعاء';

  @override
  String get myAdhkarEntrySheetTitleEdit => 'تعديل الذكر أو الدعاء';

  @override
  String get myAdhkarTextLabel => 'النص';

  @override
  String get myAdhkarTextHint => 'اكتب نص الذكر أو الدعاء';

  @override
  String get myAdhkarSourceLabel => 'المصدر (اختياري)';

  @override
  String get myAdhkarSourceHint => 'كتاب أو عالم أو رابط';

  @override
  String get myAdhkarGroupsLabel => 'المجموعات';

  @override
  String get myAdhkarTextInvalid => 'اكتب نصًا من 1 إلى 2000 حرف.';

  @override
  String get myAdhkarSourceInvalid => 'المصدر لا يزيد عن 500 حرف.';

  @override
  String get myAdhkarGroupSetInvalid => 'اختر مجموعة واحدة على الأقل.';

  @override
  String get myAdhkarGroupDeleted => 'حُذفت هذه المجموعة.';

  @override
  String get myAdhkarItemDeleted => 'حُذف هذا الذكر.';

  @override
  String get myAdhkarGroupUnknown => 'هذه المجموعة لم تعد موجودة.';

  @override
  String get myAdhkarItemUnknown => 'هذا الذكر لم يعد موجودًا.';

  @override
  String get myAdhkarSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String get myAdhkarEntryDeleteTitle => 'حذف هذا الذكر؟';

  @override
  String get myAdhkarEntryDeleteBody =>
      'سيُحذف من كل مجموعاته على كل أجهزتك، ولن يعود.';

  @override
  String get adhkarContentUnavailable => 'تعذّر تحميل محتوى الأذكار.';

  @override
  String get adhkarCountingLocked =>
      'الأوقات غير متاحة الآن؛ العدّ متوقف حتى تعود الأوقات.';

  @override
  String get adhkarOpenPrayerSetup => 'إعداد موقع الصلاة';

  @override
  String get adhkarListMorning => 'أذكار الصباح';

  @override
  String get adhkarListEvening => 'أذكار المساء';

  @override
  String adhkarDoneCount(int count) {
    return '$count مكتملة';
  }

  @override
  String get adhkarStart => 'ابدأ';

  @override
  String adhkarContinueFrom(int position) {
    return 'متابعة من الذكر $position';
  }

  @override
  String get adhkarReadAgain => 'قراءة القائمة مرة أخرى';

  @override
  String get adhkarCompleteTitle => 'اكتملت الأذكار!';

  @override
  String get adhkarPoints => '+15 نقطة';

  @override
  String get adhkarListButton => 'قائمة الأذكار';

  @override
  String get adhkarClose => 'إغلاق';

  @override
  String get adhkarResetCount => 'إعادة العدّ';

  @override
  String get adhkarVirtue => 'فضل الذكر';

  @override
  String get adhkarDone => 'تمّ الذكر';

  @override
  String get adhkarNext => 'التالي';

  @override
  String adhkarRepeat(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة',
      many: '$count مرة',
      few: '$count مرات',
      two: 'مرتان',
      one: 'مرة واحدة',
    );
    return '$_temp0';
  }

  @override
  String adhkarPosition(int position, int total) {
    return '$position | $total';
  }

  @override
  String get adhkarBackToAdhkar => 'العودة إلى الأذكار';

  @override
  String get adhkarRetry => 'إعادة المحاولة';

  @override
  String get adhkarResetTitle => 'إعادة العدّ؟';

  @override
  String get adhkarResetBody => 'سيعود عدّ هذا الذكر إلى الصفر.';

  @override
  String get adhkarResetConfirm => 'إعادة';

  @override
  String get adhkarKeyCount => 'عدّ';

  @override
  String get adhkarKeyMove => 'تنقّل';

  @override
  String get adhkarPreviousItem => 'الذكر السابق';

  @override
  String get adhkarNextItem => 'الذكر التالي';

  @override
  String get myAdhkarMenuLabel => 'خيارات';

  @override
  String adhkarSyncToday(String time) {
    return 'اليوم $time';
  }

  @override
  String adhkarSyncYesterday(String time) {
    return 'أمس $time';
  }

  @override
  String get qiyamTitle => 'قيام الليل';

  @override
  String get qiyamSubtitle => 'صلاة الليل والمناجاة';

  @override
  String qiyamLastThird(String time) {
    return 'الثلث الأخير من الليل $time';
  }

  @override
  String get qiyamLastThirdUnavailable =>
      'تعذّر حساب الثلث الأخير من الليل الآن';

  @override
  String get qiyamOpenPrayerSetup => 'إعداد موقع الصلاة';

  @override
  String get qiyamDidYouPray => 'هل صليت قيام الليل الليلة؟';

  @override
  String get qiyamBestTime =>
      'أفضل أوقات القيام هو الثلث الأخير من الليل قبل الفجر.';

  @override
  String get qiyamYesXp => 'نعم، الحمد لله (+30 نقطة)';

  @override
  String get qiyamNo => 'لم أقم بعد';

  @override
  String get qiyamRakahsLabel => 'عدد الركعات';

  @override
  String qiyamRakahsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ركعة',
      many: '$count ركعة',
      few: '$count ركعات',
      two: 'ركعتان',
      one: 'ركعة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get qiyamStartTime => 'وقت البداية';

  @override
  String get qiyamEndTime => 'وقت النهاية';

  @override
  String get qiyamWitr => 'أوترت (صلاة الوتر)';

  @override
  String get qiyamNotesLabel => 'خواطر ودعاء';

  @override
  String get qiyamNotesPlaceholder => 'خواطر أو أدعية خاصة (اختياري)';

  @override
  String qiyamNoteCounter(int count) {
    return '$count / 500';
  }

  @override
  String get qiyamSupplicationsTitle => 'أدعية مأثورة في السجود والقنوت';

  @override
  String get qiyamSaving => 'جارٍ الحفظ…';

  @override
  String get qiyamSaved => 'تم الحفظ';

  @override
  String get qiyamSaveFailed => 'تعذّر الحفظ؛ حاول مرة أخرى.';

  @override
  String get qiyamNightInvalidRakahs =>
      'اختر عددًا صحيحًا من الركعات (2 أو 4 أو 8 أو 11).';

  @override
  String get qiyamNightNoteTooLong => 'الملاحظة أطول من 500 حرف.';

  @override
  String get qiyamNightNotPerformedDetails =>
      'لا تُحفظ التفاصيل مع إجابة «لم أقم بعد».';

  @override
  String get qiyamNightChanged => 'لقد تبدّلت الليلة؛ سجّل الليلة الحالية.';

  @override
  String get qiyamRecordingLocked =>
      'الأوقات غير متاحة الآن؛ التسجيل متوقف حتى تعود الأوقات.';

  @override
  String get qiyamReadOnly => 'سجل هذه الليلة للعرض فقط.';

  @override
  String get qiyamXpEarned => 'اكتمل قيام الليل! +30 نقطة';

  @override
  String qiyamStreak(int nights) {
    return 'سلسلة القيام: $nights';
  }

  @override
  String get qiyamStreakFailed => 'تعذّر تحميل سلسلة القيام.';

  @override
  String get qiyamHistoryTitle => 'الليالي السابقة';

  @override
  String qiyamHistoryPrayedWithWitr(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ركعات',
      two: 'ركعتان',
    );
    return 'صلى · $_temp0 · بالوتر';
  }

  @override
  String qiyamHistoryPrayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ركعات',
      two: 'ركعتان',
    );
    return 'صلى · $_temp0';
  }

  @override
  String get qiyamHistoryNotPerformed => 'لم يصلِّ';

  @override
  String get qiyamHistoryNotRecorded => 'غير مسجَّل';

  @override
  String get qiyamHistoryLoadMore => 'تحميل المزيد';

  @override
  String get qiyamHistoryFailed => 'تعذّر تحميل الليالي السابقة.';

  @override
  String get qiyamSegYes => 'نعم';

  @override
  String get qiyamNoCalm =>
      'ما زال الوقت متاحًا؛ يمكنك تغيير إجابتك إلى «نعم» في أي وقت الليلة.';

  @override
  String get qiyamDetailsTitle => 'التفاصيل (اختيارية)';

  @override
  String get qiyamSupplicationWitr => 'دعاء الوتر';

  @override
  String get qiyamSupplicationQunut => 'القنوت';

  @override
  String get qiyamShowAll => 'عرض الكل';

  @override
  String get qiyamShowLess => 'عرض أقل';

  @override
  String get qiyamPickTime => 'اختيار الوقت';

  @override
  String qiyamTimeOutsideWindow(String isha, String fajr) {
    return 'اختر وقتًا بين العشاء ($isha) والفجر ($fajr).';
  }

  @override
  String get qiyamEndAfterStart => 'وقت النهاية بعد وقت البداية.';

  @override
  String get qiyamStartBeforeEnd => 'وقت البداية قبل وقت النهاية.';

  @override
  String get qiyamNightDetailsTitle => 'تفاصيل الليلة';

  @override
  String get qiyamDetailStatus => 'الحالة';

  @override
  String get qiyamDetailWitr => 'الوتر';

  @override
  String get qiyamDetailPrayed => 'صلى';

  @override
  String get qiyamDetailNo => 'لا';

  @override
  String get qiyamClose => 'إغلاق';

  @override
  String get qiyamNoNote => 'بلا ملاحظة';

  @override
  String get qiyamConflictBack => 'العودة إلى القيام';

  @override
  String get qiyamConflictTonight => 'قيام الليل · الليلة';

  @override
  String qiyamConflictNight(String date) {
    return 'قيام الليل · $date';
  }

  @override
  String qiyamConflictAnswerYes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ركعات',
      two: 'ركعتان',
    );
    return 'نعم · $_temp0';
  }

  @override
  String qiyamConflictAnswerYesWitr(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ركعات',
      two: 'ركعتان',
    );
    return 'نعم · $_temp0 · بالوتر';
  }

  @override
  String get adhkarConflicts => 'اختلافات المزامنة';

  @override
  String get adhkarConflictActive => 'النسخة النشطة';

  @override
  String get adhkarConflictRetained => 'النسخة المحفوظة';

  @override
  String get adhkarConflictReadOnly => 'للعرض فقط؛ لا يوجد إجراء.';

  @override
  String adhkarConflictCount(int count) {
    return 'العد: $count';
  }

  @override
  String get qiyamConflicts => 'اختلافات المزامنة';

  @override
  String get qiyamConflictActive => 'النسخة النشطة';

  @override
  String get qiyamConflictRetained => 'النسخة المحفوظة';

  @override
  String get qiyamConflictReadOnly => 'للعرض فقط؛ لا يوجد إجراء.';

  @override
  String get adhkarConflictListMorning => 'أذكار الصباح';

  @override
  String get adhkarConflictListEvening => 'أذكار المساء';

  @override
  String get myAdhkarConflictGroup => 'أذكاري · مجموعة';

  @override
  String get myAdhkarConflictEntry => 'أذكاري · ذكر';

  @override
  String get myAdhkarConflictDeleted => 'محذوف';

  @override
  String adhkarConflictItem(int position) {
    return 'الذكر $position';
  }

  @override
  String get worldHome => 'الرئيسية';

  @override
  String get worldAchieve => 'إنجاز';

  @override
  String get worldSerenity => 'سكينة';

  @override
  String get worldBalance => 'ميزان';

  @override
  String get worldWellbeing => 'عافية';

  @override
  String get tabOverview => 'نظرة عامة';

  @override
  String get tabTasks => 'المهام';

  @override
  String get tabMatrix => 'المصفوفة';

  @override
  String get tabHabits => 'العادات';

  @override
  String get tabMindMaps => 'الخرائط';

  @override
  String get tabFocus => 'التركيز';

  @override
  String get tabTimes => 'المواقيت';

  @override
  String get tabAdhkar => 'الأذكار';

  @override
  String get tabQiyam => 'القيام';

  @override
  String get tabQuran => 'القرآن';

  @override
  String get tabCounters => 'العدادات';

  @override
  String get frameCollapse => 'طيّ الشريط الجانبي';

  @override
  String get frameExpand => 'توسيع الشريط الجانبي';

  @override
  String get framePoints => 'مجموع نقاطك';

  @override
  String get frameWellbeingLater => 'عافية · لاحقًا';

  @override
  String get frameChecking => 'جارٍ التحقق من الحساب';

  @override
  String get frameNotFoundTitle => 'لم نجد هذه الصفحة';

  @override
  String get frameNotFoundBody => 'ربما نُقلت أو لم تعد موجودة.';

  @override
  String get frameBackHome => 'العودة إلى الرئيسية';

  @override
  String get soonQuranTitle => 'القرآن قريبًا';

  @override
  String get soonQuranBody =>
      'قراءة القرآن ووردك اليومي في مكان واحد. لا شيء لتفعله هنا الآن.';

  @override
  String get soonCountersTitle => 'العدادات قريبًا';

  @override
  String get soonCountersBody =>
      'عدّادات التسبيح والأذكار الحرة. لا شيء لتفعله هنا الآن.';

  @override
  String get soonBalanceTitle => 'ميزان قريبًا';

  @override
  String get soonBalanceBody =>
      'المصروفات والدخل والميزانيات في مكان واحد. لا شيء لتفعله هنا الآن.';

  @override
  String get soonTrialTitle => 'قريبًا';

  @override
  String get soonTrialBody =>
      'هذا القسم يُفتح في نسخة قادمة. جرّب الآن عالم «إنجاز».';

  @override
  String get overviewGreetingMorning => 'صباح الخير';

  @override
  String get overviewGreetingEvening => 'مساء الخير';

  @override
  String get overviewDatePattern => 'EEEE d MMMM';

  @override
  String get overviewTodayTitle => 'مهام اليوم';

  @override
  String get overviewLoading => 'جارٍ تحميل النظرة العامة';

  @override
  String get overviewLoadFailed => 'تعذّر تحميل نظرة عامة';

  @override
  String get overviewLoadFailedBody => 'تأكد من الاتصال ثم حاول مرة أخرى.';

  @override
  String get overviewRetry => 'حاول مرة أخرى';

  @override
  String get overviewBriefNewUser =>
      'أهلًا بك. ستجد هنا ما عليك اليوم وأرقام عملك بمجرد أن تضيف أول مهمة أو عادة.';

  @override
  String get overviewBriefNothingToday => 'ليس عليك شيء اليوم.';

  @override
  String get overviewBriefAllDone => 'أنهيت كل ما عليك اليوم.';

  @override
  String get overviewBriefDeadlinesOnly =>
      'لا مهام اليوم، وأمامك مواعيد قريبة.';

  @override
  String overviewBriefTasksAndHabits(String tasks, String habits) {
    return 'عليك اليوم $tasks و$habits.';
  }

  @override
  String overviewBriefTasksOnly(String tasks) {
    return 'عليك اليوم $tasks.';
  }

  @override
  String overviewBriefHabitsOnly(String habits) {
    return 'عليك اليوم $habits.';
  }

  @override
  String overviewBriefNextAppointment(String title, String time) {
    return 'أقرب موعد: $title $time.';
  }

  @override
  String overviewBriefLateYesterday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة متأخرة من أمس.',
      many: '$count مهمة متأخرة من أمس.',
      few: '$count مهام متأخرة من أمس.',
      two: 'مهمتان متأخرتان من أمس.',
      one: 'مهمة واحدة متأخرة من أمس.',
    );
    return '$_temp0';
  }

  @override
  String overviewBriefLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة متأخرة.',
      many: '$count مهمة متأخرة.',
      few: '$count مهام متأخرة.',
      two: 'مهمتان متأخرتان.',
      one: 'مهمة واحدة متأخرة.',
    );
    return '$_temp0';
  }

  @override
  String overviewProgressFraction(int done, int total) {
    return '$done من $total';
  }

  @override
  String overviewProgressSemantics(int done, int total, int percent) {
    return 'تقدّم اليوم: $done من $total، $percent%';
  }

  @override
  String overviewPluralTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: '0 مهمة',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عادة',
      many: '$count عادة',
      few: '$count عادات',
      two: 'عادتان',
      one: 'عادة واحدة',
      zero: '0 عادة',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: '0 يوم',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralDaysGenitive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوم واحد',
      zero: '0 يوم',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نقطة',
      many: '$count نقطة',
      few: '$count نقاط',
      two: 'نقطتان',
      one: 'نقطة واحدة',
      zero: '0 نقطة',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جلسة',
      many: '$count جلسة',
      few: '$count جلسات',
      two: 'جلستان',
      one: 'جلسة واحدة',
      zero: '0 جلسة',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ساعة',
      many: '$count ساعة',
      few: '$count ساعات',
      two: 'ساعتان',
      one: 'ساعة واحدة',
      zero: '0 ساعة',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '0 دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get overviewOnYouToday => 'ما عليك اليوم';

  @override
  String get overviewGroupLate => 'متأخرة';

  @override
  String get overviewGroupHabitsLeft => 'عادات لم تكتمل';

  @override
  String get overviewGroupDeadlines => 'مواعيد قريبة';

  @override
  String overviewMoreRows(int count) {
    return 'و$count أخرى';
  }

  @override
  String overviewMoreRowsSemantics(int count) {
    return 'و$count أخرى، يفتح الصفحة';
  }

  @override
  String overviewLateDays(String days) {
    return 'متأخرة $days';
  }

  @override
  String get overviewDueToday => 'اليوم';

  @override
  String get overviewDueTomorrow => 'غدًا';

  @override
  String get overviewDueInTwoDays => 'بعد يومين';

  @override
  String overviewDueInDays(String days) {
    return 'بعد $days';
  }

  @override
  String overviewTaskDeadline(String when) {
    return 'الموعد: $when';
  }

  @override
  String overviewTaskDeadlineToday(String time) {
    return 'اليوم $time';
  }

  @override
  String get overviewHabitNotLogged => 'لم تُسجَّل بعد';

  @override
  String overviewAllDoneBoth(String tasks, String habits) {
    return 'أُنجز $tasks و$habits اليوم.';
  }

  @override
  String overviewAllDoneTasksOnly(String tasks) {
    return 'أُنجز $tasks اليوم.';
  }

  @override
  String overviewAllDoneHabitsOnly(String habits) {
    return 'أُنجز $habits اليوم.';
  }

  @override
  String get overviewQuietDay =>
      'يوم هادئ. لا مهام ولا عادات ولا مواعيد قريبة.';

  @override
  String get overviewNewTodayBody =>
      'ستجد هنا المتأخر ومهام اليوم والعادات المتبقية والمواعيد القريبة، مرتبة بحسب الوقت والأولوية.';

  @override
  String get overviewNumbersTitle => 'أرقامك';

  @override
  String get overviewNewNumbersBody =>
      'بعد أول يوم من العمل ستظهر هنا المهام المنجزة ووقت التركيز والعادات والنقاط، مع آخر 7 أيام.';

  @override
  String get overviewCardTasksTitle => 'مهام منجزة';

  @override
  String get overviewCardTasksSub => 'مهام اليوم';

  @override
  String get overviewCardTasksNone => 'لا مهام اليوم';

  @override
  String get overviewCardFocusTitle => 'وقت التركيز';

  @override
  String get overviewCardFocusNone => 'لا جلسات اليوم';

  @override
  String get overviewCardHabitsTitle => 'العادات';

  @override
  String overviewCardHabitsCommitment(int percent) {
    return 'الالتزام اليوم $percent%';
  }

  @override
  String get overviewCardHabitsNone => 'لا عادات اليوم';

  @override
  String overviewCardHabitsStreak(String days) {
    return 'أطول سلسلة: $days';
  }

  @override
  String overviewCardHabitsAvg(int percent) {
    return 'متوسط الالتزام: $percent%';
  }

  @override
  String get overviewCardXpTitle => 'نقاط الخبرة';

  @override
  String get overviewCardXpUnit => 'نقطة';

  @override
  String get overviewCardXpToday => 'اليوم';

  @override
  String get overviewCardXpNone => 'لا نقاط اليوم';

  @override
  String overviewUnitOfTotal(int total) {
    return 'من $total';
  }

  @override
  String get overviewHoursShort => 'س';

  @override
  String get overviewMinutesShort => 'د';

  @override
  String overviewDurationPair(String hours, String minutes) {
    return '$hours و$minutes';
  }

  @override
  String overviewWeekReadout(String value) {
    return 'الأسبوع: $value';
  }

  @override
  String overviewDayReadout(String weekday, String value) {
    return '$weekday: $value';
  }

  @override
  String overviewBarTodayMarker(String weekday) {
    return '$weekday (اليوم)';
  }

  @override
  String get overviewBarNoData => 'لا بيانات';

  @override
  String get overviewDeltaFirstTwoWeeks => 'تظهر المقارنة بعد أسبوعين من العمل';

  @override
  String get overviewDeltaSame => 'مثل الأسبوع السابق';

  @override
  String overviewDeltaMore(String value) {
    return 'أكثر بـ $value من الأسبوع السابق';
  }

  @override
  String overviewDeltaLess(String value) {
    return 'أقل بـ $value من الأسبوع السابق';
  }

  @override
  String overviewDeltaHigherPercent(int percent) {
    return 'أعلى بـ $percent% من الأسبوع السابق';
  }

  @override
  String overviewDeltaLowerPercent(int percent) {
    return 'أقل بـ $percent% من الأسبوع السابق';
  }

  @override
  String get overviewWeekdayShortMon => 'اثن';

  @override
  String get overviewWeekdayShortTue => 'ثلا';

  @override
  String get overviewWeekdayShortWed => 'أرب';

  @override
  String get overviewWeekdayShortThu => 'خمي';

  @override
  String get overviewWeekdayShortFri => 'جمع';

  @override
  String get overviewWeekdayShortSat => 'سبت';

  @override
  String get overviewWeekdayShortSun => 'أحد';

  @override
  String get overviewAchievementsTitle => 'إنجازاتك هذا الأسبوع';

  @override
  String get overviewNewAchievementsTitle => 'إنجازاتك';

  @override
  String get overviewNewAchievementsBody =>
      'أفضل أيامك وأطول سلسلة عادة ومشروع أنهيته وأكثر مهمة نالت تركيزًا، حين تصبح صحيحة فقط.';

  @override
  String overviewAchBestDay(String weekday, String tasks) {
    return 'أفضل يوم هذا الأسبوع: $weekday، أنجزت $tasks.';
  }

  @override
  String overviewAchStreak(String habit, String days) {
    return 'أطول سلسلة عادة: $habit، $days متتالية.';
  }

  @override
  String overviewAchProject(String project) {
    return 'اكتمل مشروع «$project» هذا الأسبوع.';
  }

  @override
  String overviewAchFocus(String task, String duration) {
    return 'أكثر مهمة نالت تركيزًا: $task، $duration.';
  }

  @override
  String get overviewProjectsTitle => 'مشاريع قيد التنفيذ';

  @override
  String overviewProjectNext(String title) {
    return 'التالي: $title';
  }

  @override
  String get overviewProjectsAll => 'كل المشاريع';

  @override
  String get introClose => 'إغلاق';

  @override
  String get introSkip => 'تخطٍّ';

  @override
  String get introNext => 'التالي';

  @override
  String get introPrev => 'السابق';

  @override
  String get introStart => 'ابدأ';

  @override
  String get introGotIt => 'فهمت';

  @override
  String get introNever => 'لا تعرض هذا مرة أخرى';

  @override
  String introStepText(int i, int n) {
    return '$i من $n';
  }

  @override
  String introStepLabel(int i, int n) {
    return 'الخطوة $i من $n';
  }

  @override
  String get introSoon => 'قريبًا';

  @override
  String get introAchieveWelcome1Title => 'أهلًا بك في «إنجاز»';

  @override
  String get introAchieveWelcome1Line =>
      'مكان هادئ لمهامك ومشاريعك وعاداتك وأفكارك الكبيرة، نعرّفك به في دقيقة.';

  @override
  String get introAchieveWelcome2Title => 'فكرة «إنجاز»';

  @override
  String get introAchieveWelcome2Line =>
      'نحوّل ما تريده إلى خطوات صغيرة، ونراها تكبر يومًا بعد يوم.';

  @override
  String get introAchieveLineOverview =>
      'سكرتيرك اليومي: ما عليك اليوم، وأرقامك، وما أنجزته هذا الأسبوع.';

  @override
  String get introAchieveLineTasks =>
      'جزءان: «مهام» لما تنجزه مرة واحدة، و«مشاريع» للأهداف الأكبر.';

  @override
  String get introAchieveLineMatrix =>
      'نفرّق بين الأهم والأعجل، لمهامك ومهام مشاريعك.';

  @override
  String get introAchieveLineHabits => 'نبني الأشياء الصغيرة التي تتكرر.';

  @override
  String get introAchieveLineMaps =>
      'نفتح الفكرة الكبيرة إلى فروع ومهام، ونحوّلها إلى مشروع.';

  @override
  String get introAchieveLineFocus =>
      'جلسات قصيرة بلا تشتّت، تتخللها استراحات.';

  @override
  String get introAchieveWelcome3Title => 'نعرّفك ثم نترك لك المكان';

  @override
  String get introAchieveWelcome3Line => 'كل جزء جديد يعرّف نفسه في جملتين.';

  @override
  String get introPromiseLabel => 'وعد';

  @override
  String get introAchieveWelcome3Promise =>
      'اختر «لا تعرض هذا مرة أخرى» فلا يظهر هذا التعريف ثانية.';

  @override
  String get introTasksLead => 'هنا جزءان في أعلى الصفحة: «مهام» و«مشاريع».';

  @override
  String get introTasksPoint1 =>
      '«مهام»: كل مهمة شيء واحد تنجزه، تُضاف بسطر واحد ولا تنقسم إلى خطوات.';

  @override
  String get introTasksPoint2 =>
      '«مشاريع»: هدف أكبر فيه فروع ومهام، ويكتمل كلما أنجزت مهامه. ولكل مشروع خريطة إن أردت.';

  @override
  String get introTasksPoint3 =>
      'مهام المشاريع المؤرَّخة تظهر في «اليوم» والمصفوفة باسم مشروعها، وتنال نقاطًا عند إكمالها أول مرة.';

  @override
  String get introMatrixLead => 'هنا نفرّق بين الأهم والأعجل.';

  @override
  String get introMatrixPoint1 =>
      'أربعة أقسام: «افعل أولاً» و«خطط له» و«فوّض» و«تجاهل».';

  @override
  String get introMatrixPoint2 =>
      'تنتقل المهمة بين الأقسام بالسحب كلما تغيّرت أولويتها. على الهاتف تفتح القسم لترى مهامه.';

  @override
  String get introMatrixPoint3 =>
      'وتظهر هنا مهام المشاريع المؤرَّخة باسم مشروعها، ويمكن إضافة مهمة مباشرة داخل أي قسم.';

  @override
  String get introHabitsLead => 'هنا نبني الأشياء الصغيرة التي تتكرر.';

  @override
  String get introHabitsPoint1 =>
      'لكل عادة أيامها وهدفها اليومي: مرة واحدة أو عدّ.';

  @override
  String get introHabitsPoint2 =>
      'يُسجَّل إنجاز اليوم بلمسة، أو «⁦+1⁩» للعدّاد.';

  @override
  String get introHabitsPoint3 =>
      'ويظهر تتابع العادة وآخر خمسة أسابيع في ورقتها.';

  @override
  String get introMapsLead => 'هنا تتفرّع الفكرة الكبيرة إلى أفكار أصغر.';

  @override
  String get introMapsPoint1 =>
      'كل خريطة تبدأ من فكرة مركزية، ولكل نوع شكله: فكرة رئيسية، وفرع، ومهمة، وملاحظة.';

  @override
  String get introMapsPoint2 =>
      'تُضاف الأفكار بزر «+» بجانبها. المهمة لا يتفرّع منها شيء، ولها ملاحظة واحدة فقط.';

  @override
  String get introMapsPoint3 =>
      'حوّل الخريطة إلى مشروع لتحدد لمهامها الأولوية والتواريخ، وما تغيّره في أحدهما يظهر في الآخر.';

  @override
  String get introFocusLead =>
      'هنا تعمل على شيء واحد في كل مرة، بجلسات قصيرة تتخللها استراحات.';

  @override
  String get introFocusPoint1 => 'اختر 25/5 أو 50/10، أو عدّل الدقائق بنفسك.';

  @override
  String get introFocusPoint2 =>
      'اربط الجلسة بمهمة مفتوحة، ولو كانت داخل مشروع، أو ابدأ بدون مهمة.';

  @override
  String get introFocusPoint3 =>
      'تنال نقاطًا عن كل جلسة مكتملة بحسب طولها، بحد أقصى 120 نقطة في اليوم.';

  @override
  String get introReplayTitle => 'إعادة عرض التعريفات';

  @override
  String get introReplayHelp =>
      'تظهر كل التعريفات مرة أخرى عند دخول كل عالم وتبويب.';

  @override
  String get introReplayToast => 'ستظهر التعريفات مرة أخرى';

  @override
  String get focusModeFocus => 'تركيز';

  @override
  String get focusModeShortBreak => 'استراحة قصيرة';

  @override
  String get focusModeLongBreak => 'استراحة طويلة';

  @override
  String get focusModeGroupLabel => 'نوع الجلسة';

  @override
  String get focusTimerLabel => 'المؤقت';

  @override
  String get focusStart => 'ابدأ';

  @override
  String get focusPause => 'إيقاف مؤقت';

  @override
  String get focusResume => 'استئناف';

  @override
  String get focusReset => 'إعادة';

  @override
  String get focusSkip => 'تخطّي';

  @override
  String get focusMinusMinute => 'إنقاص دقيقة';

  @override
  String get focusPlusMinute => 'إضافة دقيقة';

  @override
  String get focusMinuteShort => 'دقيقة';

  @override
  String get focusPausedMark => 'متوقف مؤقتًا';

  @override
  String get focusChimeOn => 'الصوت';

  @override
  String get focusChimeOff => 'صامت';

  @override
  String get focusChimeOnLabel => 'صوت التنبيه عند الانتهاء: مفعّل';

  @override
  String get focusChimeOffLabel => 'صوت التنبيه عند الانتهاء: صامت';

  @override
  String get focusPresetLabel => 'الإعداد المسبق';

  @override
  String get focusPreset25 => '25/5';

  @override
  String get focusPreset50 => '50/10';

  @override
  String get focusPresetCustom => 'مخصص';

  @override
  String get focusSettingsLabel => 'إعدادات الجلسة';

  @override
  String get focusLoading => 'جارٍ التحميل';

  @override
  String get focusLoadError => 'تعذّر تحميل جلساتك. حاول مرة أخرى.';

  @override
  String get focusRetry => 'حاول مرة أخرى';

  @override
  String get focusSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String focusCompleted(int xp) {
    String _temp0 = intl.Intl.pluralLogic(
      xp,
      locale: localeName,
      other: '$xp نقطة',
      many: '$xp نقطة',
      few: '$xp نقاط',
      two: '$xp نقطة',
      one: '$xp نقطة',
      zero: '$xp نقطة',
    );
    return 'اكتملت جلسة التركيز · +$_temp0';
  }

  @override
  String get focusCompletedCapped =>
      'اكتملت جلسة التركيز · بلغت حد نقاط التركيز اليوم';

  @override
  String get focusBreakFinished => 'انتهت الاستراحة';

  @override
  String focusSemanticsRemaining(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'متبقٍ $minutes دقيقة',
      many: 'متبقٍ $minutes دقيقة',
      few: 'متبقٍ $minutes دقائق',
      two: 'متبقٍ دقيقتان',
      one: 'متبقٍ دقيقة واحدة',
      zero: 'متبقٍ $minutes دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get focusSemanticsUnderMinute => 'متبقٍ أقل من دقيقة';

  @override
  String get focusRemainingUnderMinuteInline => 'متبقٍ أقل من دقيقة';

  @override
  String focusSemanticsCountdown(String mode, String remaining) {
    return '$mode · $remaining';
  }

  @override
  String focusAnnounceStarted(String mode, int minutes) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'focus': 'بدأت جلسة التركيز',
      'shortBreak': 'بدأت الاستراحة القصيرة',
      'other': 'بدأت الاستراحة الطويلة',
    });
    String _temp1 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      many: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '$minutes دقيقة',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String focusAnnouncePaused(String remaining) {
    return 'أُوقف المؤقت مؤقتًا، $remaining';
  }

  @override
  String focusAnnounceResumed(String remaining) {
    return 'استؤنف المؤقت، $remaining';
  }

  @override
  String focusAnnounceModeChanged(String mode, int minutes) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'focus': 'التركيز',
      'shortBreak': 'الاستراحة القصيرة',
      'other': 'الاستراحة الطويلة',
    });
    String _temp1 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      many: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '$minutes دقيقة',
    );
    return 'تم اختيار $_temp0، $_temp1';
  }

  @override
  String get focusTaskLabel => 'المهمة المرتبطة';

  @override
  String get focusNoTask => 'بدون مهمة';

  @override
  String get focusNoOpenTasks => 'لا مهام مفتوحة';

  @override
  String get focusNoOpenTasksHint =>
      'أضف مهمة من «المهام» وستظهر هنا لتربطها بجلسة التركيز.';

  @override
  String get focusTaskPickerTitle => 'اختيار مهمة';

  @override
  String focusSessionOf(int current, int total) {
    return 'جلسة $current من $total';
  }

  @override
  String focusSessionsAllDone(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'اكتملت الجلسات $total من $total',
      one: 'اكتملت الجلسة',
    );
    return '$_temp0';
  }

  @override
  String get focusClose => 'إغلاق';

  @override
  String get focusTaskToday => 'اليوم';

  @override
  String get focusTaskTomorrow => 'غدًا';

  @override
  String get focusStatsLabel => 'الإجمالي';

  @override
  String get focusStatsSessions => 'جلسة';

  @override
  String get focusStatsMinutes => 'دقيقة تركيز';

  @override
  String get focusStatsXp => 'نقطة تركيز';

  @override
  String get focusHistoryTitle => 'الجلسات المكتملة';

  @override
  String focusMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      many: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: '$minutes دقيقة',
      one: '$minutes دقيقة',
      zero: '$minutes دقيقة',
    );
    return '$_temp0';
  }

  @override
  String focusXpAwarded(int xp) {
    String _temp0 = intl.Intl.pluralLogic(
      xp,
      locale: localeName,
      other: '⁦+$xp⁩ نقطة',
      many: '⁦+$xp⁩ نقطة',
      few: '⁦+$xp⁩ نقاط',
      two: '⁦+$xp⁩ نقطة',
      one: '⁦+$xp⁩ نقطة',
      zero: '⁦+$xp⁩ نقطة',
    );
    return '$_temp0';
  }

  @override
  String get focusHistoryYesterday => 'أمس';

  @override
  String get focusHistoryDayPattern => 'd MMMM';

  @override
  String get focusHistoryDayYearPattern => 'd MMMM y';

  @override
  String get focusLoadingMore => 'جارٍ تحميل المزيد';

  @override
  String get focusEmptyTitle => 'ستظهر هنا جلسات التركيز التي تكملها.';

  @override
  String get focusEmptyStart => 'ابدأ جلسة تركيز';

  @override
  String get focusHistoryErrorTitle => 'تعذّر تحميل جلساتك';

  @override
  String get focusHistoryErrorBody =>
      'المؤقت يعمل كالمعتاد. تحقق من الاتصال ثم حاول مرة أخرى.';

  @override
  String get focusNotifyFocusEnded => 'انتهت جلسة التركيز';

  @override
  String get focusNotifyBreakEnded => 'انتهت الاستراحة';

  @override
  String get focusFloatingTimer => 'عرض المؤقت فوق الصفحات';

  @override
  String get focusFloatingTimerHint =>
      'يبقى مؤقت صغير ظاهرًا في زاوية الصفحة أثناء الجلسة.';

  @override
  String focusFloatingSemantics(String mode, String time) {
    return '$mode · $time متبقية. افتح التركيز';
  }

  @override
  String focusFloatingSemanticsPaused(String mode, String time) {
    return '$mode · متوقف مؤقتًا، $time متبقية. افتح التركيز';
  }

  @override
  String get focusCustomTitle => 'مدد مخصصة';

  @override
  String get focusCustomLead => 'اختر مدة كل وضع بالدقائق.';

  @override
  String get focusCustomUnit => 'دقيقة';

  @override
  String get focusCustomRangeError => 'أدخل رقمًا من 1 إلى 180';

  @override
  String get focusCustomStopNote => 'سيتوقف المؤقت الحالي عند الحفظ.';

  @override
  String get focusCustomSave => 'حفظ';

  @override
  String get focusCustomCancel => 'إلغاء';

  @override
  String focusCustomMinus(String mode) {
    return 'إنقاص دقيقة · $mode';
  }

  @override
  String focusCustomPlus(String mode) {
    return 'إضافة دقيقة · $mode';
  }

  @override
  String focusCustomFieldSemantics(String mode, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      many: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '$minutes دقيقة',
    );
    return '$mode، $_temp0';
  }

  @override
  String get focusPlanTitle => 'إعداد التركيز للمهمة';

  @override
  String get focusPlanLead => 'اختر مدد الجلسة والاستراحات لهذه المهمة.';

  @override
  String get focusPlanEvery => 'استراحة طويلة بعد كل … جلسات';

  @override
  String focusPlanFocusRangeError(int max) {
    return 'أدخل رقمًا من 1 إلى $max';
  }

  @override
  String get focusPlanEveryRangeError => 'أدخل رقمًا من 2 إلى 8';

  @override
  String get focusPlanEveryMinus => 'إنقاص عدد الجلسات قبل الاستراحة الطويلة';

  @override
  String get focusPlanEveryPlus => 'زيادة عدد الجلسات قبل الاستراحة الطويلة';

  @override
  String focusPlanEverySemantics(int count) {
    return 'استراحة طويلة بعد كل $count جلسات';
  }

  @override
  String get focusPlanEdit => 'تعديل الإعداد';

  @override
  String focusPlanSummary(int focus, int short, int long, int every) {
    return 'تركيز $focus د · استراحة $short د · طويلة $long د كل $every جلسات';
  }

  @override
  String get focusPlanSaveFailed => 'تعذّر حفظ إعداد التركيز';

  @override
  String get focusTaskDoneTitle => 'المهمة خلصت؟';

  @override
  String focusTaskDoneBody(String title) {
    return 'خلّصت وقت التركيز المحدد لمهمة «$title».';
  }

  @override
  String get focusTaskDoneYes => 'أيوه، خلصت';

  @override
  String get focusTaskDoneNo => 'لسه';

  @override
  String get focusTaskDoneCompleted => 'تم إنجاز المهمة';

  @override
  String get focusTaskDoneFailed => 'تعذّر إنجاز المهمة';

  @override
  String get focusFullscreenEnter => 'ملء الشاشة';

  @override
  String get focusFullscreenExit => 'خروج من ملء الشاشة';

  @override
  String get focusFullscreenEscHint => 'اضغط Esc للخروج';

  @override
  String focusFullscreenSemantics(String mode, String time) {
    return '$mode، $time متبقية';
  }

  @override
  String get projectsRetry => 'إعادة المحاولة';

  @override
  String get projectsClose => 'إغلاق';

  @override
  String get projectsCancel => 'إلغاء';

  @override
  String get projectsUndo => 'تراجع';

  @override
  String get projectsListTitle => 'مشاريعي';

  @override
  String projectsListActiveCount(int count) {
    return '$count نشطة';
  }

  @override
  String get projectsListFinishedHeading => 'مشاريع مكتملة';

  @override
  String get projectsListEmptyTitle => 'لا مشاريع بعد';

  @override
  String get projectsListEmptyBody =>
      'المشروع هدف كبير يتكون من أجزاء. ابدأ بمشروعك الأول.';

  @override
  String get projectsListNew => 'مشروع جديد';

  @override
  String get projectsListLoading => 'جارٍ تحميل المشاريع';

  @override
  String get projectsListFailure => 'تعذّر تحميل المشاريع';

  @override
  String get projectsListFailureBody => 'تأكد من الاتصال ثم أعد المحاولة.';

  @override
  String get projectsCardFinished => 'مكتمل';

  @override
  String get projectsCardLinked => 'خريطة';

  @override
  String get projectsCardNoTasks => 'لا مهام بعد';

  @override
  String projectsCardProgress(int done, int total) {
    return '$done من $total';
  }

  @override
  String projectsCardDeadline(String date) {
    return 'الموعد $date';
  }

  @override
  String projectsCardOverdue(String date) {
    return 'متأخر · $date';
  }

  @override
  String projectsCardSemantics(String name, int done, int total) {
    return '$name، $done من $total';
  }

  @override
  String get projectsPageBack => 'رجوع إلى المشاريع';

  @override
  String get projectsPageMenu => 'خيارات المشروع';

  @override
  String get projectsPageLoading => 'جارٍ تحميل المشروع';

  @override
  String get projectsPageFailure => 'تعذّر تحميل المشروع';

  @override
  String get projectsPageGoneTitle => 'المشروع لم يعد موجودًا';

  @override
  String get projectsPageGoneBody =>
      'حُذف المشروع من جهاز آخر أو من حساب مختلف.';

  @override
  String get projectsPageGoneBack => 'العودة إلى المشاريع';

  @override
  String get projectsPageEmptyTitle => 'المشروع فاضي';

  @override
  String get projectsPageEmptyBody => 'ابدأ بمهمة أو بمهمة فرعية تجمع مهامًا.';

  @override
  String projectsPageTasksProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total مهمة',
      many: '$total مهمة',
      few: '$total مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا مهام',
    );
    return '$done من $_temp0';
  }

  @override
  String get projectsPageFinished => 'مكتمل';

  @override
  String projectsPageProgressSemantics(int done, int total) {
    return 'تقدم المشروع: $done من $total';
  }

  @override
  String projectsPageFinishedAnnounce(String name) {
    return 'أنجزت «$name»';
  }

  @override
  String get projectsMenuEditProject => 'تعديل المشروع';

  @override
  String get projectsMenuOpenMap => 'فتح الخريطة';

  @override
  String get projectsMenuConvertToMap => 'تحويل إلى خريطة';

  @override
  String get projectsMenuAddNote => 'إضافة ملاحظة';

  @override
  String get projectsMenuDeleteProject => 'حذف المشروع';

  @override
  String get projectsLinkedMapNote => 'مرتبط بخريطة';

  @override
  String get projectsBranchMenu => 'خيارات المهمة الفرعية';

  @override
  String get projectsBranchFinished => 'مكتملة';

  @override
  String get projectsBranchEmpty => 'فارغة';

  @override
  String projectsBranchCount(int done, int total) {
    return '$done من $total';
  }

  @override
  String get projectsBranchStateOpen => 'مفتوحة';

  @override
  String get projectsBranchStateClosed => 'مغلقة';

  @override
  String projectsBranchSemantics(
    String name,
    int done,
    int total,
    String state,
  ) {
    return '$name، $done من $total، $state';
  }

  @override
  String projectsBranchFinishedAnnounce(String name) {
    return 'أنجزت المهمة الفرعية «$name»';
  }

  @override
  String get projectsMenuEditBranch => 'تعديل المهمة الفرعية';

  @override
  String get projectsMenuAddToBranch => 'إضافة داخلها';

  @override
  String get projectsMenuMoveTo => 'نقل إلى مهمة فرعية';

  @override
  String get projectsMenuDelete => 'حذف';

  @override
  String get projectsTaskMenu => 'خيارات المهمة';

  @override
  String get projectsTaskComplete => 'إنجاز المهمة';

  @override
  String get projectsTaskReopen => 'إعادة فتح المهمة';

  @override
  String get projectsTaskToday => 'اليوم';

  @override
  String get projectsTaskOverdue => 'متأخرة';

  @override
  String get projectsTaskAfterProject => 'بعد موعد المشروع';

  @override
  String get projectsTaskAfterProjectBranch => 'بعد موعد المشروع';

  @override
  String projectsTaskDate(String date) {
    return '$date';
  }

  @override
  String projectsTaskDeadline(String date) {
    return 'الموعد $date';
  }

  @override
  String projectsTaskMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get projectsMenuEditTask => 'تعديل المهمة';

  @override
  String get projectsNoteMenu => 'خيارات الملاحظة';

  @override
  String get projectsNoteShow => 'عرض الملاحظة';

  @override
  String get projectsNoteHide => 'إخفاء الملاحظة';

  @override
  String get projectsMenuEditNote => 'تعديل الملاحظة';

  @override
  String get projectsAddTask => 'أضف مهمة';

  @override
  String get projectsAddToProject => 'أضف إلى المشروع';

  @override
  String get projectsAddTaskHint => 'اسم المهمة';

  @override
  String get projectsAddBranchHint => 'اسم المهمة الفرعية';

  @override
  String get projectsAddNoteHint => 'نص الملاحظة';

  @override
  String get projectsAddKindTask => 'مهمة';

  @override
  String get projectsAddKindBranch => 'مهمة فرعية';

  @override
  String get projectsAddSubmit => 'إضافة';

  @override
  String get projectsAddKindGroup => 'نوع ما تضيفه';

  @override
  String get projectsMoveTitle => 'نقل إلى';

  @override
  String get projectsMoveToProject => 'المشروع نفسه';

  @override
  String get projectsMoveLiftHint => 'اضغط مطولًا لنقل الصف';

  @override
  String get projectsMoveLifted => 'رُفع الصف. اسحبه إلى مكانه';

  @override
  String get projectsMoveDropInto => 'انقل إلى هنا';

  @override
  String get projectsMoveFailed => 'تعذّر النقل';

  @override
  String get projectsDeleteProjectTitle => 'حذف المشروع؟';

  @override
  String projectsDeleteProjectBody(int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks مهمة',
      many: '$tasks مهمة',
      few: '$tasks مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا مهام',
    );
    return 'سيُحذف المشروع وكل ما فيه ($_temp0).';
  }

  @override
  String get projectsDeleteProjectLinkedNote =>
      'للمشروع خريطة مرتبطة. يمكنك إبقاؤها أو حذفها معه.';

  @override
  String get projectsDeleteProjectBoth => 'حذف المشروع والخريطة';

  @override
  String get projectsDeleteProjectOnly => 'حذف المشروع فقط';

  @override
  String get projectsDeleteBranchTitle => 'حذف المهمة الفرعية؟';

  @override
  String projectsDeleteBranchBody(int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks مهمة',
      many: '$tasks مهمة',
      few: '$tasks مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا مهام',
    );
    return 'ستُحذف المهمة الفرعية وكل ما فيها ($_temp0).';
  }

  @override
  String get projectsDeleteConfirm => 'حذف';

  @override
  String get projectsTaskDeletedToast => 'حُذفت المهمة';

  @override
  String get projectsNoteDeletedToast => 'حُذفت الملاحظة';

  @override
  String get projectsSheetNew => 'مشروع جديد';

  @override
  String get projectsSheetEdit => 'تعديل المشروع';

  @override
  String get projectsNameLabel => 'اسم المشروع';

  @override
  String get projectsNameHint => 'مثال: أعمل تطبيقًا';

  @override
  String get projectsNameRequired => 'اكتب اسم المشروع';

  @override
  String get projectsDescriptionLabel => 'وصف';

  @override
  String get projectsDescriptionHint => 'ما الهدف من المشروع؟';

  @override
  String get projectsBranchSheetNew => 'مهمة فرعية جديدة';

  @override
  String get projectsBranchSheetEdit => 'تعديل المهمة الفرعية';

  @override
  String get projectsBranchTitleLabel => 'اسم المهمة الفرعية';

  @override
  String get projectsBranchTitleHint => 'مثال: التصميم';

  @override
  String get projectsBranchTitleRequired => 'اكتب اسم المهمة الفرعية';

  @override
  String get projectsNoteSheetEdit => 'تعديل الملاحظة';

  @override
  String get projectsNoteTextLabel => 'نص الملاحظة';

  @override
  String get projectsNoteTextRequired => 'اكتب نص الملاحظة';

  @override
  String get projectsStartLabel => 'البداية';

  @override
  String get projectsDeadlineLabel => 'الموعد النهائي';

  @override
  String get projectsNoDate => 'بلا تاريخ';

  @override
  String get projectsClearDate => 'مسح التاريخ';

  @override
  String get projectsDeadlineBeforeStart => 'الموعد النهائي قبل البداية';

  @override
  String get projectsSave => 'حفظ';

  @override
  String get projectsSaving => 'جارٍ الحفظ…';

  @override
  String get projectsSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String get projectsDiscardQuestion => 'تجاهل التغييرات؟';

  @override
  String get projectsDiscard => 'تجاهل';

  @override
  String get projectsKeepEditing => 'متابعة التعديل';

  @override
  String get projectsErrorSignIn => 'سجّل الدخول للمتابعة.';

  @override
  String get projectsErrorNotFound => 'لم يعد هذا العنصر موجودًا.';

  @override
  String get projectsErrorInvalidParent => 'لا يمكن وضعه هنا.';

  @override
  String get projectsErrorInvalidMove => 'لا يمكن نقله إلى هذا المكان.';

  @override
  String get projectsErrorNotRestorable => 'لا يمكن التراجع عن هذا الحذف.';

  @override
  String get projectsErrorNotDeleted => 'العنصر لم يُحذف.';

  @override
  String get projectsErrorAccount => 'الحساب تغيّر. أعد فتح المشاريع.';

  @override
  String get projectsErrorUnreadable => 'تعذّرت قراءة المشاريع من الجهاز.';

  @override
  String get projectsErrorGeneric => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get projectsErrorMapConflict =>
      'تعذّر تحويل هذه الخريطة إلى مشروع: بعض أفكارها مستخدمة في مشروع أقدم.';

  @override
  String get projectsValidationNameRequired => 'اكتب اسم المشروع.';

  @override
  String get projectsValidationTitleRequired => 'اكتب العنوان.';

  @override
  String get projectsValidationTextRequired => 'اكتب النص.';

  @override
  String get projectsValidationInvalidValue =>
      'قيمة غير صالحة. راجع التواريخ والحقول.';
}
