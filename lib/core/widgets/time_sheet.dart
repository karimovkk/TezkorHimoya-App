import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Vaqt tanlash oynasini pastdan ochadi (2026-11-20 — Material
/// `showTimePicker` o'rniga, ilova uslubida): soat va daqiqa g'ildiraklari,
/// 24 soatlik. Natija — tanlangan vaqt ("Tayyor"), null — yopildi.
///
/// [min] / [max] — eng erta va eng kech vaqt (masalan, ish tugashi
/// boshlanishidan keyin); oraliqdan tashqari qatorlar xira, g'ildirak u
/// yerga borsa vaqt chegaraga qaytadi. [minuteStep] — daqiqa qadami (5 →
/// 00, 05, 10…; 60 ning bo'luvchisiga keltiriladi — har soat 00 dan).
Future<TimeOfDay?> showTimeSheet(
  BuildContext context, {
  required String title,
  TimeOfDay? initial,
  TimeOfDay? min,
  TimeOfDay? max,
  int minuteStep = 1,
  String? confirmLabel,
}) {
  final now = TimeOfDay.now();
  return showActionSheet<TimeOfDay>(
    context,
    builder: (_) => TimeSheet(
      title: title,
      initial: initial ?? now,
      min: min,
      max: max,
      minuteStep: minuteStep,
      confirmLabel: confirmLabel,
    ),
  );
}

/// Sana tanlash oynasini pastdan ochadi (2026-11-20 — Material
/// `showDatePicker` o'rniga): kun, oy va yil g'ildiraklari (oy nomlari
/// ilova tilida). Natija — tanlangan kun (vaqtsiz, mahalliy), null — yopildi.
///
/// [min] / [max] — eng erta va eng kech sana (standart: 1900-yil va 50 yildan
/// keyin); oraliqdan tashqari qatorlar xira, g'ildirak u yerga borsa sana
/// chegaraga qaytadi.
Future<DateTime?> showDateSheet(
  BuildContext context, {
  required String title,
  DateTime? initial,
  DateTime? min,
  DateTime? max,
  String? confirmLabel,
}) {
  final now = DateTime.now();
  return showActionSheet<DateTime>(
    context,
    builder: (_) => DateSheet(
      title: title,
      initial: initial ?? DateTime(now.year, now.month, now.day),
      min: min ?? DateTime(1900),
      max: max ?? DateTime(now.year + 50, 12, 31),
      confirmLabel: confirmLabel,
    ),
  );
}

/// G'ildirak qatori balandligi (matn ×1 da) va ko'rinadigan qatorlar.
const _rowHeight = 40.0;
const _visibleRows = 5;

/// Vaqt oynasining tarkibi ([showTimeSheet]; testlar va ko'rinish uchun ochiq):
/// sarlavha, ostida tanlangan vaqt (katta, ko'k), soat : daqiqa
/// g'ildiraklari (tanlangan qator — och ko'k tasma), pastda "Tayyor" va
/// "Bekor qilish".
class TimeSheet extends StatefulWidget {
  const TimeSheet({
    super.key,
    required this.title,
    required this.initial,
    this.min,
    this.max,
    this.minuteStep = 1,
    this.confirmLabel,
  });

  final String title;
  final TimeOfDay initial;
  final TimeOfDay? min;
  final TimeOfDay? max;
  final int minuteStep;
  final String? confirmLabel;

  @override
  State<TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<TimeSheet> {
  /// Daqiqa qadami — 60 ning bo'luvchisi (har soat 00 dan boshlanadi).
  late final int _step = const [
    30,
    20,
    15,
    12,
    10,
    6,
    5,
    4,
    3,
    2,
    1,
  ].firstWhere((d) => d <= widget.minuteStep.clamp(1, 30));
  late TimeOfDay _time = _clamp(_snap(widget.initial));
  late final _hour = FixedExtentScrollController(initialItem: _time.hour);
  late final _minute = FixedExtentScrollController(initialItem: _time.minute ~/ _step);

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  static int _of(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Daqiqa qadamiga (eng yaqiniga, soat chegarasidan oshmasdan).
  TimeOfDay _snap(TimeOfDay t) {
    final m = math.min((t.minute / _step).round() * _step, 60 - _step);
    return TimeOfDay(hour: t.hour, minute: m);
  }

  /// Chegaradagi (qadamga mos) eng erta / eng kech vaqt.
  TimeOfDay? get _low {
    final v = widget.min;
    if (v == null) return null;
    final m = (_of(v) / _step).ceil() * _step;
    return m >= 24 * 60 ? null : TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  TimeOfDay? get _high {
    final v = widget.max;
    if (v == null) return null;
    final m = (_of(v) ~/ _step) * _step;
    return TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  TimeOfDay _clamp(TimeOfDay t) {
    final low = _low;
    final high = _high;
    if (low != null && _of(t) < _of(low)) return low;
    if (high != null && _of(t) > _of(high)) return high;
    return t;
  }

  bool _allowed(int minutes) {
    final low = _low;
    final high = _high;
    return (low == null || minutes >= _of(low)) && (high == null || minutes <= _of(high));
  }

  /// Soatda hech bo'lmasa bitta ruxsat etilgan daqiqa bormi.
  bool _hourAllowed(int h) {
    for (var m = 0; m < 60; m += _step) {
      if (_allowed(h * 60 + m)) return true;
    }
    return false;
  }

  void _set({int? hour, int? minute}) {
    final next = _clamp(TimeOfDay(hour: hour ?? _time.hour, minute: minute ?? _time.minute));
    if (next == _time) return;
    HapticFeedback.selectionClick();
    setState(() => _time = next);
    WidgetsBinding.instance.addPostFrameCallback((_) => _followAll());
  }

  void _followAll() {
    if (!mounted) return;
    _follow(_hour, _time.hour);
    _follow(_minute, _time.minute ~/ _step);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String two(int v) => v.toString().padLeft(2, '0');
    final minutes = 60 ~/ _step;
    return _WheelSheet(
      title: widget.title,
      shown: '${two(_time.hour)}:${two(_time.minute)}',
      confirmLabel: widget.confirmLabel ?? l.commonDone,
      onConfirm: () => Navigator.of(context).pop(_time),
      onScrollEnd: _followAll,
      maxWidth: 260,
      wheels: (row) => [
        Expanded(
          child: _Wheel(
            key: const ValueKey('time-sheet-hour'),
            controller: _hour,
            label: l.coreKitHour,
            itemExtent: row,
            count: 24,
            selected: _time.hour,
            text: two,
            enabled: _hourAllowed,
            onChanged: (i) => _set(hour: i),
          ),
        ),
        _Colon(height: row),
        Expanded(
          child: _Wheel(
            key: const ValueKey('time-sheet-minute'),
            controller: _minute,
            label: l.coreKitMinute,
            itemExtent: row,
            count: minutes,
            selected: _time.minute ~/ _step,
            text: (i) => two(i * _step),
            enabled: (i) => _allowed(_time.hour * 60 + i * _step),
            onChanged: (i) => _set(minute: i * _step),
          ),
        ),
      ],
    );
  }
}

/// Sana oynasining tarkibi ([showDateSheet]; testlar va ko'rinish uchun ochiq):
/// sarlavha, ostida tanlangan sana ("21 noyabr 2026"), kun · oy · yil
/// g'ildiraklari, pastda "Tayyor" va "Bekor qilish". Oy almashganda kun shu
/// oydagi kunlar soniga moslashadi (31 → 30/29/28).
class DateSheet extends StatefulWidget {
  const DateSheet({
    super.key,
    required this.title,
    required this.initial,
    required this.min,
    required this.max,
    this.confirmLabel,
  });

  final String title;
  final DateTime initial;
  final DateTime min;
  final DateTime max;
  final String? confirmLabel;

  @override
  State<DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<DateSheet> {
  late final DateTime _first = _day(widget.min);
  late final DateTime _last = _day(widget.max).isBefore(_first) ? _first : _day(widget.max);
  late DateTime _date = _clamp(_day(widget.initial));
  late final _dayWheel = FixedExtentScrollController(initialItem: _date.day - 1);
  late final _monthWheel = FixedExtentScrollController(initialItem: _date.month - 1);
  late final _yearWheel = FixedExtentScrollController(initialItem: _date.year - _first.year);

  @override
  void dispose() {
    _dayWheel.dispose();
    _monthWheel.dispose();
    _yearWheel.dispose();
    super.dispose();
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static int _daysIn(int year, int month) => DateTime(year, month + 1, 0).day;

  DateTime _clamp(DateTime d) {
    if (d.isBefore(_first)) return _first;
    if (d.isAfter(_last)) return _last;
    return d;
  }

  bool _inRange(DateTime d) => !d.isBefore(_first) && !d.isAfter(_last);

  /// Oy (shu yilda) oraliq bilan kesishadimi.
  bool _monthAllowed(int month) =>
      !DateTime(_date.year, month + 1, 0).isBefore(_first) && !DateTime(_date.year, month).isAfter(_last);

  void _set({int? year, int? month, int? day}) {
    final y = year ?? _date.year;
    final m = month ?? _date.month;
    final d = math.min(day ?? _date.day, _daysIn(y, m));
    final next = _clamp(DateTime(y, m, d));
    if (next == _date) return;
    HapticFeedback.selectionClick();
    setState(() => _date = next);
    WidgetsBinding.instance.addPostFrameCallback((_) => _followAll());
  }

  void _followAll() {
    if (!mounted) return;
    _follow(_dayWheel, _date.day - 1);
    _follow(_monthWheel, _date.month - 1);
    _follow(_yearWheel, _date.year - _first.year);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final names = l.coreKitMonths.split(',').map((m) => m.trim()).toList();
    final months = names.length == 12 ? names : [for (var m = 1; m <= 12; m++) m.toString().padLeft(2, '0')];
    final lang = Localizations.localeOf(context).toString();
    final shown = formatLongDate(_date, lang);
    return _WheelSheet(
      title: widget.title,
      shown: shown.isEmpty ? formatDate(_date) : shown,
      confirmLabel: widget.confirmLabel ?? l.commonDone,
      onConfirm: () => Navigator.of(context).pop(_date),
      onScrollEnd: _followAll,
      wheels: (row) => [
        Expanded(
          flex: 2,
          child: _Wheel(
            key: const ValueKey('date-sheet-day'),
            controller: _dayWheel,
            label: l.coreKitDay,
            itemExtent: row,
            count: _daysIn(_date.year, _date.month),
            selected: _date.day - 1,
            text: (i) => '${i + 1}',
            enabled: (i) => _inRange(DateTime(_date.year, _date.month, i + 1)),
            onChanged: (i) => _set(day: i + 1),
          ),
        ),
        Expanded(
          flex: 5,
          child: _Wheel(
            key: const ValueKey('date-sheet-month'),
            controller: _monthWheel,
            label: l.coreKitMonth,
            itemExtent: row,
            count: 12,
            selected: _date.month - 1,
            text: (i) => months[i],
            enabled: (i) => _monthAllowed(i + 1),
            onChanged: (i) => _set(month: i + 1),
          ),
        ),
        Expanded(
          flex: 3,
          child: _Wheel(
            key: const ValueKey('date-sheet-year'),
            controller: _yearWheel,
            label: l.coreKitYear,
            itemExtent: row,
            count: _last.year - _first.year + 1,
            selected: _date.year - _first.year,
            text: (i) => '${_first.year + i}',
            onChanged: (i) => _set(year: _first.year + i),
          ),
        ),
      ],
    );
  }
}

/// G'ildirak foydalanuvchi surmayotgan bo'lsa — kerakli qatorga o'tkaziladi.
void _follow(FixedExtentScrollController c, int item) {
  if (!c.hasClients || c.selectedItem == item) return;
  if (c.position.isScrollingNotifier.value) return;
  c.jumpToItem(item);
}

/// G'ildirakli oyna qobig'i: sarlavha, tanlangan qiymat (katta, ko'k, ekran
/// o'quvchiga o'zgarganda o'qiladi), g'ildiraklar va tugmalar.
class _WheelSheet extends StatelessWidget {
  const _WheelSheet({
    required this.title,
    required this.shown,
    required this.confirmLabel,
    required this.onConfirm,
    required this.onScrollEnd,
    required this.wheels,
    this.maxWidth = double.infinity,
  });

  final String title;
  final String shown;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final VoidCallback onScrollEnd;
  final List<Widget> Function(double row) wheels;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return ActionSheet(
      title: title,
      confirmLabel: confirmLabel,
      onConfirm: onConfirm,
      cancelLabel: l.commonCancel,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        Semantics(
          liveRegion: true,
          child: FitText(
            shown,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall!.copyWith(
              color: dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35) : cs.primary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Katta matnda qatorlar ×1,6 gacha o'sadi (oyna ekranga sig'sin).
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: Builder(
            builder: (context) {
              final row = MediaQuery.textScalerOf(context).scale(_rowHeight);
              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: SizedBox(
                    height: row * _visibleRows,
                    child: Stack(
                      children: [
                        // Tanlangan qator tasmasi (hamma g'ildirak bo'ylab).
                        Center(
                          child: Container(
                            height: row,
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: dark ? 0.18 : 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        NotificationListener<ScrollEndNotification>(
                          onNotification: (_) {
                            WidgetsBinding.instance.addPostFrameCallback((_) => onScrollEnd());
                            return false;
                          },
                          child: Row(children: wheels(row)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Soat va daqiqa orasidagi ":" (tasma bilan bir qatorda).
class _Colon extends StatelessWidget {
  const _Colon({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: 16,
        child: Center(
          child: Text(':', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// Bitta g'ildirak: tanlangan qator — to'q va qalin, qolganlari kulrang,
/// oraliqdan tashqarisi ([enabled] = false) — xira. Ekran o'quvchi uchun
/// sozlanadigan qiymat ("Soat: 09", oshirish/kamaytirish); g'ildirak
/// harakati yengil tebranish bilan.
class _Wheel extends StatelessWidget {
  const _Wheel({
    super.key,
    required this.controller,
    required this.label,
    required this.itemExtent,
    required this.count,
    required this.selected,
    required this.text,
    required this.onChanged,
    this.enabled,
  });

  final FixedExtentScrollController controller;
  final String label;
  final double itemExtent;
  final int count;
  final int selected;
  final String Function(int index) text;
  final ValueChanged<int> onChanged;
  final bool Function(int index)? enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final at = selected.clamp(0, count - 1);
    bool ok(int i) => enabled?.call(i) ?? true;
    int? step(int dir) {
      for (var i = at + dir; i >= 0 && i < count; i += dir) {
        if (ok(i)) return i;
      }
      return null;
    }

    final up = step(1);
    final down = step(-1);
    return Semantics(
      label: label,
      value: text(at),
      increasedValue: up == null ? null : text(up),
      decreasedValue: down == null ? null : text(down),
      onIncrease: up == null ? null : () => onChanged(up),
      onDecrease: down == null ? null : () => onChanged(down),
      child: ExcludeSemantics(
        child: ListWheelScrollView.useDelegate(
          controller: controller,
          itemExtent: itemExtent,
          diameterRatio: 1.7,
          perspective: 0.003,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: onChanged,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: count,
            builder: (context, i) {
              final on = i == at;
              final allowed = ok(i);
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  // Uzun oy nomi joyga sig'masa kichrayadi — kesilmaydi.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text(i),
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: on ? cs.onSurface : cs.onSurfaceVariant.withValues(alpha: allowed ? 1 : 0.38),
                        fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
