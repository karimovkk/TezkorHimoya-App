import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/uz_script.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';

/// Vazifa matnlari: bosqich, filtr, muhimlik, muddat va amallar — ilova
/// tilida va yozuvida (kirill, yangi lotin — `inUzScript`).
abstract final class TaskLabels {
  static String langOf(BuildContext context) => Localizations.localeOf(context).toString();

  static String stage(AppLocalizations l, TaskStage s) => switch (s) {
    TaskStage.todo => l.tasksStageTodo,
    TaskStage.doing => l.tasksStageDoing,
    TaskStage.review => l.tasksStageReview,
    TaskStage.done => l.tasksStageDone,
  };

  static IconData stageIcon(TaskStage s) => switch (s) {
    TaskStage.todo => AppIcons.checklist,
    TaskStage.doing => AppIcons.timer,
    TaskStage.review => AppIcons.visibility,
    TaskStage.done => AppIcons.success,
  };

  /// Bosqich glifi (fonsiz, bir rangli): bosqichlar qatori, bo'sh holat va
  /// tafsilot boshida.
  static String stageImage(TaskStage s) => switch (s) {
    TaskStage.todo => 'assets/images/glyphs/checklist.png',
    TaskStage.doing => 'assets/images/statuses/work.png',
    TaskStage.review => 'assets/images/glyphs/visibility.png',
    TaskStage.done => 'assets/images/statuses/done.png',
  };

  /// Filtr glifi (bo'sh holat kartasi).
  static String filterImage(TaskFilter f) => switch (f) {
    TaskFilter.all => 'assets/images/glyphs/checklist.png',
    TaskFilter.today => 'assets/images/glyphs/calendar.png',
    TaskFilter.overdue => 'assets/images/glyphs/calendar.png',
    TaskFilter.todo => stageImage(TaskStage.todo),
    TaskFilter.doing => stageImage(TaskStage.doing),
    TaskFilter.review => stageImage(TaskStage.review),
    TaskFilter.done => stageImage(TaskStage.done),
  };

  /// Muhimlik belgisi: yuqori — olov, o'rta — ↑, past — ↓ (ustunli glif "internet belgisi"ga o'xshardi).
  static IconData priorityIcon(String p) => switch (TaskRules.priorityOf(p)) {
    'high' => AppIcons.priorityHigh,
    'low' => AppIcons.priorityLow,
    _ => AppIcons.priorityMedium,
  };

  static String filter(AppLocalizations l, TaskFilter f) => switch (f) {
    TaskFilter.all => l.tasksFilterAll,
    TaskFilter.today => l.tasksFilterToday,
    TaskFilter.overdue => l.tasksFilterOverdue,
    TaskFilter.todo => l.tasksStageTodo,
    TaskFilter.doing => l.tasksStageDoing,
    TaskFilter.review => l.tasksStageReview,
    TaskFilter.done => l.tasksStageDone,
  };

  static String emptyFilter(AppLocalizations l, TaskFilter f) => switch (f) {
    TaskFilter.all => l.tasksEmptyTitle,
    TaskFilter.today => l.tasksEmptyToday,
    TaskFilter.overdue => l.tasksEmptyOverdue,
    TaskFilter.todo => l.tasksEmptyTodo,
    TaskFilter.doing => l.tasksEmptyDoing,
    TaskFilter.review => l.tasksEmptyReview,
    TaskFilter.done => l.tasksEmptyDone,
  };

  /// "Yuqori" / "O'rta" / "Past" (forma qiymati).
  static String priority(AppLocalizations l, String p) => switch (TaskRules.priorityOf(p)) {
    'high' => l.tasksPriorityHigh,
    'low' => l.tasksPriorityLow,
    _ => l.tasksPriorityMedium,
  };

  /// "Yuqori muhimlik" (kartada).
  static String priorityTag(AppLocalizations l, String p) => switch (TaskRules.priorityOf(p)) {
    'high' => l.tasksPriorityHighTag,
    'low' => l.tasksPriorityLowTag,
    _ => l.tasksPriorityMediumTag,
  };

  /// Keyingi bosqichga o'tkazuvchi asosiy amal nomi.
  static String nextAction(AppLocalizations l, TaskStage next) => switch (next) {
    TaskStage.doing => l.tasksActionStart,
    TaskStage.review => l.tasksActionToReview,
    TaskStage.done => l.tasksActionDone,
    TaskStage.todo => l.tasksActionUnblock,
  };

  static IconData nextIcon(TaskStage next) => switch (next) {
    TaskStage.doing => AppIcons.play,
    TaskStage.review => AppIcons.visibility,
    TaskStage.done => AppIcons.check,
    TaskStage.todo => AppIcons.play,
  };

  static final _dayDash = RegExp(r'(\d)-(?=\p{L})', unicode: true);

  /// "25-noyabr" qator oxirida "25-" / "noyabr" bo'lib bo'linmasin (U+2060).
  static String _glue(String s) => s.replaceAllMapped(_dayDash, (m) => '${m[1]}-\u2060');

  static String _intl(String lang) => switch (lang.split(RegExp('[-_]')).first.toLowerCase()) {
    'ru' => 'ru',
    'en' => 'en',
    _ => 'uz',
  };

  /// "25-noyabr" (yil boshqa bo'lsa — "25-noyabr, 2027").
  static String day(DateTime d, String lang, {required DateTime today}) {
    try {
      final f = d.year == today.year ? DateFormat.MMMMd(_intl(lang)) : DateFormat.yMMMMd(_intl(lang));
      return _glue(inUzScript(f.format(d), lang));
    } catch (_) {
      return formatDate(d);
    }
  }

  /// Qisqa sana: "28-noy" (yil boshqa bo'lsa — "28-noy 2027").
  static String dayShort(DateTime d, String lang, {required DateTime today}) {
    try {
      final f = d.year == today.year ? DateFormat.MMMd(_intl(lang)) : DateFormat.yMMMd(_intl(lang));
      return _glue(inUzScript(f.format(d).replaceAll('.', ''), lang));
    } catch (_) {
      return formatDate(d);
    }
  }

  /// Muddat guruhi nomi.
  static String time(AppLocalizations l, TaskTime t) => switch (t) {
    TaskTime.overdue => l.tasksTimeOverdue,
    TaskTime.today => l.tasksTimeToday,
    TaskTime.week => l.tasksTimeWeek,
    TaskTime.later => l.tasksTimeLater,
    TaskTime.noDue => l.tasksTimeNoDue,
    TaskTime.done => l.tasksStageDone,
  };

  /// Kartadagi muddat qatori: "Muddat: 25-noyabr", "Muddat: bugun" yoki
  /// "Muddati o'tgan · 20-noyabr" ('' — muddat yo'q).
  static String due(AppLocalizations l, WorkTask t, String lang, {required DateTime today}) {
    final d = TaskRules.parseDay(t.dueDate);
    if (d == null) return '';
    final key = TaskRules.dayKey(today);
    final text = day(d, lang, today: today);
    if (TaskRules.overdue(t, key)) return l.tasksOverdue(text);
    if (TaskRules.open(t) && TaskRules.dueToday(t, key)) return l.tasksDueToday;
    return l.tasksDue(text);
  }
}
