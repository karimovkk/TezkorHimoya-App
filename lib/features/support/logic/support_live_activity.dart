import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/models/support_ticket.dart';
import '../data/support_repository.dart';
import 'support_events.dart';
import 'support_live_content.dart';

/// Yordam murojaatlarining Live Activity'si (iOS: Dynamic Island va ekran
/// qulfi). Ilova bo'yi tirik (`keepAlive`), holati yo'q — xizmat.
///
/// - [track] — foydalanuvchi murojaat yaratdi, qayta ochdi yoki yozdi (javob
///   kutmoqda): Live Activity ochiladi yoki yangilanadi va kuzatiladi.
///   Yakunlangan murojaat — yopiladi.
/// - `/ws/users/me` dagi kuzatilayotgan murojaatga oid `support.*` hodisasi
///   va qayta ulanishda murojaat qayta o'qiladi ([debounce]) va Live Activity
///   yangilanadi. Yakunlansa — yakuniy holat ekran qulfida [closedLinger] turadi.
/// - [sync] — yozishma yoki ro'yxat yangi ma'lumot oldi: faqat kuzatilayotgan
///   va ochiq Live Activity yangilanadi (yangisi ochilmaydi).
/// - [setViewing] — suhbat ekranda ochiq: u o'qilgan (o'qilmaganlar 0) va
///   e'tibor tortilmaydi. Ko'rilganidan beri yangi faollik bo'lmasa, serverdagi
///   eski "o'qilmagan" soni ham ko'rsatilmaydi (ro'yxatdagi kabi).
/// - E'tibor tortish (alert) faqat operator ulanganda, yangi javob kelganda
///   (o'qilmaganlar ko'paydi) va yakunlanganda. Birinchi ochilishda, [track]
///   da va [resume] da — yo'q (foydalanuvchi ilovada).
/// - [resume] — ilova ochilganda: ochiq Live Activity'lar serverdagi holat
///   bilan yangilanadi va yana kuzatiladi (faqat kirgan foydalanuvchi uchun).
/// - Til almashsa ochiq orollar yangi tilda qayta yaratiladi (sarlavha qismi
///   — nom va qadamlar — yangilanmaydi).
/// - Boshqa foydalanuvchi kirsa yoki chiqilsa — kuzatuv tozalanadi.
final supportLiveActivityProvider = NotifierProvider<SupportLiveActivity, void>(SupportLiveActivity.new);

class SupportLiveActivity extends Notifier<void> {
  /// Socket hodisalari shuncha jim turgandan keyin murojaat qayta o'qiladi.
  static const debounce = Duration(milliseconds: 300);

  /// Yakunlangan murojaat ekran qulfida qancha turadi.
  static const closedLinger = Duration(minutes: 10);

  /// Kuzatilayotgan murojaatlar: id → oxirgi ko'rsatilgan holat.
  final _shown = <String, _Shown>{};

  /// Ekranda ochiq suhbatlar.
  final _viewing = <String>{};

  /// Ochiq suhbatda ko'rilgan eng so'nggi faollik (server vaqti).
  final _seenUpTo = <String, DateTime>{};

  /// Qayta o'qilishi kutilayotgan murojaatlar.
  final _pending = <String>{};

  /// Har murojaatga oxirgi yozish raqami: undan oldin boshlangan so'rov
  /// javobi eski — tashlanadi.
  final _writes = <String, int>{};

  /// Foydalanuvchi almashganda oshadi: eski so'rovlar javobi tashlanadi.
  int _epoch = 0;
  Timer? _debounce;
  Future<void>? _resuming;

  LiveActivityService get _service => ref.read(liveActivityProvider);
  SupportRepository get _repo => ref.read(supportRepositoryProvider);
  AppLocalizations get _l => lookupAppLocalizations(ref.read(localeProvider));
  bool get _signedIn => ref.read(sessionProvider).isSignedIn;

  @override
  void build() {
    final socket = ref.read(userSocketProvider);
    final events = socket.events.listen((e) {
      final id = supportEventTicketId(e);
      if (id != null && _shown.containsKey(id)) _queue([id]);
    });
    final reconnects = socket.reconnected.listen((_) => _queue(_shown.keys));
    ref.listen<String>(sessionProvider.select(_userOf), (prev, next) {
      if (prev != next) _reset();
    });
    // Til almashdi: orollar yangi tilda qayta yaratiladi (`weak` — tilni o'zi
    // yuklamaydi: kuzatuv bo'lmasa unga tegmaydi).
    ref.listen(localeProvider, (prev, next) {
      // Birinchi qiymat (til endi yuklandi) — almashish emas.
      if (prev != null && prev != next) unawaited(_relocalize());
    }, weak: true);
    ref.onDispose(() {
      events.cancel();
      reconnects.cancel();
      _debounce?.cancel();
    });
  }

  static String _userOf(SessionState s) => s.isSignedIn ? (s.user?.id ?? '') : '';

  /// Murojaatning Live Activity'si kuzatilmoqda.
  bool isTracking(String ticketId) => _shown.containsKey(ticketId);

  /// Foydalanuvchi murojaat yaratdi, qayta ochdi yoki yozdi: Live Activity
  /// ochiladi (bor bo'lsa yangilanadi) va kuzatiladi. Yakunlangan — yopiladi.
  /// [seenUpTo] — suhbat ochiq bo'lsa, ko'rilgan eng so'nggi faollik.
  Future<void> track(SupportTicket t, {DateTime? seenUpTo}) async {
    if (!ref.mounted || t.id.isEmpty || t.status.isEmpty || !_signedIn) return;
    _markSeen(t.id, seenUpTo);
    final service = _service;
    final epoch = _epoch;
    final write = _bump(t.id);
    // Live Activity yo'q (Android, eski iOS, sozlamalarda o'chirilgan).
    if (!await service.supported() || !_fresh(epoch, t.id, write)) return;
    final l = _l;
    final content = supportLiveContent(l, t, unread: _unread(t));
    if (t.isClosed) {
      await _finish(service, t.id, content);
      return;
    }
    _shown[t.id] = _Shown(t.status, content.count, t);
    final ok = await service.show(supportLiveHeader(l, t.id), content);
    if (!ok && _fresh(epoch, t.id, write)) _forget(t.id);
  }

  /// Yozishma yoki ro'yxat murojaatning yangi holatini oldi: kuzatilayotgan
  /// bo'lsa Live Activity yangilanadi (yangisi ochilmaydi).
  Future<void> sync(SupportTicket t, {DateTime? seenUpTo}) async {
    if (!ref.mounted || t.status.isEmpty || !_shown.containsKey(t.id)) return;
    _markSeen(t.id, seenUpTo);
    await _apply(t, write: _bump(t.id), alert: true);
  }

  /// Ro'yxatning yangi qatorlari: faqat kuzatilayotganlari yangilanadi.
  void syncAll(Iterable<SupportTicket> tickets) {
    for (final t in tickets) {
      if (_shown.containsKey(t.id)) unawaited(sync(t));
    }
  }

  /// Suhbat ekrani ochildi ([open] true) yoki yopildi.
  void setViewing(String ticketId, bool open) {
    if (open) {
      _viewing.add(ticketId);
    } else {
      _viewing.remove(ticketId);
    }
  }

  /// Ilova ochilganda: ochiq Live Activity'lar serverdagi holat bilan
  /// yangilanadi (yakunlangani yopiladi) va yana kuzatiladi. Bir vaqtda bitta.
  Future<void> resume() => _resuming ??= _resume().whenComplete(() => _resuming = null);

  Future<void> _resume() async {
    if (!ref.mounted || !_signedIn) return;
    final service = _service;
    final epoch = _epoch;
    final open = {
      for (final a in await service.active())
        if (a.kind == LiveKind.support) a.refId,
    };
    if (!ref.mounted || epoch != _epoch) return;
    // Ekran qulfidan surib yopilganlari endi kuzatilmaydi; xizmat ham ularni
    // unutadi — keyingi [track] yangisini ochadi.
    for (final id in [..._shown.keys]) {
      if (open.contains(id)) continue;
      _forget(id);
      unawaited(service.end(LiveKind.support, id));
    }
    await Future.wait([for (final id in open) _refetch(id, alert: false, adopt: true)]);
  }

  /// Til almashdi: kuzatilayotgan orollar yopilib, yangi tilda darhol qayta
  /// ochiladi (til faqat ilova ekranda almashadi — iOS ochishga ruxsat beradi).
  Future<void> _relocalize() async {
    if (!ref.mounted || _shown.isEmpty) return;
    final service = _service;
    final epoch = _epoch;
    final l = _l;
    final open = {
      for (final a in await service.active())
        if (a.kind == LiveKind.support) a.refId,
    };
    if (!ref.mounted || epoch != _epoch) return;
    for (final shown in [..._shown.values]) {
      final t = shown.ticket;
      // Surib yopilgani qayta tiklanmaydi — endi kuzatilmaydi.
      if (!open.contains(t.id)) {
        _forget(t.id);
        continue;
      }
      final write = _bump(t.id);
      await service.end(LiveKind.support, t.id);
      if (!_fresh(epoch, t.id, write)) continue;
      final ok = await service.show(supportLiveHeader(l, t.id), supportLiveContent(l, t, unread: _unread(t)));
      if (!ok && _fresh(epoch, t.id, write)) _forget(t.id);
    }
  }

  void _queue(Iterable<String> ids) {
    _pending.addAll(ids);
    if (_pending.isEmpty) return;
    _debounce?.cancel();
    _debounce = Timer(debounce, () {
      final due = [..._pending];
      _pending.clear();
      for (final id in due) {
        if (_shown.containsKey(id)) unawaited(_refetch(id));
      }
    });
  }

  /// `GET /support/tickets/{id}` → Live Activity. [adopt] — kuzatilmayotgan
  /// (ilova qayta ishga tushgan) Live Activity ham olinadi.
  Future<void> _refetch(String id, {bool alert = true, bool adopt = false}) async {
    if (!ref.mounted) return;
    final epoch = _epoch;
    final write = _bump(id);
    final SupportTicket t;
    try {
      t = await _repo.ticket(id);
    } on ApiError catch (e) {
      // Murojaat yo'q yoki endi meniki emas — Live Activity yopiladi.
      if ((e.isNotFound || e.isForbidden) && _fresh(epoch, id, write)) {
        final service = _service;
        _forget(id);
        await service.end(LiveKind.support, id);
      }
      return;
    } catch (_) {
      return;
    }
    if (t.id != id || !_fresh(epoch, id, write)) return;
    if (!adopt && !_shown.containsKey(id)) return;
    await _apply(t, write: write, alert: alert);
  }

  /// Yangi holat: Live Activity yangilanadi (faqat ochig'i), yakunlangan —
  /// yopiladi. E'tibor faqat [alert] va holat muhim o'zgargan bo'lsa.
  Future<void> _apply(SupportTicket t, {required int write, required bool alert}) async {
    final service = _service;
    final epoch = _epoch;
    final l = _l;
    final prev = _shown[t.id];
    final content = supportLiveContent(l, t, unread: _unread(t));
    final notice = alert && prev != null && !_viewing.contains(t.id) && _noteworthy(prev, t, content)
        ? supportLiveAlert(l, content)
        : null;
    if (t.isClosed) {
      await _finish(service, t.id, content, alert: notice);
      return;
    }
    _shown[t.id] = _Shown(t.status, content.count, t);
    final ok = await service.update(LiveKind.support, t.id, content, alert: notice);
    // Foydalanuvchi uni ekran qulfidan surib yopgan — endi kuzatilmaydi.
    if (!ok && _fresh(epoch, t.id, write)) _forget(t.id);
  }

  /// Yakunlandi: yakuniy holat ekran qulfida [closedLinger] turadi.
  Future<void> _finish(LiveActivityService service, String id, LiveContent last, {LiveAlert? alert}) async {
    _forget(id);
    if (alert != null) await service.update(LiveKind.support, id, last, alert: alert);
    await service.end(LiveKind.support, id, last: last, dismissAfter: closedLinger);
  }

  /// Operator ulandi, yangi javob keldi (o'qilmaganlar ko'paydi) yoki
  /// murojaat yakunlandi.
  static bool _noteworthy(_Shown prev, SupportTicket t, LiveContent next) {
    if (t.isClosed) return true;
    if (!supportLiveHasOperator(prev.status) && supportLiveHasOperator(t.status)) return true;
    return next.count > prev.count;
  }

  /// Ko'rsatiladigan o'qilmaganlar: ochiq suhbatda 0; ko'rilganidan beri
  /// yangi faollik bo'lmasa ham 0 (server soni eskirgan bo'lishi mumkin).
  int _unread(SupportTicket t) {
    if (_viewing.contains(t.id)) return 0;
    final seen = _seenUpTo[t.id];
    final at = t.activityAt;
    if (seen != null && at != null && !at.isAfter(seen)) return 0;
    return t.unreadCount;
  }

  void _markSeen(String id, DateTime? upTo) {
    if (upTo == null) return;
    final prev = _seenUpTo[id];
    if (prev == null || upTo.isAfter(prev)) _seenUpTo[id] = upTo;
  }

  int _bump(String id) => _writes[id] = (_writes[id] ?? 0) + 1;

  bool _fresh(int epoch, String id, int write) => ref.mounted && epoch == _epoch && _writes[id] == write;

  void _forget(String id) {
    _shown.remove(id);
    _seenUpTo.remove(id);
    _pending.remove(id);
    _bump(id);
  }

  void _reset() {
    _epoch++;
    _shown.clear();
    _seenUpTo.clear();
    _pending.clear();
    _writes.clear();
    _debounce?.cancel();
  }
}

/// Kuzatilayotgan murojaatning oxirgi ko'rsatilgan holati: e'tibor tortish
/// qarori shu bilan solishtiriladi.
class _Shown {
  const _Shown(this.status, this.count, this.ticket);

  final String status;
  final int count;

  /// Oxirgi ko'rsatilgan murojaat (til almashganda qayta yaratish uchun).
  final SupportTicket ticket;
}
