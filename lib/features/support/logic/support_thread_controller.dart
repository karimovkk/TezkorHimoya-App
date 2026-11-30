import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/models/support_attachment.dart';
import '../data/models/support_message_chunk.dart';
import '../data/models/support_ticket.dart';
import '../data/support_repository.dart';
import 'support_events.dart';
import 'support_live_activity.dart';
import 'support_thread.dart';
import 'support_ticket_echo.dart';

/// Bitta murojaat: `GET /support/tickets/{id}` va oxirgi xabarlar
/// (`GET /support/tickets/{id}/messages`), yozish, qayta ochish.
///
/// - Murojaat tafsiloti olinmasa, xabarlar javobidagi `ticket` ishlatiladi
///   (web `getSupportTicket`). Xabarlar olinmasa — xato holati (403/404 —
///   "topilmadi").
/// - Shu murojaatga oid `support.*` hodisasi yoki qayta ulanishda yozishma
///   jimgina yangilanadi. Socket uzilgan va suhbat yakunlanmagan bo'lsa —
///   har [pollEvery] da (web `usePoll`).
/// - Yangilash javobi eng so'nggi holatga qo'shiladi: shu orada yuborilgan
///   yoki ochilgan eski xabarlar va o'qilgan oyna yo'qolmaydi. Undan keyin
///   boshlangan yangilash bo'lsa, javob eski — tashlanadi.
/// - Har o'qishda ro'yxat ([supportTicketEchoProvider]) darhol xabardor
///   qilinadi: suhbat ko'rildi (o'qilmaganlar 0), murojaat yangi holatda.
/// - Live Activity ([supportLiveActivityProvider]): suhbat ochiq — o'qilgan;
///   har o'qishda yangilanadi, yozilganda yoki qayta ochilganda ochiladi.
final supportThreadProvider =
    AsyncNotifierProvider.autoDispose.family<SupportThreadController, SupportThread, String>(
  SupportThreadController.new,
);

class SupportThreadController extends AsyncNotifier<SupportThread> {
  SupportThreadController(this.ticketId);

  final String ticketId;

  /// Socket uzilganda yozishmani so'rab turish oralig'i (web 12 s).
  static const pollEvery = Duration(seconds: 12);

  int _gen = 0;

  /// Oxirgi boshlangan yangilash raqami: undan oldingisining javobi eski.
  int _seq = 0;

  /// Tugamagan yangilashlar (sekin tarmoqda so'rab turish ularni kutadi).
  int _inFlight = 0;

  Timer? _later;
  Timer? _poll;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;
  StreamSubscription<WsStatus>? _status;
  late UserSocket _socket;
  late SupportLiveActivity _live;

  /// Foydalanuvchi eskiroq xabarlarni ochgan: yangilashda oyna saqlanadi.
  bool _olderLoaded = false;

  SupportRepository get _repo => ref.read(supportRepositoryProvider);

  bool _alive(int gen) => gen == _gen && ref.mounted;

  @override
  Future<SupportThread> build() async {
    final gen = ++_gen;
    _olderLoaded = false;
    final live = _live = ref.read(supportLiveActivityProvider.notifier);
    live.setViewing(ticketId, true);
    ref.onDispose(() {
      _later?.cancel();
      _poll?.cancel();
      _poll = null;
      _events?.cancel();
      _reconnects?.cancel();
      _status?.cancel();
      live.setViewing(ticketId, false);
    });
    _socket = ref.read(userSocketProvider);
    _events = _socket.events.listen((e) {
      if (supportEventTicketId(e) == ticketId) _refreshSoon(gen);
    });
    _reconnects = _socket.reconnected.listen((_) => _refreshSoon(gen));
    // Socket ulandi/uzildi yoki suhbat holati o'zgardi — so'rab turish qayta ko'riladi.
    _status = _socket.statusChanges.listen((_) => _syncPoll(gen));
    listenSelf((_, _) => _syncPoll(gen));

    final (detail, chunk) = await _load();
    final thread = SupportThread(
      ticket: detail ?? chunk.ticket ?? SupportTicket.placeholder(ticketId),
      messages: mergeSupportMessages(const [], chunk.items),
      cursor: chunk.cursor,
      meId: ref.read(sessionProvider).user?.id ?? '',
    );
    if (_alive(gen)) _seen(thread);
    return thread;
  }

  /// Murojaat tafsiloti (ixtiyoriy) va oxirgi xabarlar — parallel.
  Future<(SupportTicket?, SupportMessageChunk)> _load() async {
    final detail = _ticketOrNull();
    final chunk = await _repo.latestMessages(ticketId);
    return (await detail, chunk);
  }

  /// Tafsilot ixtiyoriy: xato bo'lsa xabarlar javobidagi `ticket` olinadi.
  Future<SupportTicket?> _ticketOrNull() async {
    try {
      return await _repo.ticket(ticketId);
    } catch (_) {
      return null;
    }
  }

  /// Ro'yxatga: suhbat ochiq va serverdan o'qildi — o'qilmaganlar 0
  /// (web `clearUnread`), [SupportThread.lastActivityAt] gacha hammasi
  /// ko'rilgan. Holati noma'lum (vaqtinchalik) murojaat ro'yxatga qo'shilmaydi.
  /// [serverTime] false — oxirgi faollik vaqti qurilma soatidan olingan:
  /// "ko'rildi" chegarasi berilmaydi (keyingi server javobi uni qo'yadi).
  /// Live Activity ham yangilanadi; [track] — foydalanuvchi yozdi yoki qayta
  /// ochdi (javob kutmoqda): yo'q bo'lsa ochiladi.
  void _seen(SupportThread t, {bool serverTime = true, bool track = false}) {
    final ticket = t.ticket.status.isNotEmpty ? t.ticket.copyWith(unreadCount: 0) : null;
    final upTo = serverTime ? t.lastActivityAt : null;
    ref.read(supportTicketEchoProvider.notifier).seen(ticketId, ticket: ticket, upTo: upTo);
    if (ticket == null) return;
    unawaited(track ? _live.track(ticket, seenUpTo: upTo) : _live.sync(ticket, seenUpTo: upTo));
  }

  void _refreshSoon(int gen) {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 400), () {
      if (_alive(gen)) unawaited(_quietRefresh(gen));
    });
  }

  /// Socket uzilgan va suhbat yakunlanmagan bo'lsa — har [pollEvery] da jim
  /// yangilash (web `usePoll(refresh, 12000, !closed && !online)`). Socket
  /// ulanganda, suhbat yakunlanganda yoki ekran yopilganda to'xtaydi.
  void _syncPoll(int gen) {
    final t = _alive(gen) ? state.value : null;
    final need = t != null && !t.ticket.isClosed && !_socket.isOpen;
    if (!need) {
      _poll?.cancel();
      _poll = null;
      return;
    }
    _poll ??= Timer.periodic(pollEvery, (_) {
      // Oldingi so'rov hali tugamagan (sekin tarmoq) yoki ilova fonda —
      // navbatdagisi o'tkaziladi (web ham faqat sahifa ko'rinib turganda so'raydi).
      if (_inFlight == 0 && _foreground) unawaited(_quietRefresh(gen));
    });
  }

  /// Ilova ekranda (fonda emas). Holat noma'lum bo'lsa (testlar) — ha.
  static bool get _foreground {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }

  Future<void> _quietRefresh(int gen) async {
    if (!_alive(gen) || state.value == null) return;
    try {
      await _refresh(gen);
    } catch (_) {}
  }

  /// Yozishma va murojaatni qayta o'qib, javobni ENG SO'NGGI holatga qo'shadi
  /// (javob kutilayotganda yuborilgan yoki ochilgan xabarlar qoladi; eski
  /// xabarlar ochilgan bo'lsa, oyna ham). Undan keyin boshqa yangilash
  /// boshlangan bo'lsa, bu javob eski — tashlanadi.
  Future<void> _refresh(int gen) async {
    final seq = ++_seq;
    _inFlight++;
    try {
      final (detail, chunk) = await _load();
      // Ekran yopilgan (provider yo'q) bo'lsa holatga tegilmaydi.
      if (!_alive(gen) || seq != _seq) return;
      final latest = state.value;
      if (latest == null) return;
      final next = latest.copyWith(
        ticket: detail ?? chunk.ticket ?? latest.ticket,
        messages: mergeSupportMessages(latest.messages, chunk.items),
        cursor: _olderLoaded ? latest.cursor : chunk.cursor,
      );
      state = AsyncData(next);
      _seen(next);
    } finally {
      _inFlight--;
    }
  }

  /// Tortib yangilash. Xato bo'lsa yozishma saqlanadi, xato chaqiruvchiga qaytadi.
  Future<void> refresh() async {
    if (state.value == null) return;
    await _refresh(_gen);
  }

  /// Matnli xabar yuborish. Xato chaqiruvchiga qaytadi (matn saqlanadi).
  Future<void> send(String text) async {
    final body = text.trim();
    final cur = state.value;
    if (cur == null || body.isEmpty || !cur.canWrite) return;
    final gen = _gen;
    final m = await _repo.send(ticketId, body, clientUserId: cur.ticket.clientUserId);
    if (!_alive(gen)) return;
    final now = DateTime.now().toUtc();
    final sent = m.withFallback(senderUserId: cur.meId, content: body, createdAt: now);
    final latest = state.value ?? cur;
    final at = sent.createdAt ?? now;
    final next = latest.copyWith(
      ticket: latest.ticket.copyWith(lastMessage: sent.content, lastMessageAt: at, updatedAt: at),
      messages: sent.id.isNotEmpty ? mergeSupportMessages(latest.messages, [sent]) : null,
    );
    state = AsyncData(next);
    // Server vaqt bermagan bo'lsa, qurilma soati "ko'rildi" chegarasiga yozilmaydi.
    _seen(next, serverTime: m.createdAt != null, track: true);
    // Yangi raqamli yangilash: yuborishdan oldin boshlangan javob tashlanadi.
    unawaited(_quietRefresh(gen));
  }

  /// Yakunlangan suhbatni qayta ochish ([reason] ixtiyoriy). Javobdagi holat
  /// hali "yakunlangan" bo'lsa — `reopened` (web `doReopen`).
  Future<void> reopen(String reason) async {
    final cur = state.value;
    if (cur == null || !cur.canReopen) return;
    final gen = _gen;
    final answer = await _repo.reopen(ticketId, reason);
    if (!_alive(gen)) return;
    final status = answer.status.isNotEmpty && !answer.isClosed ? answer.status : 'reopened';
    final latest = state.value ?? cur;
    final next = latest.copyWith(ticket: (answer.id.isNotEmpty ? answer : latest.ticket).copyWith(status: status));
    state = AsyncData(next);
    _seen(next, track: true);
    unawaited(_quietRefresh(gen));
  }

  /// Eskiroq xabarlar. Xato chaqiruvchiga qaytadi.
  Future<void> loadOlder() async {
    final cur = state.value;
    if (cur == null || !cur.hasOlder || cur.loadingOlder) return;
    final gen = _gen;
    state = AsyncData(cur.copyWith(loadingOlder: true));
    try {
      final chunk = await _repo.olderMessages(ticketId, cur.cursor, clientUserId: cur.ticket.clientUserId);
      if (!_alive(gen)) return;
      _olderLoaded = true;
      final latest = state.value ?? cur;
      state = AsyncData(latest.copyWith(
        messages: mergeSupportMessages(latest.messages, chunk.items),
        cursor: chunk.cursor,
        loadingOlder: false,
      ));
    } catch (_) {
      if (_alive(gen)) state = AsyncData((state.value ?? cur).copyWith(loadingOlder: false));
      rethrow;
    }
  }

  /// Fayl ilovada ochiladimi (faqat backenddagi fayl, Bearer bilan).
  static bool canOpen(SupportAttachment a) => SupportRepository.apiFilePath(a.url) != null;

  /// Operator yuborgan faylni yuklab oladi ([canOpen] true bo'lsa).
  Future<DownloadedFile> download(SupportAttachment a) {
    final path = SupportRepository.apiFilePath(a.url);
    if (path == null) throw StateError('support attachment is not an API file');
    return _repo.download(path);
  }
}
