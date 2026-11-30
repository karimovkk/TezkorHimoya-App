import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calendar/calendar_settings.dart';
import 'package:tezkor_himoya_app/core/calendar/month_marks.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_calendar.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_page.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';

/// Bosh sahifadagi kalendar ("Bo'limlar"dan keyin; 2026-11-23, egasi namunalari `design/references/image copy
/// 52.png` — to'q oy kartasi, `image copy 53.png` — tepasida spiral halqalar; "rangini mosla", "realroq"):
/// stol kalendaridek — to'q (logo qora-kulrangi) varaq, tepasida brend ko'ki nuri va metall spiral halqalar
/// ([NotebookCalendar] — "Kalendar" sahifasidagi bilan bitta vidjet); bugun — ko'k doira (nur bilan), voqeali kun
/// ostida nuqta (`GET /calendar-events`, [calendarMonthMarksProvider]). Kun bosilsa — kalendar sahifasi o'sha
/// kunda (`/s/calendar?day=`), "Barchasi" — kalendar.
///
/// Oy almashganda (‹ ›, chapga/o'ngga surish) varaq daftardek varaqlanadi (2026-11-24, egasi: "xuddi daftar
/// ochilgandek silliq animatsiya bo'lsin" — `image copy 57.png`); "Harakatni kamaytirish"da — tez so'nish.
/// Tinch turganda kadr so'ralmaydi.
class SellerHomeCalendar extends StatelessWidget {
  const SellerHomeCalendar({super.key, this.today});

  /// Bugungi kun (testlar uchun; null — hozir).
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SellerHomeHeader(title: l.calendarTitle, onAll: () => openRoute(context, Routes.sellerCalendar)),
        const SizedBox(height: 4),
        // Kalendar to'ri 7 ustunli: tizim matni juda katta bo'lsa ham raqamlar va kunlar katakka sig'sin (1,3×).
        MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: SellerCalendarCard(today: today)),
      ],
    );
  }
}

/// Spiral halqali oy kartasi (alohida — ko'rinish testlari uchun).
class SellerCalendarCard extends ConsumerStatefulWidget {
  const SellerCalendarCard({super.key, this.today});

  final DateTime? today;

  /// Halqalar karta ustidan qancha ko'tariladi.
  static const ringRise = NotebookCalendar.ringRise;

  @override
  ConsumerState<SellerCalendarCard> createState() => _SellerCalendarCardState();
}

class _SellerCalendarCardState extends ConsumerState<SellerCalendarCard> {
  late final DateTime _today = () {
    final t = widget.today ?? DateTime.now();
    return DateTime(t.year, t.month, t.day);
  }();
  late DateTime _month = DateTime(_today.year, _today.month);

  /// Butun oy ochiqmi (2026-11-27, B1: boshida — faqat joriy hafta; to'q oy kartasi sahifaning eng og'ir
  /// elementi edi, lekin bosadigan ish kam edi). Oy almashtirilsa — o'zi ochiladi.
  bool _open = false;

  void _shift(int by) => setState(() {
    _open = true;
    _month = DateTime(_month.year, _month.month + by);
  });

  void _toggle() => setState(() {
    _open = !_open;
    if (!_open) _month = DateTime(_today.year, _today.month);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final marks = ref.watch(calendarMonthMarksProvider(_month)).value ?? const <DateTime, int>{};
    // Hafta boshi va hafta raqamlari — "Kalendar" sozlamalaridan (sahifadagi daftar bilan bir xil).
    final settings = ref.watch(calendarSettingsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MotionSize(
          child: NotebookCalendar(
            month: _month,
            today: _today,
            marks: marks,
            maxTextScale: 1.3,
            weekStart: settings.weekStart,
            weekNumbers: settings.weekNumbers,
            weekOf: _open ? null : _today,
            onShift: _shift,
            onSelect: (d) => openRoute(context, Routes.sellerCalendarAt(day: NotebookPage.keyOf(d))),
          ),
        ),
        Center(
          child: TextButton.icon(
            key: const ValueKey('seller-calendar-toggle'),
            onPressed: _toggle,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: Icon(_open ? AppIcons.collapse : AppIcons.expand, size: 18),
            label: Text(_open ? l.sellerHomeCalendarWeek : l.sellerHomeCalendarMonth),
          ),
        ),
      ],
    );
  }
}
