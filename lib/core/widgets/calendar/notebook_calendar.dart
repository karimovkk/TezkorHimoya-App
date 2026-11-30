import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_page.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_palette.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/spiral_rings.dart';
import 'package:tezkor_himoya_app/core/widgets/page_flip.dart';

/// Spiral halqali daftar-kalendar (advokat bosh sahifasi va "Kalendar"
/// sahifasi — bitta vidjet; 2026-11-23/24, egasi namunalari `design/references/
/// image copy 52, 53, 57.png`): to'q oy varag'i ([NotebookPage]), tepasida
/// metall halqalar ([SpiralRingsPainter]), ostida yana ikki varaqning cheti
/// (stopka), oy nomi yonida ‹ › tugmalari.
///
/// Oy almashganda ‹ ›, chapga yoki o'ngga surish — varaq daftardek
/// varaqlanadi ([PageFlip]: oldinga — joriy varaq tepaga ko'tarilib ketadi,
/// orqaga — oldingi varaq tepadan tushadi). Halqalar va tugmalar joyida
/// qoladi (ilmoq); tez-tez bosilsa ham varaqlar adashmaydi. "Harakatni
/// kamaytirish"da — tez so'nish. Tinch turganda kadr so'ralmaydi.
///
/// [selected] — tanlangan kun (null — tanlov yo'q: bugun doim ko'k doira);
/// [marks] — voqeali kunlar (kun → son), [onSelect] — kun bosildi, [onShift]
/// — −1 / +1 oy. Tizim matni katakda [maxTextScale] gacha o'sadi (7 ustun).
class NotebookCalendar extends StatefulWidget {
  const NotebookCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.onShift,
    this.selected,
    this.marks = const {},
    this.holidays = const {},
    this.onSelect,
    this.title,
    this.dayLabel,
    this.dayKeyPrefix = NotebookPage.defaultKeyPrefix,
    this.maxTextScale = 1.5,
    this.weekStart = DateTime.monday,
    this.weekNumbers = false,
    this.weekOf,
  });

  /// Ixcham ko'rinish: faqat shu kun turgan hafta ([NotebookPage.weekOf]); null — butun oy.
  final DateTime? weekOf;

  /// Ko'rinadigan oy (istalgan kuni; 1-kunga keltiriladi).
  final DateTime month;
  final DateTime today;
  final ValueChanged<int> onShift;
  final DateTime? selected;
  final Map<DateTime, int> marks;

  /// Bayram kunlari (raqam och ko'k).
  final Set<DateTime> holidays;
  final ValueChanged<DateTime>? onSelect;

  /// Oy nomi (null — "Noyabr 2026" ilova tilida va yozuvida).
  final String Function(DateTime month)? title;

  /// Ekran o'quvchi uchun katak nomi (null — "Seshanba, 24 noyabr, 2 ta voqea").
  final String Function(DateTime day, int count)? dayLabel;
  final String dayKeyPrefix;
  final double maxTextScale;

  /// Hafta boshi (`DateTime.monday` / `DateTime.sunday`) va hafta raqamlari — sozlamalardan.
  final int weekStart;
  final bool weekNumbers;

  /// Halqalar varaq ustidan qancha ko'tariladi.
  static const ringRise = 22.0;

  /// Varaq ostidagi stopka cheti.
  static const stackDepth = 6.0;

  /// Surish: shu tezlik (pt/s) yoki masofadan (pt) oshsa oy almashadi.
  static const swipeVelocity = 220.0;
  static const swipeDistance = 56.0;

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// "Noyabr 2026" / "Ноябрь 2026" / "November 2026".
  static String monthTitle(DateTime month, String lang) => _cap(formatDatePattern(month, 'LLLL y', lang));

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  State<NotebookCalendar> createState() => _NotebookCalendarState();
}

class _NotebookCalendarState extends State<NotebookCalendar> {
  var _drag = 0.0;

  void _end(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final dx = _drag;
    _drag = 0;
    if (v.abs() >= NotebookCalendar.swipeVelocity) {
      widget.onShift(v < 0 ? 1 : -1);
    } else if (dx.abs() >= NotebookCalendar.swipeDistance) {
      widget.onShift(dx < 0 ? 1 : -1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = l.localeName;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final month = DateTime(widget.month.year, widget.month.month);
    final selected = widget.selected;
    final names = l.calendarWeekdays.split(',').map((s) => s.trim()).toList();
    String label(DateTime d, int n) {
      final date = NotebookCalendar._cap(formatDatePattern(d, 'EEEE, d MMMM', lang));
      return n > 0 ? '$date, ${l.calendarCellEvents(n)}' : date;
    }

    final page = NotebookPage(
      month: month,
      title: widget.title?.call(month) ?? NotebookCalendar.monthTitle(month, lang),
      weekdays: names,
      today: NotebookCalendar._day(widget.today),
      selected: selected == null ? null : NotebookCalendar._day(selected),
      marks: widget.marks,
      holidays: widget.holidays,
      onSelect: widget.onSelect,
      dayLabel: widget.dayLabel ?? label,
      dayKeyPrefix: widget.dayKeyPrefix,
      weekStart: widget.weekStart,
      weekNumbers: widget.weekNumbers,
      weekOf: widget.weekOf,
    );
    final shape = BorderRadius.circular(NotebookPage.radius);
    final deck = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: NotebookPalette.page.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: GestureDetector(
        // Varaqlanayotganda ham (ostidagi varaq bosilmaydi) surish ishlaydi.
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _drag = 0,
        onHorizontalDragUpdate: (d) => _drag += d.primaryDelta ?? 0,
        onHorizontalDragEnd: _end,
        child: PageFlip<DateTime>(page: month, borderRadius: shape, child: page),
      ),
    );
    Widget edge(Color color) => DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: shape),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: widget.maxTextScale,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: NotebookCalendar.ringRise, bottom: NotebookCalendar.stackDepth),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Stopka: ostidagi varaqlarning cheti.
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: -NotebookCalendar.stackDepth,
                  height: 56,
                  child: edge(NotebookPalette.sheetEdgeFar),
                ),
                Positioned(
                  left: 7,
                  right: 7,
                  bottom: -NotebookCalendar.stackDepth / 2,
                  height: 56,
                  child: edge(NotebookPalette.sheetEdge),
                ),
                deck,
              ],
            ),
          ),
          // ‹ › — joyida (varaq bilan aylanmaydi).
          Positioned(
            top: NotebookCalendar.ringRise + NotebookPage.padTop,
            left: NotebookPage.padSide,
            right: NotebookPage.padSide,
            child: Row(
              children: [
                _RoundButton(
                  key: const ValueKey('notebook-prev'),
                  icon: AppIcons.chevronLeft,
                  label: l.calendarPrevMonth,
                  onTap: () => widget.onShift(-1),
                ),
                const Spacer(),
                _RoundButton(
                  key: const ValueKey('notebook-next'),
                  icon: AppIcons.chevronRight,
                  label: l.calendarNextMonth,
                  onTap: () => widget.onShift(1),
                ),
              ],
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: SpiralRingsPainter(top: NotebookCalendar.ringRise)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Varaq ustidagi dumaloq ‹ › tugmasi (48 pt, shaffof oq).
class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          // To'lqin doira ichida qoladi (Android'dagi "sparkle" to'rtburchak bo'lib chiqmasin).
          containedInkWell: true,
          highlightShape: BoxShape.circle,
          customBorder: const CircleBorder(),
          splashColor: Colors.white.withValues(alpha: 0.18),
          highlightColor: Colors.white.withValues(alpha: 0.06),
          child: Container(
            width: NotebookPage.headerHeight,
            height: NotebookPage.headerHeight,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.04),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
