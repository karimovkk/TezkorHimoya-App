import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'call_session.dart';

/// Davom etayotgan qo'ng'iroq — ilovada bir vaqtda BITTA.
///
/// Qo'ng'iroq hayoti router va sahifalardan alohida (2026-11-21): avval
/// [CallSession] go_router `extra` sida edi — router yangilanganda (ilova
/// 30 s+ fondan qaytishi, istalgan 403, advokatga yangi buyurtma) `extra`
/// yo'qolib, qo'ng'iroq ekrani kulrang xatoga aylanar, LiveKit jimgina uzilar
/// va backendga "chiqdim/tugatdim" ketmas edi.
///
/// Endi: [openCall] qo'ng'iroqni shu yerga yozadi; qo'ng'iroq bo'limi
/// (`features/calls`) uni ilova bo'yi tirik ushlaydi (LiveKit boshqaruvchisi,
/// Live Activity), ekranni ildiz navigatorida oddiy sahifa qilib ochadi va
/// ekran yo'q paytda (stek almashdi) sahifalar ustida «Qo'ng'iroqqa qaytish»
/// kapsulasini ko'rsatadi.
@immutable
class ActiveCall {
  const ActiveCall({
    required this.id,
    required this.session,
    this.screen = true,
    this.showSeq = 0,
    this.instant = false,
  });

  /// Ilova ishga tushganidan beri qo'ng'iroq tartib raqami (har yangi
  /// qo'ng'iroqqa yangisi; o'sha qo'ng'iroq qayta ochilsa — o'zgarmaydi).
  final int id;

  /// Ulanish ma'lumoti. LiveKit tokeni faqat xotirada — logga, Prefs'ga va
  /// router holatiga yozilmaydi.
  final CallSession session;

  /// Qo'ng'iroq ekrani ko'rinib turibdi (yoki ochilmoqda). false — ekran
  /// yo'q yoki ustida boshqa sahifa: qo'ng'iroq davom etadi, tepada kapsula.
  final bool screen;

  /// Ekranni ochish so'rovlari hisoblagichi (kapsula bosildi yoki o'sha
  /// qo'ng'iroq yana ochildi) — har so'rovda o'sadi.
  final int showSeq;

  /// Birinchi ochilish animatsiyasiz: kiruvchi qo'ng'iroq ekrani o'rnida
  /// (bir xil qorong'i fon — almashish ko'rinmaydi).
  final bool instant;

  ActiveCall copyWith({bool? screen, int? showSeq}) => ActiveCall(
    id: id,
    session: session,
    screen: screen ?? this.screen,
    showSeq: showSeq ?? this.showSeq,
    instant: instant,
  );
}

/// Faol qo'ng'iroq (null — yo'q). Ilova bo'yi yashaydi (autoDispose emas).
final activeCallProvider = NotifierProvider<ActiveCallController, ActiveCall?>(ActiveCallController.new);

/// Qo'ng'iroq ekranini ochadi va qo'ng'iroqni ilova bo'yi tirik ushlaydi.
/// Future — qo'ng'iroq tugaganda (ekran yopilganda yoki ekransiz tugaganda)
/// yakunlanadi: chaqiruvchi shundan keyin o'z sahifasini yangilaydi
/// (masalan, Tezkor forma so'rov sahifasiga o'tadi).
///
/// Bir vaqtda bitta qo'ng'iroq: o'sha qo'ng'iroq (bir xil `call_id`) qayta
/// ochilsa — ekrani ko'rsatiladi; boshqasi ochilsa — avvalgisi tugatiladi.
/// [instant] — ekran animatsiyasiz (kiruvchi qo'ng'iroq ekrani o'rnida).
Future<void> openCall(WidgetRef ref, CallSession session, {bool instant = false}) =>
    ref.read(activeCallProvider.notifier).open(session, instant: instant);

/// Faol qo'ng'iroqni tugatadi: signal va `leave`/`end` token bilan ketguncha
/// kutadi (ko'pi bilan [ActiveCallController.hangUpLimit]). Hisobdan chiqishda
/// tokenlar shundan KEYIN o'chiriladi.
Future<void> hangUpActive(Ref ref) => ref.read(activeCallProvider.notifier).hangUp();

/// Faol qo'ng'iroq holati. Ekran va boshqaruvchi (LiveKit) — `features/calls`
/// da: ular shu holatni kuzatadi va [bind], [screenShown], [finish] bilan
/// xabar beradi.
class ActiveCallController extends Notifier<ActiveCall?> {
  /// Hisobdan chiqishda qo'ng'iroqni tugatish shuncha kutiladi — keyin
  /// tokenlar baribir o'chiriladi (so'rov allaqachon token bilan yuborilgan).
  static const hangUpLimit = Duration(seconds: 2);

  int _seq = 0;

  /// Joriy qo'ng'iroq tugaganda yakunlanadi ([open] qaytargani).
  Completer<void>? _done;

  /// Joriy qo'ng'iroqni tugatish usuli (`features/calls` beradi: signal va
  /// `leave`/`end`, LiveKit'dan chiqish).
  ({int id, Future<void> Function() hangUp})? _handle;

  @override
  ActiveCall? build() {
    ref.onDispose(() {
      _handle = null;
      final done = _done;
      _done = null;
      if (done != null && !done.isCompleted) done.complete();
    });
    return null;
  }

  /// Bir qo'ng'iroqmi: o'sha obyekt, bir xil `call_id`, u bo'lmasa — bir xil
  /// LiveKit xonasi.
  static bool sameCall(CallSession a, CallSession b) {
    if (identical(a, b)) return true;
    if (a.sessionId.isNotEmpty || b.sessionId.isNotEmpty) return a.sessionId == b.sessionId;
    return a.room.isNotEmpty && a.room == b.room;
  }

  /// [openCall] ning o'zi. Boshqa qo'ng'iroq bo'lmasa holat DARHOL (shu
  /// chaqiruvda) yoziladi.
  Future<void> open(CallSession session, {bool instant = false}) async {
    var current = state;
    while (current != null && !sameCall(current.session, session)) {
      // Bir vaqtda bitta: avvalgisi tugatiladi (signal va leave/end bilan).
      await hangUp();
      current = state;
    }
    if (current != null) {
      showScreen();
      return _done!.future;
    }
    final done = Completer<void>();
    _done = done;
    _handle = null;
    state = ActiveCall(id: ++_seq, session: session, instant: instant);
    return done.future;
  }

  /// Ekranni (qayta) ochish so'rovi — masalan, «Qo'ng'iroqqa qaytish» bosildi.
  void showScreen() {
    final c = state;
    if (c != null) state = c.copyWith(showSeq: c.showSeq + 1);
  }

  /// Ekran ko'rinishi o'zgardi (sahifa yopildi, ustiga boshqa sahifa chiqdi
  /// yoki yana ko'rindi).
  void screenShown(int id, bool shown) {
    final c = state;
    if (c == null || c.id != id || c.screen == shown) return;
    state = c.copyWith(screen: shown);
  }

  /// [id] qo'ng'iroqni tugatish usuli (boshqaruvchi tayyor bo'lganda).
  void bind(int id, Future<void> Function() hangUp) {
    if (state?.id == id) _handle = (id: id, hangUp: hangUp);
  }

  /// Qo'ng'iroq tugadi: ekran yopildi yoki ekransiz tugadi. Faqat shu
  /// qo'ng'iroqqa tegishli (keyingisini tasodifan yopmaydi).
  void finish(CallSession session) {
    final c = state;
    if (c != null && identical(c.session, session)) _finish(c.id);
  }

  /// Faol qo'ng'iroqni tugatadi ([hangUpActive]). Tugatish usuli bo'lmasa
  /// (boshqaruvchi hali qurilmagan) — faqat yozuv yopiladi: boshqaruvchi
  /// yopilganda signal va leave/end o'zi ketadi.
  Future<void> hangUp({Duration limit = hangUpLimit}) async {
    final c = state;
    if (c == null) return;
    final handle = _handle;
    if (handle != null && handle.id == c.id) {
      try {
        await handle.hangUp().timeout(limit);
      } catch (_) {
        // Vaqt tugadi yoki tarmoq xatosi — qo'ng'iroq baribir yopiladi.
      }
    }
    _finish(c.id);
  }

  void _finish(int id) {
    if (state?.id != id) return;
    _handle = null;
    final done = _done;
    _done = null;
    state = null;
    if (done != null && !done.isCompleted) done.complete();
  }
}
