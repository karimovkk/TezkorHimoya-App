import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';

import 'package:tezkor_himoya_app/features/calendar/data/calendar_repository.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_case.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';

/// Kalendar faqat tasdiqlangan advokat/yuristga (web `PENDING_ALLOWED` da yo'q).
bool calendarOpen(SessionState s) => s.isSeller && !s.sellerLimited;

/// Voqeani ishga bog'lash va "Ishni ochish" — "Mening ishlarim" ochiq bo'lsa
/// (rol siyosati `lawyer_works` ni yopmagan). Yopiq bo'lsa so'rov yuborilmaydi.
bool calendarCasesOpen(SessionState s) => calendarOpen(s) && !s.policy.hides(PageIds.lawyerWorks);

/// "Hozir" (testlarda almashtiriladi).
final calendarClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// `.ics` faylni telefon kalendariga uzatish: avval tizim ilovasida ochiladi
/// (iOS — ko'rish oynasi va "Kalendarga qo'shish", Android — kalendar
/// ilovasi), ochadigan ilova bo'lmasa — ulashish oynasi. Testlarda almashtiriladi.
final calendarExportProvider = Provider<Future<bool> Function(DownloadedFile file)>((ref) => _exportToPhone);

Future<bool> _exportToPhone(DownloadedFile file) async {
  if (await FileOpener.open(file, fallbackName: file.fileName)) return true;
  return FileOpener.share(file, fallbackName: file.fileName);
}

/// Bir oraliqdagi voqealar (oy to'ri yoki kun tartibi). Ro'yxatdagi
/// o'zgarishlar (o'chirish, qo'shish) darhol ko'rinadi.
abstract class CalendarEventsController extends AsyncNotifier<List<CalendarEvent>> {
  /// So'rov oralig'i (mahalliy vaqt).
  ({DateTime from, DateTime to}) get range;

  CalendarRepository get _repo => ref.read(calendarRepositoryProvider);

  @override
  Future<List<CalendarEvent>> build() => _load();

  Future<List<CalendarEvent>> _load() async {
    final r = range;
    final list = await _repo.list(from: r.from, to: r.to);
    // Backend oraliqni e'tiborsiz qoldirsa ham — faqat shu oraliq.
    return CalendarDays.sorted(list.where((e) => CalendarDays.inRange(e, r.from, r.to)));
  }

  /// Pastga tortib yangilash. Ro'yxat bor bo'lsa, xato tashlanadi (eski ro'yxat qoladi).
  Future<void> refresh() async {
    try {
      final next = await _load();
      if (ref.mounted) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  /// Ro'yxatdan darhol olib tashlaydi (o'chirish so'rovi ketguncha).
  void drop(String id) {
    if (!ref.mounted) return;
    final s = state.value;
    if (s == null) return;
    state = AsyncData([
      for (final e in s)
        if (e.id != id) e,
    ]);
  }

  /// Qo'shadi yoki qaytaradi (o'chirish xato bo'lsa) — shu oraliqqa tushsa.
  void put(CalendarEvent event) {
    if (!ref.mounted) return;
    final s = state.value;
    final r = range;
    if (s == null || !CalendarDays.inRange(event, r.from, r.to)) return;
    state = AsyncData(
      CalendarDays.sorted([
        for (final e in s)
          if (e.id != event.id) e,
        event,
      ]),
    );
  }
}

/// Oy varag'idagi voqealar (`GET /calendar-events?from&to` — 42 kunlik varaq
/// oralig'i): oy almashganda yangi oy o'qiladi.
final calendarMonthProvider = AsyncNotifierProvider.autoDispose
    .family<CalendarMonthController, List<CalendarEvent>, CalendarMonth>(CalendarMonthController.new);

class CalendarMonthController extends CalendarEventsController {
  CalendarMonthController(this.month);

  final CalendarMonth month;

  @override
  ({DateTime from, DateTime to}) get range => CalendarDays.pageRange(month);
}

/// Bugundan keyingi voqealar ("Yaqinlashayotgan").
final calendarAgendaProvider = AsyncNotifierProvider.autoDispose<CalendarAgendaController, List<CalendarEvent>>(
  CalendarAgendaController.new,
);

class CalendarAgendaController extends CalendarEventsController {
  @override
  ({DateTime from, DateTime to}) get range => CalendarDays.agendaRange(ref.read(calendarClockProvider)());
}

/// Advokatning ishlari — voqeani bog'lash va ish nomini ko'rsatish uchun.
/// "Mening ishlarim" yopiq bo'lsa — so'rovsiz bo'sh ro'yxat. Ochiq ishlar oldin.
final calendarCasesProvider = FutureProvider.autoDispose<List<CalendarCase>>((ref) async {
  if (!ref.watch(sessionProvider.select(calendarCasesOpen))) return const [];
  final list = await ref.read(calendarRepositoryProvider).cases();
  return [...list.where((c) => !c.closed), ...list.where((c) => c.closed)];
});
