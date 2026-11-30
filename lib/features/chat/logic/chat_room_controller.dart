import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/chat_quick_reply.dart';
import 'package:tezkor_himoya_app/core/calls/missed_calls.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart' show SystemDocPicker;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/call_permissions.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';

import '../data/chat_repository.dart';
import '../data/chat_socket.dart';
import '../data/models/chat_call.dart';
import '../data/models/secure_file.dart';
import '../data/models/secure_message.dart';
import '../data/models/secure_reply.dart';
import '../data/models/secure_room.dart';
import 'chat_call_events.dart';
import 'chat_entry.dart';
import 'chat_notice.dart';
import 'chat_peer.dart';
import 'chat_room_data.dart';
import 'chat_rooms_controller.dart';
import 'chat_rooms_reducer.dart';
import 'chat_sent_images.dart';
import 'chat_text.dart';
import 'chat_timeline.dart';
import 'chat_upload_rules.dart';
import 'chat_urgent_records_controller.dart';
import 'chat_voice_clip.dart';
import 'picked_chat_file.dart';

/// Yuborish natijasi (ekran matnni tozalash yoki qoldirishni shunga qarab hal qiladi).
enum ChatSendResult {
  sent,
  empty,

  /// Matnda telefon, e-pochta, havola yoki @username bor — yuborilmadi,
  /// matn yozish maydonida qoladi.
  contactBlocked,

  /// Chat yakunlangan yoki hali yuklanmagan.
  closed,
}

/// Bitta ochiq xona: tarix, xona socketi, yuborish, fayllar, qo'ng'iroqlar.
///
/// Qoidalar (report chat_notif-1..3, web `SecureChat.tsx`):
/// - Tarix `GET /secure-chats/{id}/messages` (butun tarix, server xonani
///   o'qilgan deb belgilaydi). Socket QAYTA ulanganda tarix qayta o'qiladi.
/// - Matn xona socketi orqali `{content, message_type:"text", meta}`; ekranda
///   darhol "yuborilmoqda" pufakchasi, serverdan o'z nusxasi qaytganda
///   almashtiriladi. Socket ochiq bo'lmasa — REST `POST .../messages`.
/// - Socket xato kadrlari: 401 → token yangilanadi, socket qayta ulanadi,
///   yuborilmay qolganlar REST bilan saqlanadi; 409 → chat yakunlangan;
///   403 → yuborish rad etildi.
/// - Ishonchlilik (2026-11-21): socket orqali ketgan matnning nusxasi
///   [echoTimeout] (12 s) ichida kelmasa — tarixdan tekshiriladi (aynan mos
///   matn), topilmasa REST bilan yuboriladi, u ham o'tmasa — "Yuborilmadi ·
///   Qayta yuborish" ([_verifyUndelivered]). Xona socketi uzilganda yoki yarim
///   uzilganda suhbatdosh xabari `/ws/users/me` dagi
///   `secure_chat.message_created` dan ham tushadi ([_onUserMessage]).
/// - Takrorlar xabar `id` si bo'yicha tashlanadi.
/// - Tezkor advokat xonasi: advokat chatni yakunlaydi ([completeUrgentChat]);
///   yakun xonaga `result` xabari bo'lib keladi va chat yopiladi.
/// - Qo'ng'iroqlar (2026-11-21): kiruvchi karta 60 s turadi, "Rad etish"
///   backendga yoziladi ([declineCall]), javob berilsa yoki qo'ng'iroq tugasa
///   o'zi yopiladi; tasmada har qo'ng'iroq — bitta karta, `GET .../calls`
///   tarixidan ham ("Javobsiz qo'ng'iroq" — ilova yopiq paytdagisi ham);
///   o'zim boshlagan osilib qolgan qo'ng'iroqqa yopishilmaydi ([startCall]).
/// - Ovozli xabar (2026-11-23, web `VoiceBar`): `POST .../messages/upload`
///   `{message_type: voice, file: voice-<ts>.m4a, reply_to_message_id?}`
///   ([sendVoice]); darhol "yuborilmoqda" pufakchasi, xatoda "Qayta yuborish" /
///   "O'chirish". Vaqtinchalik fayl (ovoz, kamera, skan) yuborilgach yoki
///   tashlanganda o'chiriladi; yuborilgan ovoz keshga tushadi (qayta yuklanmaydi).
///   Ekran yopilganda shu xonaning ovozi to'xtaydi.
final chatRoomProvider = AsyncNotifierProvider.autoDispose.family<ChatRoomController, ChatRoomData, String>(
  ChatRoomController.new,
);

class ChatRoomController extends AsyncNotifier<ChatRoomData> {
  ChatRoomController(this.roomId);

  final String roomId;

  /// Socket orqali ketgan matnning server nusxasi (echo) shuncha kutiladi.
  static const echoTimeout = Duration(seconds: 12);

  /// User socketdagi xabar: xona socketi ochiq bo'lsa, to'liq nusxasi undan
  /// shuncha kutiladi (odatda millisekundlarda keladi).
  static const userCopyGrace = Duration(milliseconds: 1500);

  /// User socketdan qo'shilgan qisqa nusxa to'liq nusxa bilan almashishi
  /// uchun tarix shuncha kutib qayta o'qiladi (qayta ulanish o'qib ulgurmasa).
  static const upgradeDelay = Duration(seconds: 2);

  // Notifier qayta build bo'lganda ham shu obyekt qoladi: holat har build
  // boshida tozalanadi, eski asinxron ishlar [_gen] bo'yicha to'xtatiladi.
  int _gen = 0;
  WsClient? _ws;
  String _me = '';
  bool _loaded = false;
  final _entries = <ChatEntry>[];
  final _seen = <String>{};
  final _buffer = <SecureMessage>[];
  final _dismissedCalls = <String>{};
  final _myCalls = <String>{};

  /// Yuborilgan vaqtinchalik rasm/skan nusxalari: pufakcha ularni ko'rsatib
  /// turadi (serverdan qayta yuklanmasin) — xona yopilganda o'chiriladi.
  final _sentTemps = <PickedChatFile>[];

  /// Xonadagi qo'ng'iroqlar (ID → bilinganlar): tasmadagi kartalar shundan.
  final _calls = <String, ChatCallTrack>{};
  WsStatus _conn = WsStatus.connecting;
  bool _finished = false;
  ChatCall? _incoming;

  /// Kiruvchi qo'ng'iroq kartasining jiringlash muddati.
  Timer? _ringTimer;

  /// [startCall] ishlayapti: chaqiruvchisi noma'lum `call.created` — o'zimniki.
  int _starting = 0;
  ChatNotice? _notice;
  int _order = 0;
  bool _refreshingAuth = false;

  /// Socket orqali ketgan, nusxasi kutilayotgan matnlar: vaqtinchalik kalit →
  /// taymer va qaysi ulanishda ketgani ([_epoch]).
  final _echo = <String, ({Timer timer, int epoch})>{};

  /// Nusxasi muddatida kelmagan matnlar (taymeri tugagan) — [_verifyOnce] uchun.
  final _overdue = <String>{};

  /// Xona socketi necha marta ochildi (ulanish raqami).
  int _epoch = 0;

  /// [_verifyUndelivered] ishlayapti; shu orada yana taymer tugasa — yana bir marta.
  bool _verifying = false;
  bool _verifyAgain = false;

  /// User socketda eshitilgan, tasmada hali yo'q xabarlar (id → xabar).
  final _held = <String, SecureMessage>{};
  Timer? _heldTimer;

  /// Tasmadagi qisqa nusxalar (user socketdan): to'liq nusxa kelganda almashadi.
  final _partial = <String>{};
  Timer? _upgradeTimer;

  /// Yozayotgan suhbatdoshlar (MD 2026-11-26 §8): user_id → ism va 6 s taymer (kadr yo'qolsa ham
  /// belgi qotib qolmasin).
  final _typers = <String, ({String name, Timer timer})>{};

  /// O'zim yozayotganimni oxirgi marta qachon bildirdim (≤ 4 s da bir marta) va "start" ketganmi.
  DateTime? _typingSentAt;
  bool _typingOn = false;

  static const typingEvery = Duration(seconds: 4);
  static const typingTtl = Duration(seconds: 6);

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  bool _alive(int gen) => gen == _gen && ref.mounted;

  /// [id] dagi ovozdan keyingi (tasmada pastroqdagi) serverdagi ovozli xabar.
  VoiceNext? _nextVoice(String id) {
    if (!ref.mounted) return null;
    final prefix = chatVoicePrefix(roomId);
    final current = id.startsWith(prefix) ? id.substring(prefix.length) : '';
    final voices = sortEntries(_entries)
        .whereType<MessageEntry>()
        .where((e) => e.message.messageType == 'voice' && e.message.id.isNotEmpty && !e.isLocal && !e.isPending)
        .toList();
    final i = voices.indexWhere((e) => e.message.id == current || e.key == current);
    if (i < 0 || i + 1 >= voices.length) return null;
    final next = voices[i + 1].message;
    final key = (roomId: roomId, messageId: next.id);
    return VoiceNext(
      id: chatVoiceKey(roomId, next.id),
      title: (next.sender?.name ?? '').trim(),
      load: () async {
        // autoDispose provayder yuklanguncha tirik tursin.
        final sub = ref.listen(chatVoiceClipProvider(key), (_, _) {});
        try {
          return await ref.read(chatVoiceClipProvider(key).future);
        } finally {
          sub.close();
        }
      },
    );
  }

  @override
  Future<ChatRoomData> build() async {
    _reset();
    final gen = _gen;
    _me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final repo = ref.watch(chatRepositoryProvider);
    final userSocket = ref.watch(userSocketProvider);
    final rooms = ref.read(chatRoomsProvider.notifier);
    final player = ref.read(voicePlayerProvider.notifier);
    final ws = ref.read(chatSocketFactoryProvider).room(roomId);
    _ws = ws;
    final subs = <StreamSubscription<Object?>>[
      ws.events.listen(_onFrame),
      ws.statusChanges.listen(_onStatus),
      ws.reconnected.listen((_) => unawaited(_reloadHistory())),
      userSocket.on('secure_chat.message_created').listen(_onUserMessage),
      // MD 2026-11-26 §12–13: tahrirlash, o'chirish, reaksiyalar (boshqa qurilma yoki suhbatdosh).
      userSocket.on('secure_chat.message_edited').listen(_onUserChange),
      userSocket.on('secure_chat.message_deleted').listen(_onUserChange),
      userSocket.on('secure_chat.reaction_changed').listen(_onUserChange),
    ];
    // Ovozli xabar oxirigacha eshitilsa — keyingisi o'zi boshlanadi (Telegram'dagidek).
    player.setNext(chatVoicePrefix(roomId), _nextVoice);
    ref.onDispose(() {
      for (final s in subs) {
        unawaited(s.cancel());
      }
      _ringTimer?.cancel();
      // Xonadan chiqildi: "yozmoqda" to'xtaydi.
      if (_typingOn && ws.isOpen) ws.send({'event': 'typing', 'state': 'stop'});
      _typingOn = false;
      _clearTypers();
      _stopTimers();
      unawaited(ws.dispose());
      rooms.closeRoom(roomId);
      // Xona ekrani yopildi: ovozli xabar Telegram'dagidek eshitilaveradi (mini pleer, 2026-11-26),
      // faqat navbatdagisini o'zi boshlash to'xtaydi (boshqa provayder `onDispose` ichida
      // o'zgartirilmaydi — keyingi tikda).
      Future.microtask(() => player.setNext(chatVoicePrefix(roomId), null));
      _dropSentTemps();
    });
    // Ekrandagi xona: unga kelgan xabarlar o'qilmagan sanalmaydi. Boshqa
    // provider build ichida o'zgartirilmaydi — keyingi tikda.
    Future.microtask(() {
      if (_alive(gen)) rooms.openRoom(roomId);
    });

    unawaited(ws.connect());
    final List<SecureMessage> history;
    try {
      history = await repo.messages(roomId);
    } catch (_) {
      await ws.close();
      rethrow;
    }
    if (!_alive(gen)) return _snapshot();
    _loaded = true;
    for (final m in history) {
      _push(m);
    }
    // Tarix kelguncha socketda eshitilganlar.
    for (final m in _buffer) {
      _applyIncoming(m, noteList: false);
    }
    _buffer.clear();
    // Tarix kelguncha user socketda eshitilgan, tarixda ham, xona socketida ham yo'qlari.
    _flushHeld();
    // Shu qurilmada javobsiz qolgan qo'ng'iroqlar (jiringlash dvigateli yozadi).
    _applyMissed(ref.read(missedCallsProvider));
    ref.listen<List<MissedCall>>(missedCallsProvider, (_, list) {
      if (_alive(gen) && _applyMissed(list)) _emit();
    });
    // Kiruvchi qo'ng'iroq rad etilib, tayyor qisqa javob shu xonaga (provider
    // build ichida boshqasini o'zgartirmaydi — keyingi tikda).
    Future.microtask(() {
      if (_alive(gen)) _sendQuickReply();
    });
    ref.listen<Map<String, String>>(chatQuickReplyProvider, (_, replies) {
      if (!replies.containsKey(roomId)) return;
      Future.microtask(() {
        if (_alive(gen)) _sendQuickReply();
      });
    });
    return _snapshot();
  }

  /// "Xabar bilan javob berish" ([chatQuickReplyProvider]): oddiy xabar kabi
  /// yuboriladi (socket yoki REST, kontakt tekshiruvi bilan).
  void _sendQuickReply() {
    final text = ref.read(chatQuickReplyProvider.notifier).take(roomId);
    if (text != null) sendText(text);
  }

  /// Shu qurilmada jiringlab, javobsiz qolgan qo'ng'iroqlar ([missedCallsProvider]):
  /// tasmadagi kartasi "Javobsiz qo'ng'iroq" — `GET .../calls` da ishtirokchilar
  /// ro'yxati bo'lmasa ham. true — tasma o'zgardi.
  bool _applyMissed(List<MissedCall> list) {
    var changed = false;
    for (final m in list) {
      if (m.roomId != roomId || m.callId.isEmpty) continue;
      final t = _trackOf(m.callId);
      if (t.missedHere) continue;
      t.markMissed(callerUserId: m.callerUserId, type: m.callType, at: m.at.toUtc());
      _syncCallRows(t);
      changed = true;
    }
    return changed;
  }

  // ── "Yozmoqda…" (MD 2026-11-26 §8) ─────────────────────────────────

  /// Yozish maydoni o'zgardi: matn bor — ko'pi bilan 4 s da bir marta `start`; bo'shadi — `stop`.
  /// Matnning o'zi yuborilmaydi.
  void composing(bool hasText, {DateTime? now}) {
    final ws = _ws;
    if (ws == null || !ws.isOpen || _finished || !_loaded) {
      if (!hasText) _typingOn = false;
      return;
    }
    if (!hasText) {
      if (_typingOn) ws.send({'event': 'typing', 'state': 'stop'});
      _typingOn = false;
      _typingSentAt = null;
      return;
    }
    final t = now ?? DateTime.now();
    final last = _typingSentAt;
    if (_typingOn && last != null && t.difference(last) < typingEvery) return;
    if (ws.send({'event': 'typing', 'state': 'start'})) {
      _typingOn = true;
      _typingSentAt = t;
    }
  }

  void _onTyping(Map<String, dynamic> frame) {
    final room = str(frame['room_id']).trim();
    if (room.isNotEmpty && room != roomId) return;
    final user = str(frame['user_id']).trim();
    if (user.isEmpty || user == _me) return;
    if (str(frame['state']) == 'stop') {
      _dropTyper(user);
      return;
    }
    _typers.remove(user)?.timer.cancel();
    _typers[user] = (name: str(frame['name']).trim(), timer: Timer(typingTtl, () => _dropTyper(user)));
    _emit();
  }

  void _dropTyper(String user) {
    final t = _typers.remove(user);
    if (t == null) return;
    t.timer.cancel();
    _emit();
  }

  void _clearTypers() {
    for (final t in _typers.values) {
      t.timer.cancel();
    }
    _typers.clear();
  }

  // ── Yuborish ──────────────────────────────────────────────────────

  /// Matn yuborish. Kontakt bo'lsa yuborilmaydi (matn maydonda qoladi).
  ChatSendResult sendText(String content, {SecureMessage? replyTo}) {
    final text = content.trim();
    if (text.isEmpty) return ChatSendResult.empty;
    if (!_loaded || _finished) return ChatSendResult.closed;
    if (chatContacts(text).isNotEmpty) return ChatSendResult.contactBlocked;
    _sendTextNow(text, replyTo?.id ?? '', replyTo?.asReply());
    return ChatSendResult.sent;
  }

  /// Fayllarni birma-bir yuboradi (ko'pi bilan 10 ta). Izoh va javob
  /// faqat birinchisiga qo'shiladi.
  Future<ChatSendResult> sendFiles(List<PickedChatFile> files, {String caption = '', SecureMessage? replyTo}) async {
    if (files.isEmpty) return ChatSendResult.empty;
    if (!_loaded || _finished) return ChatSendResult.closed;
    final cap = caption.trim();
    if (cap.isNotEmpty && chatContacts(cap).isNotEmpty) return ChatSendResult.contactBlocked;
    final gen = _gen;
    var first = true;
    for (final f in files.take(maxTrayFiles)) {
      if (!_alive(gen) || _finished) break;
      await _upload(
        f,
        caption: first ? cap : '',
        replyToId: first ? (replyTo?.id ?? '') : '',
        quote: first ? replyTo?.asReply() : null,
      );
      first = false;
    }
    return ChatSendResult.sent;
  }

  /// Ovozli xabar (yozib bo'lingan `.m4a`). Javob iqtibosi bilan. Fayl
  /// yuborilgach o'chiriladi; yuborilmasa — "Qayta yuborish" uchun qoladi.
  Future<ChatSendResult> sendVoice(VoiceNoteFile note, {SecureMessage? replyTo}) async {
    if (!_loaded || _finished) {
      unawaited(deleteVoiceNoteFile(note.path));
      return ChatSendResult.closed;
    }
    await _upload(
      PickedChatFile(
        path: note.path,
        name: note.name,
        size: note.size,
        messageType: 'voice',
        duration: note.duration,
        levels: note.levels,
        temp: true,
      ),
      caption: '',
      replyToId: replyTo?.id ?? '',
      quote: replyTo?.asReply(),
    );
    return ChatSendResult.sent;
  }

  /// Iqtibos qilingan xabar tasmada bormi; yo'q bo'lsa tarix bir marta qayta
  /// o'qiladi (tarixda sahifalash yo'q — topilmasa, xabar o'chirilgan).
  Future<bool> ensureMessage(String messageId) async {
    final id = messageId.trim();
    if (id.isEmpty || !_loaded) return false;
    if (_seen.contains(id)) return true;
    final gen = _gen;
    final List<SecureMessage> list;
    try {
      list = await _repo.messages(roomId);
    } catch (_) {
      return false;
    }
    if (!_alive(gen)) return false;
    _mergeHistory(list);
    _emit();
    return _seen.contains(id);
  }

  /// Yuborilmagan xabarni qayta yuborish.
  void retry(String key) {
    if (!_loaded || _finished) return;
    final i = _entries.indexWhere((e) => e.key == key);
    if (i < 0) return;
    final e = _entries[i];
    if (e is! MessageEntry || !e.isFailed) return;
    _entries.removeAt(i);
    final m = e.message;
    final file = e.localFile;
    if (file != null) {
      unawaited(_upload(file, caption: m.content, replyToId: m.replyToId, quote: m.replyTo));
    } else if (m.content.trim().isNotEmpty) {
      _sendTextNow(m.content.trim(), m.replyToId, m.replyTo);
    } else {
      _emit();
    }
  }

  /// Yuborilmagan xabarni olib tashlash (vaqtinchalik fayli ham o'chadi).
  void discard(String key) {
    for (final e in _entries) {
      if (e is MessageEntry && e.key == key && e.isFailed) {
        final f = e.localFile;
        if (f != null && f.temp) unawaited(_dropTemp(f));
      }
    }
    _entries.removeWhere((e) => e.key == key && e is MessageEntry && e.isFailed);
    _emit();
  }

  void _dropSentTemps() {
    for (final f in _sentTemps) {
      unawaited(_dropTemp(f));
    }
    _sentTemps.clear();
  }

  /// Vaqtinchalik fayl (faqat ilovaning vaqtinchalik papkasidagisi) o'chiriladi.
  static Future<void> _dropTemp(PickedChatFile f) async {
    if (f.isVoice) {
      await deleteVoiceNoteFile(f.path);
    } else {
      await SystemDocPicker.discardTemp(f.path);
    }
  }

  /// Faylni Bearer token bilan yuklab olish (faqat ishtirokchilarga).
  Future<DownloadedFile> download(String messageId) => _repo.download(roomId, messageId);

  /// Tezkor advokat chat konsultatsiyasini yakunlash (`POST .../chat/complete`
  /// `{summary}`) — faqat mijoz bo'lmagan ishtirokchi. Yakunlangach yozuv
  /// va xona `completed`, keyingi xabarlar 409, mijozga baholash ochiladi.
  /// 409 — kimdir allaqachon yakunlagan: kutilgan holat, xato emas. Boshqa
  /// xatolar chaqiruvchiga qaytadi (403 bo'lsa ekran amalni olib tashlaydi).
  Future<void> completeUrgentChat(String recordId, String summary) async {
    final gen = _gen;
    try {
      await _repo.completeUrgentChat(recordId, summary.trim());
    } on ApiError catch (e) {
      if (!e.isConflict) rethrow;
    }
    if (!_alive(gen)) return;
    _finished = true;
    _emit();
  }

  /// Ilova qayta ochilganda: kutmasdan qayta ulanish. Xona socketi endi
  /// `ping` ga `pong` qaytaradi (2026-11-21, MOBILE §7.1: har 25 s ping,
  /// 10 s ichida javob bo'lmasa — qayta ulanish, `chat_socket.dart`), lekin
  /// fonda uzilgan ulanish shu tekshiruvgacha "ochiq" ko'rinishi mumkin —
  /// shuning uchun bu yerda kutilmaydi; qayta ulanish tarixni ham qayta o'qiydi.
  void reconnectNow() {
    if (_loaded) unawaited(_ws?.reconnectNow());
  }

  // ── Qo'ng'iroqlar ─────────────────────────────────────────────────

  /// Qo'ng'iroq boshlash (sarlavhadagi tugmalar, "Qayta qo'ng'iroq"):
  /// - xonada davom etayotgan qo'ng'iroq bo'lsa — unga qo'shiladi (ichida
  ///   boshqalar bor yoki hali yangi);
  /// - o'zim boshlagan, [ChatCall.staleAfter] dan eski va ichida hech kim yo'q
  ///   qo'ng'iroq (ilova yopilib qolgandan "osilgan") — avval tugatiladi
  ///   (`POST .../end`), keyin yangisi yaratiladi va suhbatdoshga jiringlaydi:
  ///   aks holda backend o'sha eski qo'ng'iroqni qaytarardi, hech kim jiringlamasdi;
  /// - bo'lmasa yangisi (`POST .../calls`) — suhbatdosh(lar) taklif qilinib
  ///   ([_callees], `participant_user_ids`): backend jiringlashni faqat
  ///   taklif qilinganlarga yuboradi. Avval ro'yxat yuborilmasdi — qo'ng'iroq
  ///   suhbatdoshda faqat shu chat ochiq turganda chiqardi (bosh sahifa,
  ///   buyurtmalar va boshqa sahifalarda jiringlamasdi), rad etishi ham
  ///   chaqiruvchiga yetmasdi.
  ///
  /// [title] — qo'ng'iroq ekranidagi nom (suhbatdosh ismi); [callTitle] —
  /// backendga yoziladigan qo'ng'iroq nomi ("Audio qo'ng'iroq", web kabi):
  /// qabul qiluvchida qo'ng'iroq nomi bo'lib chiqadi, unga o'z ismi emas.
  ///
  /// Tashqi advokat va yurist (2026-11-21, MOBILE §6): faqat buyurtma mijozi
  /// taklif qilinadi ([_callees]). Backend ro'yxatni
  /// `403 external_seller_invite_forbidden` bilan rad etsa (ro'yxatda mijozdan
  /// boshqalar ham bo'lgan — masalan, sessiyadagi ruxsatlar eskirgan) — BIR
  /// marta faqat mijoz bilan qayta so'raladi; oldin xonada o'zim boshlagan
  /// qo'ng'iroq yaratilmaganligi tekshiriladi (bor bo'lsa — unga qo'shiladi:
  /// ikki qo'ng'iroq jiringlamasin). Bu kod xonani "qo'ng'iroq yopiq" deb
  /// belgilamaydi — mijoz bilan qo'ng'iroq mumkin.
  Future<CallSession> startCall({required bool video, required String title, required String callTitle}) async {
    final gen = _gen;
    _starting++;
    try {
      final calls = await _repo.calls(roomId);
      final now = DateTime.now().toUtc();
      final live = calls.where((c) => c.id.isNotEmpty && c.isLive && !c.isOver).toList()
        ..sort((a, b) => (b.startedAt ?? now).compareTo(a.startedAt ?? now));
      for (final c in live) {
        if (c.isStaleOwnFor(_me, now)) {
          await _endStale(c.id);
          continue;
        }
        _forgetIncoming(c.id);
        return await _repo.joinSession(roomId, c, title: title, isCaller: _me.isNotEmpty && c.callerUserId == _me);
      }
      final row = _RoomRow();
      final invite = await _callees(calls, row);
      ChatCall created;
      try {
        created = await _repo.startCall(roomId, video: video, title: callTitle, invite: invite);
      } on ApiError catch (e) {
        if (invite.length > 1 && isInviteForbidden(e)) {
          // Faqat mijoz bilan — bir marta (oldin o'zimniki yaratilmaganmi).
          final mine = await _freshOwnCall({for (final c in calls) c.id});
          if (mine != null) {
            _forgetIncoming(mine.id);
            if (gen == _gen) _noteOwnCall(mine);
            return await _repo.joinSession(roomId, mine, title: title, isCaller: true);
          }
          final client = await _orderClientOf(row);
          if (client == null) rethrow;
          created = await _repo.startCall(roomId, video: video, title: callTitle, invite: [client]);
        } else {
          // Taklif ro'yxatini rad etgan backend (400/422) — qo'ng'iroq baribir
          // boshlansin (avvalgidek, ro'yxatsiz; suhbatdosh chatda ko'radi).
          if (invite.isEmpty || (e.status != 400 && e.status != 422)) rethrow;
          created = await _repo.startCall(roomId, video: video, title: callTitle);
        }
      }
      _forgetIncoming(created.id);
      if (gen == _gen) _noteOwnCall(created);
      if (created.hasToken) return _repo.createdSession(roomId, created, title: title);
      return await _repo.joinSession(roomId, created, title: title, isCaller: true);
    } finally {
      if (gen == _gen) _starting--;
    }
  }

  /// Taklif rad etildi: tashqi advokat buyurtma mijozidan boshqasini taklif
  /// qila olmaydi (`403 external_seller_invite_forbidden`, MOBILE §6). Kod
  /// `detail.code` da yoki tepada keladi.
  static bool isInviteForbidden(Object? e) {
    if (e is! ApiError || e.status != 403) return false;
    final code = e.errorCode.trim().isNotEmpty ? e.errorCode.trim() : str(e.data['code']).trim();
    return code == inviteForbiddenCode;
  }

  /// [isInviteForbidden] kodi.
  static const inviteForbiddenCode = 'external_seller_invite_forbidden';

  /// Faqat buyurtma mijozini taklif qiladigan hisob: advokat/yurist va
  /// qo'ng'iroq boshlash huquqi ([canStartCallsFor]: `meetings.manage` yoki
  /// call-markaz) yo'q — tashqi advokat (MOBILE §6).
  bool get _clientOnly {
    final s = ref.read(sessionProvider);
    return s.isSeller && !canStartCallsFor(s);
  }

  /// Rad javobidan keyin xonada o'zim boshlagan, hali tirik YANGI qo'ng'iroq
  /// (urinishdan oldingi ro'yxatda — [known] da — bo'lmagan). Xona o'qilmasa —
  /// null (faqat mijoz bilan yangisi so'raladi).
  Future<ChatCall?> _freshOwnCall(Set<String> known) async {
    if (_me.isEmpty) return null;
    try {
      for (final c in await _repo.calls(roomId)) {
        if (c.id.isNotEmpty && !known.contains(c.id) && c.callerUserId == _me && c.isLive && !c.isOver) return c;
      }
    } on ApiError {
      // Ro'yxat o'qilmadi — faqat mijoz bilan yangisi so'raladi.
    }
    return null;
  }

  /// Buyurtma mijozining id si ([chatOrderClient]): xona qatori yoki
  /// `GET /secure-chats/{id}`; noma'lum — null.
  Future<String?> _orderClientOf(_RoomRow row) async => chatOrderClient(await _rowOf(row), _me)?.id;

  /// Xona qatori: umumiy ro'yxatdan, bo'lmasa `GET /secure-chats/{id}` (bir
  /// marta; xato — null).
  Future<SecureRoom?> _rowOf(_RoomRow cache) async {
    if (cache.read) return cache.room;
    cache.read = true;
    for (final r in ref.read(chatRoomsProvider).value ?? const <SecureRoom>[]) {
      if (r.id == roomId) return cache.room = r;
    }
    try {
      cache.room = await _repo.room(roomId);
    } catch (_) {
      cache.room = null;
    }
    return cache.room;
  }

  /// Qo'ng'iroq kimga jiringlaydi ([chatCallees]): xona qatori — umumiy
  /// ro'yxatdan, bo'lmasa `GET /secure-chats/{id}`; u ham bo'lmasa — xonadagi
  /// oldingi qo'ng'iroqlar qatnashchilari. Bo'sh — taklifsiz (eski xatti-harakat:
  /// suhbatdosh faqat chatda ko'radi). Xatolar qo'ng'iroqni to'xtatmaydi.
  ///
  /// Tashqi advokat ([_clientOnly]) — FAQAT buyurtma mijozi
  /// ([chatOrderClient]); mijoz noma'lum (masalan, buyurtmasiz xona) — bo'sh
  /// (boshqa ishtirokchilar taklif qilinmaydi).
  Future<List<String>> _callees(List<ChatCall> calls, [_RoomRow? cache]) async {
    final rowCache = cache ?? _RoomRow();
    if (_clientOnly) {
      final client = await _orderClientOf(rowCache);
      return client == null ? const [] : [client];
    }
    SecureRoom? row;
    for (final r in ref.read(chatRoomsProvider).value ?? const <SecureRoom>[]) {
      if (r.id == roomId) {
        row = r;
        break;
      }
    }
    var ids = chatCallees(row, _me);
    if (ids.isEmpty) {
      try {
        final fetched = await _repo.room(roomId);
        rowCache
          ..read = true
          ..room = fetched;
        ids = chatCallees(fetched, _me);
      } catch (_) {
        // Xona qatori o'qilmadi — qo'ng'iroqlar tarixidan.
      }
    } else {
      rowCache
        ..read = true
        ..room = row;
    }
    if (ids.isNotEmpty) return ids;
    final past = <String>[];
    for (final c in calls) {
      for (final raw in [c.callerUserId, for (final m in c.members) m.userId]) {
        final id = raw.trim();
        if (id.isNotEmpty && id != _me && !past.contains(id)) past.add(id);
      }
    }
    return past;
  }

  /// Osilib qolgan o'z qo'ng'irog'imni tugatish. Tarmoq xatosi — yuqoriga
  /// (qo'ng'iroq boshlanmaydi, "qayta urining"); boshqa javoblar (409 —
  /// allaqachon tugagan, 403, 404) — yangisi baribir so'raladi.
  Future<void> _endStale(String callId) async {
    try {
      await _repo.endCall(roomId, callId);
    } on ApiError catch (e) {
      if (e.status == 0) rethrow;
    }
  }

  /// Xonadagi davom etayotgan qo'ng'iroqqa qo'shilish (kiruvchi karta,
  /// tasmadagi qo'ng'iroq kartasi, bildirishnomadagi `?join=`).
  /// null — qo'ng'iroq allaqachon tugagan.
  Future<CallSession?> joinCall(String callId, {required String title}) async {
    final calls = await _repo.calls(roomId);
    ChatCall? call;
    for (final c in calls) {
      if (c.id == callId) {
        call = c;
        break;
      }
    }
    _forgetIncoming(callId);
    if (call == null || !call.isLive || call.isOver) return null;
    return _repo.joinSession(roomId, call, title: title, isCaller: _me.isNotEmpty && call.callerUserId == _me);
  }

  /// Kiruvchi qo'ng'iroq kartasini yopish (qayta ko'rsatilmaydi). Backendga
  /// hech narsa yubormaydi — rad etish [declineCall].
  void dismissCall(String callId) {
    _dismissedCalls.add(callId);
    if (_incoming?.id == callId) _setIncoming(null);
    _emit();
  }

  /// "Rad etish": karta darhol yopiladi va backendga
  /// `PATCH .../participants/{me} {status: declined}` — chaqiruvchi rad
  /// etilganini biladi (1:1 da qo'ng'iroq tugaydi). Javob kutilmaydi, xatosi
  /// ko'rsatilmaydi (web `IncomingCallWatcher.decline` kabi): yozuv yetmasa
  /// ham qo'ng'iroq chaqiruvchida o'z muddati bilan tugaydi.
  void declineCall(String callId) {
    dismissCall(callId);
    final me = _me;
    if (callId.isEmpty || me.isEmpty) return;
    unawaited(_repo.declineCall(roomId, callId, me).then<void>((_) {}, onError: (Object _) {}));
  }

  /// Shu qurilmada boshladim yoki qo'shildim: karta yopiladi, qo'ng'iroq
  /// "javobsiz" sanalmaydi.
  void _forgetIncoming(String callId) {
    if (callId.isEmpty) return;
    _myCalls.add(callId);
    _calls[callId]?.joinedByMe = true;
    if (_incoming?.id == callId) {
      _setIncoming(null);
      _emit();
    }
  }

  /// Kiruvchi qo'ng'iroq kartasi. [since] — jiringlash boshlangan payt: karta
  /// [ChatCall.ringTimeout] dan keyin o'zi yopiladi (telefon kabi 60 s;
  /// qo'ng'iroq davom etsa, tasmadagi kartasidan qo'shilish mumkin).
  void _setIncoming(ChatCall? call, {DateTime? since}) {
    _ringTimer?.cancel();
    _ringTimer = null;
    _incoming = call;
    if (call == null) return;
    final now = DateTime.now().toUtc();
    final start = since == null || since.isAfter(now) ? now : since;
    final left = ChatCall.ringTimeout - now.difference(start);
    if (left <= Duration.zero) {
      _incoming = null;
      return;
    }
    final gen = _gen;
    _ringTimer = Timer(left, () {
      if (!_alive(gen) || _incoming?.id != call.id) return;
      _ringTimer = null;
      _incoming = null;
      _emit();
    });
  }

  /// O'zim yaratgan qo'ng'iroq: tasmada darhol mening tomonimda (socketdagi
  /// `call.created` kechiksa yoki chaqiruvchisiz kelsa ham).
  void _noteOwnCall(ChatCall c) {
    if (c.id.isEmpty) return;
    final t = _trackOf(c.id)..absorb(c, _me);
    if (t.callerId.isEmpty) t.callerId = _me;
    t.joinedByMe = true;
    if (!t.over) t.seenLive = true;
    _syncCallRows(t);
    _emit();
  }

  ChatCallTrack _trackOf(String callId) =>
      _calls.putIfAbsent(callId, () => ChatCallTrack(callId)..joinedByMe = _myCalls.contains(callId));

  /// Qo'ng'iroqning tasmadagi qatori: boshlanganda — "started", tugagach —
  /// "ended" (javobsiz / davomiylik / javob berilmadi). Qator qo'ng'iroq
  /// boshlangan joyda turadi; yangilanganda tartibi saqlanadi.
  void _syncCallRows(ChatCallTrack t) {
    final me = _me;
    final ended = t.over;
    final key = 'call-${ended ? CallLineKind.ended.name : CallLineKind.started.name}-${t.id}';
    final i = _entries.indexWhere((e) => e.key == key);
    final line = CallLineEntry(
      key: key,
      at: t.startedAt ?? t.endedAt ?? DateTime.now().toUtc(),
      order: i < 0 ? _order++ : _entries[i].order,
      kind: ended ? CallLineKind.ended : CallLineKind.started,
      video: t.video,
      callId: t.id,
      outgoing: t.outgoing(me),
      missed: t.missedFor(me),
      noAnswer: t.noAnswerFor(me),
      duration: t.talkFor(me),
      recording: t.recording,
    );
    if (i < 0) {
      _entries.add(line);
    } else {
      _entries[i] = line;
    }
  }

  // ── Ichki ishlar ──────────────────────────────────────────────────

  void _reset() {
    _dropSentTemps();
    _gen++;
    _ws = null;
    _me = '';
    _loaded = false;
    _entries.clear();
    _seen.clear();
    _buffer.clear();
    _dismissedCalls.clear();
    _myCalls.clear();
    _calls.clear();
    _ringTimer?.cancel();
    _ringTimer = null;
    _starting = 0;
    _conn = WsStatus.connecting;
    _finished = false;
    _incoming = null;
    _notice = null;
    _refreshingAuth = false;
    _clearTypers();
    _typingOn = false;
    _typingSentAt = null;
    _stopTimers();
    _epoch = 0;
    _verifying = false;
    _verifyAgain = false;
    _held.clear();
    _partial.clear();
  }

  /// Nusxa kutish, user socket xabarlari va tarix taymerlari.
  void _stopTimers() {
    for (final w in _echo.values) {
      w.timer.cancel();
    }
    _echo.clear();
    _overdue.clear();
    _heldTimer?.cancel();
    _heldTimer = null;
    _upgradeTimer?.cancel();
    _upgradeTimer = null;
  }

  String _tmpKey() => '${MessageEntry.tmpPrefix}${DateTime.now().microsecondsSinceEpoch}-${_order++}';

  ChatRoomData _snapshot() => ChatRoomData(
    entries: List.unmodifiable(sortEntries(_entries)),
    connection: _conn,
    finished: _finished,
    incomingCall: _incoming,
    notice: _notice,
    typing: List.unmodifiable([for (final t in _typers.values) t.name]),
  );

  void _emit() {
    if (!_loaded || !ref.mounted) return;
    state = AsyncData(_snapshot());
  }

  void _sendTextNow(String text, String replyToId, SecureReply? quote) {
    final key = _tmpKey();
    final ws = _ws;
    // Socket orqali: backend xabarni xonadagi hammaga jonli tarqatadi
    // (REST POST tarqatmaydi). Socket yopiq bo'lsa — REST.
    final viaSocket =
        ws != null &&
        ws.isOpen &&
        ws.send({
          'content': text,
          'message_type': 'text',
          'meta': replyToId.isEmpty ? <String, dynamic>{} : {'reply_to_message_id': replyToId},
        });
    _entries.add(
      MessageEntry(
        key: key,
        message: SecureMessage(
          id: key,
          senderId: _me,
          content: text,
          createdAt: DateTime.now().toUtc(),
          replyToId: replyToId,
          replyTo: quote,
        ),
        order: _order++,
        state: ChatSendState.pending,
        viaSocket: viaSocket,
      ),
    );
    _emit();
    if (viaSocket) {
      _watchEcho(key);
    } else {
      unawaited(_sendRest(key, text, replyToId));
    }
  }

  Future<void> _sendRest(String key, String text, String replyToId) async {
    final gen = _gen;
    final e = await _postRest(key, text, replyToId);
    if (!_alive(gen)) return;
    if (e != null) _notice = _restNotice(e) ?? _notice;
    _emit();
  }

  /// REST `POST .../messages`: pufakcha server nusxasi bilan almashadi; xato
  /// bo'lsa — "yuborilmadi" (409 — chat yakunlangan, qayta urinish befoyda).
  /// Qaytaradi: xato (null — saqlandi yoki xona allaqachon boshqa).
  Future<Object?> _postRest(String key, String text, String replyToId) async {
    final gen = _gen;
    final SecureMessage m;
    try {
      m = await _repo.sendText(roomId, text, replyToId: replyToId);
    } catch (e) {
      if (!_alive(gen)) return null;
      _markFailed(key);
      if (e is ApiError && e.isConflict) _finished = true;
      return e;
    }
    if (_alive(gen)) {
      _replaceEntry(key, m);
      _noteList(m);
    }
    return null;
  }

  /// REST xatosining xabari (SnackBar). null — xabar kerak emas (409: chat
  /// yakunlangani o'zi ko'rinadi; foydalanuvchi bekor qilgan).
  ChatNotice? _restNotice(Object e) {
    if (e is! ApiError) return ChatNotice(ChatNoticeKind.sendFailed);
    final blocked = e.contactBlocked;
    if (e.isConflict || e.isAborted) return null;
    if (blocked != null) return ChatNotice(ChatNoticeKind.contactBlocked, detail: blocked.filteredPreview);
    if (e.isForbidden) return ChatNotice(ChatNoticeKind.forbidden, detail: e.serverText);
    return ChatNotice(ChatNoticeKind.sendFailed);
  }

  /// Socket orqali ketib, yetmagan matnlarni navbat bilan REST bilan saqlaydi
  /// (javob iqtibosi bilan; socket 401 va nusxa kelmaganda). Pufakchalar
  /// darhol socketniki emas — keyingi socket xatosi yoki tekshiruv ularni
  /// qayta yubormaydi. Internet yo'q yoki chat yakunlangan bo'lsa, qolganlari
  /// urinmasdan "yuborilmadi". Xabar (SnackBar) — bitta.
  Future<void> _resendViaRest(List<String> keys) async {
    final gen = _gen;
    final todo = <String>[];
    for (final key in keys) {
      final i = _pendingAt(key);
      final e = i < 0 ? null : _entries[i];
      if (e is! MessageEntry || !e.viaSocket) continue;
      _forgetEcho(key);
      _entries[i] = e.copyWith(viaSocket: false);
      todo.add(key);
    }
    if (todo.isEmpty) return;
    Object? error;
    for (final key in todo) {
      if (!_alive(gen)) return;
      final i = _pendingAt(key);
      final e = i < 0 ? null : _entries[i];
      if (e is! MessageEntry) continue;
      if (_finished || (error is ApiError && error.isNetwork)) {
        _markFailed(key);
        continue;
      }
      final err = await _postRest(key, e.message.content, e.message.replyToId);
      if (!_alive(gen)) return;
      if (err != null) error = err;
      _emit();
    }
    if (error != null) _notice = _restNotice(error) ?? _notice;
    _emit();
  }

  /// Kutilayotgan (yuborilayotgan) pufakcha indeksi; -1 — yo'q yoki holati boshqa.
  int _pendingAt(String key) {
    final i = _entries.indexWhere((e) => e.key == key);
    if (i < 0) return -1;
    final e = _entries[i];
    return e is MessageEntry && e.isPending ? i : -1;
  }

  // ── Nusxa (echo) kutish ───────────────────────────────────────────

  /// Socket orqali ketgan matn: server nusxasi [echoTimeout] ichida kelmasa —
  /// [_verifyUndelivered].
  void _watchEcho(String key) {
    final gen = _gen;
    _forgetEcho(key);
    _echo[key] = (
      timer: Timer(echoTimeout, () {
        if (!_alive(gen) || _pendingAt(key) < 0) return;
        _overdue.add(key);
        unawaited(_verifyUndelivered());
      }),
      epoch: _epoch,
    );
  }

  void _forgetEcho(String key) {
    _echo.remove(key)?.timer.cancel();
    _overdue.remove(key);
  }

  /// Socket orqali ketgan matnning nusxasi [echoTimeout] ichida kelmadi. Xona
  /// socketining ping/pong qo'riqchisi (25 s + 10 s) yarim uzilgan ulanishni
  /// [echoTimeout] dan kechroq sezishi mumkin: ulanish "ochiq" ko'rinadi
  /// (yuborish true qaytaradi, xabar esa yetmaydi). Muddati o'tganlar
  /// va ular bilan bir ulanishda (yoki undan oldin) ketgan hamma kutilayotgan
  /// matn bitta tekshiruvda ([_verifyOnce]); keyingi ulanishda ketganlar —
  /// o'z taymeri bilan:
  /// 1) xabar hozirgi ulanishda ketgan va socket "ochiq" — qayta ulanadi
  ///    (keyingi xabarlar ham, kelganlar ham yangi ulanishda);
  /// 2) tarix o'qiladi — serverga yetgani "yuborildi" (aynan mos matn), takror
  ///    yuborilmaydi;
  /// 3) topilmaganlari REST bilan, navbat bilan ([_resendViaRest]); u ham
  ///    o'tmasa — "Yuborilmadi · Qayta yuborish".
  /// Tarixni o'qib bo'lmasa (internet yo'q) — REST'siz "Yuborilmadi": yetgan-
  /// yetmagani noma'lum, takror xabar bo'lmasin; keyingi tarix o'qishida
  /// yetgani topilsa, pufakcha o'zi "yuborildi" bo'ladi.
  Future<void> _verifyUndelivered() async {
    if (_verifying) {
      _verifyAgain = true;
      return;
    }
    _verifying = true;
    final gen = _gen;
    try {
      do {
        _verifyAgain = false;
        await _verifyOnce(gen);
      } while (_alive(gen) && _verifyAgain);
    } finally {
      if (gen == _gen) _verifying = false;
    }
  }

  Future<void> _verifyOnce(int gen) async {
    bool socketPending(String key) {
      final i = _pendingAt(key);
      final e = i < 0 ? null : _entries[i];
      return e is MessageEntry && e.viaSocket;
    }

    // Muddati o'tganlarning eng yangi ulanishi: shu va undan oldingi
    // ulanishlarda ketganlar bitta tekshiruvda.
    var upTo = -1;
    for (final k in _overdue) {
      final epoch = _echo[k]?.epoch ?? -1;
      if (socketPending(k) && epoch > upTo) upTo = epoch;
    }
    _overdue.clear();
    if (upTo < 0) return;
    final keys = [
      for (final e in _entries)
        if (e is MessageEntry && e.isPending && e.viaSocket && (_echo[e.key]?.epoch ?? upTo) <= upTo) e.key,
    ];
    if (keys.isEmpty) return;
    final current = upTo == _epoch;
    for (final k in keys) {
      _forgetEcho(k);
    }
    final ws = _ws;
    if (current && ws != null && ws.isOpen) unawaited(ws.reconnectNow());
    List<SecureMessage>? history;
    try {
      history = await _repo.messages(roomId);
    } catch (_) {
      history = null;
    }
    if (!_alive(gen)) return;
    if (history == null) {
      var failed = false;
      for (final k in keys) {
        final i = _pendingAt(k);
        final e = i < 0 ? null : _entries[i];
        if (e is! MessageEntry || !e.viaSocket) continue;
        _markFailed(k);
        failed = true;
      }
      if (failed) _notice = ChatNotice(ChatNoticeKind.sendFailed);
      _emit();
      return;
    }
    _mergeHistory(history);
    _emit();
    await _resendViaRest(keys);
  }

  Future<void> _upload(
    PickedChatFile f, {
    required String caption,
    required String replyToId,
    SecureReply? quote,
  }) async {
    final gen = _gen;
    final key = _tmpKey();
    _entries.add(
      MessageEntry(
        key: key,
        message: SecureMessage(
          id: key,
          senderId: _me,
          content: caption,
          messageType: f.messageType,
          createdAt: DateTime.now().toUtc(),
          file: SecureFile.local(fileName: f.name, size: f.size),
          replyToId: replyToId,
          replyTo: quote,
        ),
        order: _order++,
        state: ChatSendState.pending,
        localFile: f,
      ),
    );
    _emit();
    try {
      final m = await _repo.upload(
        roomId,
        path: f.path,
        fileName: f.name,
        messageType: f.messageType,
        caption: caption,
        replyToId: replyToId,
      );
      if (!_alive(gen)) return;
      if (f.isVoice && m.id.isNotEmpty) _keepVoice(m.id, f);
      // Rasm telefondagi fayldan ko'rinishda qoladi (serverdan qayta yuklanmaydi, miltillamaydi).
      if (m.file?.isImage ?? false) ref.read(chatSentImagesProvider).put(roomId, m.id, f.path);
      _replaceEntry(key, m);
      _noteList(m);
      // Ovoz keshda — fayl darhol o'chadi; rasm/skan — xona yopilganda.
      if (f.temp && f.isVoice) {
        unawaited(_dropTemp(f));
      } else if (f.temp) {
        _sentTemps.add(f);
      }
    } catch (e) {
      if (!_alive(gen)) return;
      _markFailed(key);
      final blocked = e is ApiError ? e.contactBlocked : null;
      final refused = uploadRefusal(e, f.name);
      if (e is ApiError && e.isConflict) {
        _finished = true;
      } else if (blocked != null) {
        _notice = ChatNotice(ChatNoticeKind.contactBlocked, detail: blocked.filteredPreview);
      } else if (refused != null) {
        _notice = ChatNotice(ChatNoticeKind.attachRefused, upload: refused);
      } else if (!(e is ApiError && e.isAborted)) {
        _notice = ChatNotice(ChatNoticeKind.attachFailed);
      }
    }
    _emit();
  }

  /// Yuborilgan ovoz keshga: o'z xabarimni tinglaganda qayta yuklanmaydi.
  void _keepVoice(String messageId, PickedChatFile f) {
    try {
      final bytes = File(f.path).readAsBytesSync();
      ref
          .read(voiceClipCacheProvider)
          .put(
            chatVoiceKey(roomId, messageId),
            VoiceClip(bytes: bytes, hint: voiceHintOf(f.name), duration: f.duration),
          );
    } catch (_) {
      // Kesh shart emas: kerak bo'lsa serverdan yuklanadi.
    }
  }

  /// Vaqtinchalik pufakcha o'rniga server xabarini qo'yadi. Socket nusxasi
  /// avvalroq kelgan bo'lsa, vaqtinchalik pufakcha shunchaki olib tashlanadi.
  void _replaceEntry(String key, SecureMessage m) {
    _forgetEcho(key);
    final seenBefore = m.id.isNotEmpty && !_seen.add(m.id);
    if (seenBefore) _upgradePartial(m);
    final i = _entries.indexWhere((e) => e.key == key);
    if (i < 0) {
      if (!seenBefore && m.id.isNotEmpty) _entries.add(MessageEntry(key: m.id, message: m, order: _order++));
      return;
    }
    if (seenBefore) {
      _entries.removeAt(i);
      return;
    }
    final e = _entries[i];
    if (e is MessageEntry) _entries[i] = e.copyWith(message: m, state: ChatSendState.sent);
  }

  void _markFailed(String key) {
    _forgetEcho(key);
    final i = _entries.indexWhere((e) => e.key == key);
    if (i < 0) return;
    final e = _entries[i];
    if (e is MessageEntry) _entries[i] = e.copyWith(state: ChatSendState.failed);
  }

  /// Socket orqali ketgan, hali javobi yo'q xabarlar — "yuborilmadi".
  void _failPending(ChatNotice notice) {
    for (var i = 0; i < _entries.length; i++) {
      final e = _entries[i];
      if (e is MessageEntry && e.isPending && e.viaSocket) {
        _forgetEcho(e.key);
        _entries[i] = e.copyWith(state: ChatSendState.failed);
      }
    }
    _notice = notice;
    _emit();
  }

  /// Yangi xabarni qo'shadi; allaqachon bor bo'lsa false (qisqa nusxasi
  /// tasmada bo'lsa — to'liq nusxa bilan almashadi).
  bool _push(SecureMessage m) {
    if (m.id.isNotEmpty && !_seen.add(m.id)) {
      _upgradePartial(m);
      return false;
    }
    _entries.add(MessageEntry(key: m.id.isNotEmpty ? m.id : _tmpKey(), message: m, order: _order++));
    return true;
  }

  /// Kelgan xabar (xona socketi, tarix kelguncha eshitilganlar, user socket).
  /// true — tasmaga yangi qator tushdi yoki pufakcha "yuborildi" bo'ldi.
  bool _applyIncoming(SecureMessage m, {bool noteList = true}) {
    // Xabari keldi — u endi yozmayapti (Telegram'dagidek; `stop` kadri kechiksa ham).
    final typer = _typers.remove(m.senderId);
    typer?.timer.cancel();
    if (_me.isNotEmpty && m.senderId == _me) {
      // O'z xabarim qaytdi: "yuborilmoqda" pufakchasi o'rniga (aniq mos
      // matnli "yuborilmadi" pufakchasi ham — kechikib yetgan xabar).
      if (!_seen.add(m.id)) {
        _upgradePartial(m);
        return false;
      }
      final i = pendingIndexFor(_entries, m, includeFailed: true);
      final e = i >= 0 ? _entries[i] : null;
      if (e is MessageEntry) {
        _forgetEcho(e.key);
        _entries[i] = e.copyWith(message: m, state: ChatSendState.sent);
      } else {
        _entries.add(MessageEntry(key: m.id, message: m, order: _order++));
      }
      if (noteList) _noteList(m);
      return true;
    }
    final added = _push(m);
    if (added && noteList) _noteList(m);
    return added;
  }

  // ── Tahrirlash, o'chirish, reaksiyalar (MD 2026-11-26 §12–13) ──────────

  void _onUserChange(Map<String, dynamic> e) {
    final event = e['event'];
    if (event is! String) return;
    final data = dict(e['data']);
    final room = str(e['room_id'] ?? data['room_id']).trim();
    if (room != roomId) return;
    _onMessageChange(event, {...data, ...e});
  }

  /// Xabar o'zgarishi hodisasi (ikkala socketda ham keladi — id bo'yicha bir marta, takrori zararsiz).
  /// true — hodisa ko'rib chiqildi (oddiy yangi xabar emas).
  bool _onMessageChange(String event, Map<String, dynamic> frame) {
    final raw = frame['message'] is Map ? dict(frame['message']) : null;
    final id = str(frame['message_id'] ?? raw?['id']).trim();
    switch (event) {
      case 'secure_chat.message_edited' || 'secure_message.edited' || 'message_edited':
        if (raw != null) _replaceMessage(id, (_) => SecureMessage.fromJson(raw));
        return true;
      case 'secure_chat.message_deleted' || 'secure_message.deleted' || 'message_deleted':
        if (id.isEmpty) return true;
        if (str(frame['scope']) == 'me') {
          final i = _entries.indexWhere((e) => e is MessageEntry && e.message.id == id);
          if (i >= 0) {
            _entries.removeAt(i);
            _emit();
          }
        } else {
          _replaceMessage(id, (m) => m.copyWith(isDeleted: true, content: '', reactions: const []));
        }
        return true;
      case 'secure_chat.reaction_changed' || 'secure_message.reaction_changed' || 'reaction_changed':
        if (frame['refresh_required'] == true || raw == null) {
          // Boshqaning "mine" qiymati bizniki emas — tarix qayta o'qiladi.
          unawaited(_reloadHistory());
        } else {
          _replaceMessage(id, (m) => m.copyWith(reactions: SecureMessage.fromJson(raw).reactions));
        }
        return true;
    }
    return false;
  }

  void _replaceMessage(String id, SecureMessage Function(SecureMessage) update) {
    if (id.isEmpty) return;
    final i = _entries.indexWhere((e) => e is MessageEntry && e.message.id == id);
    if (i < 0) return;
    final e = _entries[i] as MessageEntry;
    _entries[i] = e.copyWith(message: update(e.message));
    _emit();
  }

  /// O'z matnli xabarini tahrirlash. Xato — chaqiruvchiga (sabab ko'rsatiladi).
  Future<void> editMessage(String id, String text) async {
    final m = await _repo.editMessage(roomId, id, text);
    if (!ref.mounted) return;
    _replaceMessage(id, (old) => m.id.isEmpty ? old.copyWith(content: text, editedAt: DateTime.now().toUtc()) : m);
  }

  /// O'chirish: [everyone] — hamma uchun (o'rnida "Xabar o'chirildi"), aks holda faqat menda (hamma
  /// qurilmalarimda). Eski backend (404/405) "faqat menda"ni telefonda bajaradi — true qaytadi (chaqiruvchi yashiradi).
  Future<bool> deleteMessage(String id, {required bool everyone}) async {
    try {
      await _repo.deleteMessage(roomId, id, everyone: everyone);
    } on ApiError catch (e) {
      if (!everyone && (e.status == 404 || e.status == 405)) return true;
      rethrow;
    }
    if (!ref.mounted) return false;
    if (everyone) {
      _replaceMessage(id, (m) => m.copyWith(isDeleted: true, content: '', reactions: const []));
    } else {
      final i = _entries.indexWhere((e) => e is MessageEntry && e.message.id == id);
      if (i >= 0) {
        _entries.removeAt(i);
        _emit();
      }
    }
    return false;
  }

  /// Reaksiya (bir xili qayta bosilsa — olib tashlanadi). Darhol ko'rinadi, xatoda qaytadi.
  Future<void> toggleReaction(String id, String emoji) async {
    final i = _entries.indexWhere((e) => e is MessageEntry && e.message.id == id);
    if (i < 0) return;
    final before = (_entries[i] as MessageEntry).message.reactions;
    final mine = before.any((r) => r.emoji == emoji && r.mine);
    final exists = before.any((r) => r.emoji == emoji);
    final fixed = <MessageReaction>[
      for (final r in before)
        if (r.emoji != emoji)
          r
        else if (mine)
          if (r.count > 1) MessageReaction(emoji: emoji, count: r.count - 1) else ...[]
        else
          MessageReaction(emoji: emoji, count: r.count + 1, mine: true),
      if (!exists) MessageReaction(emoji: emoji, count: 1, mine: true),
    ];
    _replaceMessage(id, (m) => m.copyWith(reactions: fixed));
    try {
      final server = await _repo.react(roomId, id, emoji, add: !mine);
      if (server != null && ref.mounted) _replaceMessage(id, (m) => m.copyWith(reactions: server));
    } catch (e) {
      if (ref.mounted) _replaceMessage(id, (m) => m.copyWith(reactions: before));
      rethrow;
    }
  }

  // ── User socket (`/ws/users/me`) ──────────────────────────────────

  /// User socketdagi `secure_chat.message_created` (shu xona): xona socketi
  /// qayta ulanayotganda yoki yarim uzilganda ham suhbatdosh xabari ekranga
  /// tushadi (web faqat ro'yxatni yangilaydi — bu mobil ishonchliligi uchun).
  /// Kadrdagi xabar qisqa bo'lishi mumkin (ro'yxat qatori kalitlari: matn,
  /// tur, vaqt — fayl, iqtibos va jo'natuvchi ma'lumotisiz), shuning uchun:
  /// - xona socketi ochiq bo'lsa — [userCopyGrace] kutiladi: to'liq nusxa
  ///   odatda shu orada undan keladi (bir xil id — bu nusxa tashlanadi);
  /// - kelmasa yoki socket ochiq emas — qisqa nusxa qo'shiladi va tarix
  ///   qayta o'qilib, to'liq nusxa uning o'rnini egallaydi (joyi o'zgarmaydi);
  /// - har xabar bir marta (id bo'yicha takrorlar tashlanadi).
  void _onUserMessage(Map<String, dynamic> e) {
    if (e['event'] != 'secure_chat.message_created') return;
    final ev = secureChatEventOf(e);
    final raw = ev.message;
    if (ev.roomId != roomId || raw == null) return;
    final m = SecureMessage.fromJson(raw);
    if (m.id.isEmpty || _seen.contains(m.id) || isSkippedMessage(m)) return;
    _held[m.id] = m;
    // Tarix hali kelmagan — build() uni tarix va xona socketidan keyin qo'shadi.
    if (!_loaded) return;
    final ws = _ws;
    if (ws != null && ws.isOpen) {
      final gen = _gen;
      final epoch = _epoch;
      _heldTimer ??= Timer(userCopyGrace, () {
        _heldTimer = null;
        if (!_alive(gen)) return;
        // Shu ulanish hamon "ochiq", lekin xabarni bermadi — shubhali.
        if (_flushHeld(suspect: epoch == _epoch && (_ws?.isOpen ?? false))) _emit();
      });
    } else if (_flushHeld()) {
      _emit();
    }
  }

  /// User socketda eshitilgan, hali tasmada yo'q xabarlar qisqa nusxa bo'lib
  /// qo'shiladi. [suspect] — xona socketi "ochiq", lekin xabarni bermadi:
  /// ulanish yarim uzilgan bo'lishi mumkin — qayta ulanadi (tarix ham o'shanda
  /// qayta o'qiladi). true — tasma o'zgardi (chaqiruvchi [_emit] qiladi).
  bool _flushHeld({bool suspect = false}) {
    if (!_loaded || _held.isEmpty) return false;
    final held = _held.values.toList();
    _held.clear();
    var added = false;
    for (final m in held) {
      if (_seen.contains(m.id) || !_applyIncoming(m, noteList: false)) continue;
      _partial.add(m.id);
      added = true;
      if (m.messageType == 'result' && _isOwnRecordResult(m)) _finished = true;
    }
    if (!added) return false;
    if (suspect) unawaited(_ws?.reconnectNow());
    _scheduleUpgrade();
    return true;
  }

  /// Qisqa nusxalar uchun tarix bir oz kutib qayta o'qiladi (qayta ulanish
  /// o'qib ulgurgan bo'lsa — so'rov yuborilmaydi).
  void _scheduleUpgrade() {
    _upgradeTimer?.cancel();
    final gen = _gen;
    _upgradeTimer = Timer(upgradeDelay, () {
      _upgradeTimer = null;
      if (_alive(gen) && _partial.isNotEmpty) unawaited(_reloadHistory());
    });
  }

  /// Qisqa nusxa o'rniga to'liq nusxa (kalit, joy va holat o'zgarmaydi).
  void _upgradePartial(SecureMessage full) {
    if (!_partial.remove(full.id)) return;
    final i = _entries.indexWhere((e) => e.key == full.id);
    final e = i < 0 ? null : _entries[i];
    if (e is MessageEntry) _entries[i] = e.copyWith(message: full, state: ChatSendState.sent);
  }

  /// Xonalar ro'yxati shu xonani tepaga chiqaradi va oxirgi xabarini yangilaydi.
  void _noteList(SecureMessage m) {
    if (m.id.isEmpty || !ref.mounted) return;
    final file = m.file;
    ref.read(chatRoomsProvider.notifier).noteRoomMessage(roomId, {
      'id': m.id,
      'sender_user_id': m.senderId,
      'sender_name': m.sender?.name ?? '',
      'message_type': m.messageType,
      'content': file != null && m.content.isEmpty ? file.fileName : m.content,
      'created_at': (m.createdAt ?? DateTime.now().toUtc()).toIso8601String(),
      'is_mine': _me.isNotEmpty && m.senderId == _me,
    });
  }

  void _onStatus(WsStatus s) {
    _conn = s;
    if (s == WsStatus.open) {
      _epoch++;
      unawaited(_checkCalls());
    }
    _emit();
  }

  void _onFrame(Map<String, dynamic> frame) {
    final event = frame['event'];
    if (event == 'chat.typing') {
      _onTyping(frame);
      return;
    }
    if (event is String && isChatCallEvent(event)) {
      _onCallEvent(event, frame);
      return;
    }
    if (event == 'error') {
      _onErrorFrame(frame);
      return;
    }
    if (event is String && _onMessageChange(event, frame)) return;
    // Xabar kadri: xabarning o'zi yoki `{message: {...}}`; `event` shart emas.
    final raw = frame['message'] is Map ? dict(frame['message']) : frame;
    final m = SecureMessage.fromJson(raw);
    if (m.id.isEmpty) return;
    // Advokat konsultatsiyani yakunladi: xonaga `result` xabari keladi
    // (`meta.urgent_advokat_request_id` — shu xonaning yozuvi). Mijoz buni
    // keyingi xabaridagi 409 dan emas, darhol biladi.
    if (m.messageType == 'result' && _isOwnRecordResult(m)) _finished = true;
    if (!_loaded) {
      _buffer.add(m);
      return;
    }
    _applyIncoming(m);
    _emit();
  }

  bool _isOwnRecordResult(SecureMessage m) {
    final recordId = str(m.meta['urgent_advokat_request_id']);
    if (recordId.isEmpty || !ref.mounted) return false;
    return ref.read(chatUrgentRecordsProvider).value?[roomId]?.id == recordId;
  }

  void _onErrorFrame(Map<String, dynamic> frame) {
    final code = intOf(frame['status_code']);
    final detail = frame['detail'] is String ? (frame['detail'] as String).trim() : '';
    if (code == 401) {
      unawaited(_onAuthExpired());
    } else if (code == 409) {
      // Chat yakunlangan va shunday qoladi.
      _finished = true;
      _failPending(ChatNotice(ChatNoticeKind.finished));
    } else {
      _failPending(ChatNotice(code == 403 ? ChatNoticeKind.forbidden : ChatNoticeKind.sendFailed, detail: detail));
    }
  }

  /// Socket 401: tokenni yangilab qayta ulanish, rad etilgan xabarlarni REST
  /// bilan saqlash (javob iqtibosi saqlanadi).
  Future<void> _onAuthExpired() async {
    if (_refreshingAuth) return;
    _refreshingAuth = true;
    final gen = _gen;
    String? fresh;
    try {
      fresh = await ref.read(chatSocketFactoryProvider).refreshToken();
    } catch (_) {
      fresh = null;
    }
    if (!_alive(gen)) return;
    _refreshingAuth = false;
    if (fresh == null) {
      _failPending(ChatNotice(ChatNoticeKind.sessionExpired));
      return;
    }
    unawaited(_ws?.reconnectNow());
    await _resendViaRest([
      for (final e in _entries)
        if (e is MessageEntry && e.isPending && e.viaSocket) e.key,
    ]);
  }

  Future<void> _reloadHistory() async {
    final gen = _gen;
    final List<SecureMessage> list;
    try {
      list = await _repo.messages(roomId);
    } catch (_) {
      // Keyingi qayta ulanishda yana urinadi.
      return;
    }
    if (!_alive(gen) || !_loaded) return;
    _mergeHistory(list);
    _emit();
  }

  /// Qayta o'qilgan tarix tasmaga qo'shiladi (id bo'yicha bir marta): o'z
  /// xabarim — aynan mos "yuborilmoqda" (yoki "yuborilmadi") pufakchasi
  /// o'rniga, socket nusxasi yo'qolgan bo'lsa ham qotib qolmasin; tasmadagi
  /// qisqa nusxa — to'liq nusxa bilan almashadi.
  void _mergeHistory(List<SecureMessage> list) {
    for (final m in list) {
      if (m.id.isEmpty) continue;
      if (_seen.contains(m.id)) {
        _upgradePartial(m);
        continue;
      }
      if (_me.isNotEmpty && m.senderId == _me) {
        final i = pendingIndexFor(_entries, m, exactOnly: true, includeFailed: true);
        final e = i >= 0 ? _entries[i] : null;
        if (e is MessageEntry) {
          _seen.add(m.id);
          _forgetEcho(e.key);
          _entries[i] = e.copyWith(message: m, state: ChatSendState.sent);
          continue;
        }
      }
      _push(m);
    }
  }

  /// Xonadagi qo'ng'iroqlar (`GET .../calls`, socket ochilganda va qo'ng'iroq
  /// tugaganda): tarixdagi qo'ng'iroqlar tasmaga karta bo'lib tushadi (ilova
  /// yopiq paytdagi javobsiz qo'ng'iroq ham), yaqinda kelgan qo'ng'iroq —
  /// kiruvchi karta.
  Future<void> _checkCalls() async {
    final gen = _gen;
    try {
      final calls = await _repo.calls(roomId);
      if (!_alive(gen)) return;
      for (final c in calls) {
        if (c.id.isEmpty) continue;
        if (c.answeredBy(_me)) _myCalls.add(c.id);
        _syncCallRows(_trackOf(c.id)..absorb(c, _me));
      }
      _reviewIncoming(calls, DateTime.now().toUtc());
      _emit();
    } on ApiError {
      // Qo'ng'iroqlar ro'yxati muhim emas: socket hodisasi baribir keladi.
    }
  }

  /// Ro'yxat bo'yicha kiruvchi karta: ko'rsatilgani ro'yxatda tugagan yoki
  /// javob berilgan bo'lsa — yopiladi; karta bo'sh bo'lsa — eng yangi
  /// jiringlayotgan qo'ng'iroq. Ro'yxatda hali yo'q (socketda endi kelgan)
  /// qo'ng'iroqning kartasi yopilmaydi.
  void _reviewIncoming(List<ChatCall> calls, DateTime now) {
    bool rings(ChatCall c) =>
        c.isFreshIncomingFor(_me, now) &&
        !_dismissedCalls.contains(c.id) &&
        !_myCalls.contains(c.id) &&
        !(_calls[c.id]?.over ?? false);
    final current = _incoming;
    if (current != null) {
      final row = calls.where((c) => c.id == current.id).firstOrNull;
      if (row == null || rings(row)) return;
      _setIncoming(null);
    }
    final fresh = calls.where(rings).toList()..sort((a, b) => (b.startedAt ?? now).compareTo(a.startedAt ?? now));
    if (fresh.isNotEmpty) _setIncoming(fresh.first, since: fresh.first.startedAt);
  }

  /// Xona socketidagi `call.*` hodisasi: qo'ng'iroq kartasi va kiruvchi karta.
  /// Kiruvchi karta yopiladi: qo'ng'iroq tugasa (`call.ended`, yakuniy holat)
  /// yoki men javob bersam — shu yoki boshqa qurilmada qo'shildim, rad etdim
  /// (`call.participant_joined` / `_updated` / `call.updated` dagi holatim).
  void _onCallEvent(String event, Map<String, dynamic> frame) {
    final callId = chatCallEventId(frame);
    if (callId.isEmpty) return;
    final now = DateTime.now().toUtc();
    final track = _trackOf(callId)..apply(event, frame, _me, now);
    final self = chatCallSelfStatus(event, frame, _me);
    if (ChatCall.answeredStatuses.contains(self)) _myCalls.add(callId);
    if (self.isNotEmpty && self != 'invited') _dismissedCalls.add(callId);
    if (track.over || _dismissedCalls.contains(callId) || _myCalls.contains(callId)) {
      if (_incoming?.id == callId) _setIncoming(null);
    }
    _syncCallRows(track);
    if (track.over) {
      _emit();
      // Kim qo'shilgani va vaqtlar — ro'yxatdan (javobsiz yoki davomiylik).
      if (event == 'call.ended') unawaited(_checkCalls());
      return;
    }
    final status = chatCallEventStatus(frame);
    if (event == 'call.created' && (status.isEmpty || ChatCall.liveStatuses.contains(status))) {
      _ringIfIncoming(track, status, dict(frame['call']), now);
    }
    _emit();
  }

  /// Boshqa ishtirokchi boshlagan yangi qo'ng'iroq — kiruvchi karta.
  /// Chaqiruvchisi noma'lum bo'lsa va o'zim hozir qo'ng'iroq boshlayotgan
  /// bo'lsam — bu o'zimniki (socket hodisasi `POST` javobidan oldin keladi).
  void _ringIfIncoming(ChatCallTrack track, String status, Map<String, dynamic> call, DateTime now) {
    final caller = track.callerId;
    if (caller == _me && caller.isNotEmpty) return;
    if (caller.isEmpty && _starting > 0) return;
    if (_dismissedCalls.contains(track.id) || _myCalls.contains(track.id)) return;
    _setIncoming(
      ChatCall(
        id: track.id,
        roomId: roomId,
        callerUserId: caller,
        callType: track.video ? 'video' : 'audio',
        status: status.isEmpty ? 'ringing' : status,
        startedAt: track.startedAt,
        raw: call,
      ),
      since: now,
    );
  }
}

/// Bitta qo'ng'iroq urinishi uchun xona qatori keshi ([ChatRoomController.startCall]):
/// `GET /secure-chats/{id}` ko'pi bilan bir marta so'raladi.
class _RoomRow {
  bool read = false;
  SecureRoom? room;
}
