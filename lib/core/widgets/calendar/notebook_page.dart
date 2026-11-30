import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calendar/month_marks.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_palette.dart';

/// Daftar-kalendarning bitta varag'i — bir oy ([NotebookCalendar] uni
/// [PageFlip] bilan varaqlaydi): to'q varaq, tepasida brend ko'ki nuri; oy
/// nomi (varaqqa "bosilgan" — varaq bilan birga aylanadi), hafta kunlari va
/// doim 6 hafta (42 kun — varaqlar bir xil balandlikda, ostidagi mazmun
/// sakramaydi). ‹ › tugmalari varaqda emas — [NotebookCalendar] ularni
/// joyida turadigan qatlamda chizadi; sarlavha ular uchun chetdan joy
/// qoldiradi ([titleInset]).
///
/// Kun: bugun — ko'k doira va nur ([selected] yo'q bo'lsa yoki bugun
/// tanlangan bo'lsa), bugun tanlanmagan bo'lsa — ko'k halqa; tanlangan boshqa
/// kun — oq doira; voqeali kun — raqam ostida 1–3 nuqta (bitta rang). Boshqa
/// oyning kunlari xira. Tanlash almashishi silliq (180 ms; "Harakatni
/// kamaytirish"da darhol); tinch turganda kadr yo'q.
class NotebookPage extends StatelessWidget {
  const NotebookPage({
    super.key,
    required this.month,
    required this.title,
    required this.weekdays,
    required this.today,
    required this.dayLabel,
    this.selected,
    this.marks = const {},
    this.holidays = const {},
    this.onSelect,
    this.dayKeyPrefix = defaultKeyPrefix,
    this.weekStart = DateTime.monday,
    this.weekNumbers = false,
    this.weekOf,
  });

  /// Faqat shu kun turgan hafta (ixcham ko'rinish — bosh sahifa, 2026-11-27);
  /// null — oyning 6 haftasi.
  final DateTime? weekOf;

  /// Oyning 1-kuni.
  final DateTime month;
  final String title;

  /// Hafta kunlari (dushanbadan, 7 ta).
  final List<String> weekdays;
  final DateTime today;

  /// null — tanlov yo'q (bosh sahifa: bugun doim ko'k doira).
  final DateTime? selected;

  /// Kun (soatsiz, mahalliy) → voqealar soni.
  final Map<DateTime, int> marks;

  /// Bayram (dam olish) kunlari — raqam och ko'k.
  final Set<DateTime> holidays;
  final ValueChanged<DateTime>? onSelect;

  /// Ekran o'quvchi uchun katak nomi (sana va voqealar soni).
  final String Function(DateTime day, int count) dayLabel;

  /// Katak kaliti: `ValueKey('<prefix>-YYYY-MM-DD')` (testlar).
  final String dayKeyPrefix;

  /// Hafta boshi: `DateTime.monday` yoki `DateTime.sunday`.
  final int weekStart;

  /// Chapda ISO hafta raqamlari.
  final bool weekNumbers;

  /// Hafta raqami ustuni eni.
  static const weekColumn = 22.0;

  static const defaultKeyPrefix = 'notebook-day';
  static const radius = 28.0;

  /// Varaq tepasidan sarlavhagacha (halqa teshiklari shu joyda).
  static const padTop = 30.0;
  static const padSide = 14.0;
  static const padBottom = 14.0;
  static const headerHeight = 48.0;

  /// Sarlavha varaq ichki chetidan ([padSide]) shuncha ichkarida: ‹ ›
  /// tugmasi (48) va 8 pt oraliq.
  static const titleInset = headerHeight + 8;

  /// `YYYY-MM-DD`.
  static String keyOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Hafta kunlari nomlari [weekStart] tartibida ([names] — dushanbadan).
  static List<String> orderedWeekdays(List<String> names, int weekStart) {
    final base = names.length == 7 ? names : const ['1', '2', '3', '4', '5', '6', '7'];
    final shift = (weekStart - DateTime.monday) % 7;
    return [...base.sublist(shift), ...base.sublist(0, shift)];
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final shape = BorderRadius.circular(radius);
    final names = orderedWeekdays(weekdays, weekStart);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: NotebookPalette.page,
        borderRadius: shape,
        border: dark ? Border.all(color: Colors.white.withValues(alpha: 0.08)) : null,
      ),
      child: DecoratedBox(
        // Tepada brend ko'ki nuri.
        decoration: BoxDecoration(
          borderRadius: shape,
          gradient: RadialGradient(
            center: const Alignment(0, -1.15),
            radius: 0.95,
            colors: [NotebookPalette.glow.withValues(alpha: 0.42), NotebookPalette.glow.withValues(alpha: 0)],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(padSide, padTop, padSide, padBottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: headerHeight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: titleInset),
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            title,
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: AppText.display,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ExcludeSemantics(
                  child: Row(
                    children: [
                      if (weekNumbers) const SizedBox(width: weekColumn),
                      for (final n in names)
                        Expanded(
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                n,
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppText.display,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.42),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                _Grid(page: this),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 6 hafta × 7 kun.
class _Grid extends StatelessWidget {
  const _Grid({required this.page});

  final NotebookPage page;

  @override
  Widget build(BuildContext context) {
    final p = page;
    final days = calendarGridOf(p.month, weekStart: p.weekStart);
    final selected = p.selected;
    final select = p.onSelect;
    return LayoutBuilder(
      builder: (context, c) {
        final cell = (c.maxWidth - (p.weekNumbers ? NotebookPage.weekColumn : 0)) / 7;
        // Raqam katta tizim matnida ham doiradan chiqmaydi (1,35× gacha).
        final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.35);
        final font = scaler.scale(16);
        // Qo'shni doiralar orasida kamida 6 pt (320 pt da ham tegmaydi).
        final circle = math.max(24.0, math.min(cell - 6, math.max(40.0, font + 18)));
        final height = math.max(48.0, circle + 8);
        // Ixcham ko'rinish: faqat [NotebookPage.weekOf] haftasi (oyda bo'lmasa — 1-hafta).
        final focus = p.weekOf;
        final at = focus == null ? -1 : days.indexWhere((d) => d == DateTime(focus.year, focus.month, focus.day));
        final first = focus == null ? 0 : (at < 0 ? 0 : at ~/ 7);
        final last = focus == null ? 6 : first + 1;
        return Column(
          children: [
            for (var w = first; w < last; w++)
              Row(
                children: [
                  if (p.weekNumbers)
                    SizedBox(
                      width: NotebookPage.weekColumn,
                      child: ExcludeSemantics(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              // Qatordagi dushanba (yakshanbali haftada — ikkinchi kun).
                              '${isoWeekOf(days[w * 7 + (p.weekStart == DateTime.sunday ? 1 : 0)])}',
                              maxLines: 1,
                              textScaler: scaler,
                              style: TextStyle(
                                fontFamily: AppText.display,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.34),
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  for (final d in days.sublist(w * 7, w * 7 + 7))
                    Expanded(
                      key: ValueKey('${p.dayKeyPrefix}-${NotebookPage.keyOf(d)}'),
                      child: _Day(
                        day: d,
                        inMonth: d.month == p.month.month,
                        isToday: d == p.today,
                        isSelected: selected != null && d == selected,
                        noSelection: selected == null,
                        holiday: p.holidays.contains(d),
                        count: p.marks[d] ?? 0,
                        circle: circle,
                        height: height,
                        scaler: scaler,
                        label: p.dayLabel(d, p.marks[d] ?? 0),
                        onTap: select == null ? null : () => select(d),
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.noSelection,
    required this.holiday,
    required this.count,
    required this.circle,
    required this.height,
    required this.scaler,
    required this.label,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool noSelection;
  final bool holiday;
  final int count;
  final double circle;
  final double height;
  final TextScaler scaler;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final glow = isToday && (noSelection || isSelected);
    final ring = isToday && !glow;
    final picked = isSelected && !isToday;
    final faint = Colors.white.withValues(alpha: 0.24);
    final fg = glow
        ? Colors.white
        : picked
        ? NotebookPalette.page
        : !inMonth
        ? faint
        : holiday
        ? NotebookPalette.holiday
        : Colors.white.withValues(alpha: 0.94);
    final dot = glow
        ? Colors.white
        : picked
        ? NotebookPalette.glow
        : inMonth
        ? NotebookPalette.dot
        : faint;
    final dots = math.min(count, 3);
    final decoration = BoxDecoration(
      shape: BoxShape.circle,
      color: picked ? Colors.white : null,
      gradient: glow
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [NotebookPalette.todayTop, NotebookPalette.glow],
            )
          : null,
      border: ring ? Border.all(color: NotebookPalette.dot, width: 1.6) : null,
      boxShadow: glow
          ? [BoxShadow(color: NotebookPalette.glow.withValues(alpha: 0.55), blurRadius: 16, offset: const Offset(0, 6))]
          : null,
    );
    final number = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${day.day}',
          maxLines: 1,
          textScaler: scaler,
          style: TextStyle(
            fontFamily: AppText.display,
            fontSize: 16,
            height: 1.1,
            fontWeight: glow || picked || ring ? FontWeight.w700 : FontWeight.w600,
            color: fg,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 5,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < dots; i++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
                ),
            ],
          ),
        ),
      ],
    );
    final tap = onTap;
    return Semantics(
      button: tap != null,
      selected: isSelected || (noSelection && isToday),
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: tap,
        radius: circle / 2 + 4,
        // To'lqin katak ichidagi doirada qoladi (to'rtburchak bo'lib chiqmasin).
        containedInkWell: true,
        customBorder: const CircleBorder(),
        highlightShape: BoxShape.circle,
        highlightColor: Colors.transparent,
        splashColor: NotebookPalette.glow.withValues(alpha: 0.25),
        child: SizedBox(
          height: height,
          child: Center(
            child: AnimatedContainer(
              duration: motionDurationOf(context, const Duration(milliseconds: 180)),
              curve: Curves.easeOutCubic,
              width: circle,
              height: circle,
              alignment: Alignment.center,
              decoration: decoration,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: FittedBox(fit: BoxFit.scaleDown, child: number),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
