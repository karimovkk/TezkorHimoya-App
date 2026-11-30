import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/calls/ringing_call.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/chat/chat_composer_draft.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_mini_player.dart';
import 'package:tezkor_himoya_app/core/widgets/image_editor/image_editor_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/transcript/call_transcript_screen.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';

import '../data/models/chat_call.dart';
import '../data/models/peer_presence.dart';
import '../data/models/secure_message.dart';
import '../data/models/secure_room.dart';
import '../logic/chat_access.dart';
import '../logic/chat_ai_suggestions.dart';
import '../logic/chat_entry.dart';
import '../logic/chat_notice.dart';
import '../logic/chat_order_lock_provider.dart';
import '../logic/chat_peer.dart';
import '../logic/chat_presence.dart';
import '../data/chat_repository.dart';
import '../logic/chat_local.dart';
import '../logic/chat_rooms_controller.dart';
import '../logic/chat_room_controller.dart';
import '../logic/chat_room_data.dart';
import '../logic/chat_room_info_provider.dart';
import '../logic/chat_room_record_provider.dart';
import '../logic/chat_shared.dart';
import '../logic/chat_text.dart';
import '../logic/chat_upload_rules.dart';
import '../logic/chat_urgent_records_controller.dart';
import '../logic/picked_chat_file.dart';
import '../logic/chat_voice_clip.dart';
import 'chat_peer_profile_screen.dart';
import 'widgets/chat_appear.dart';
import 'widgets/chat_attach_menu.dart';
import 'widgets/chat_call_banner.dart';
import 'widgets/chat_call_line.dart';
import 'widgets/chat_call_transcript_row.dart';
import 'widgets/chat_closed_banner.dart';
import 'widgets/chat_ai_suggestions_strip.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_contact_note.dart';
import 'widgets/chat_day_separator.dart';
import 'widgets/chat_down_button.dart';
import 'widgets/chat_jump.dart';
import 'widgets/chat_labels.dart';
import 'widgets/chat_context_menu.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_wallpaper.dart';
import 'widgets/chat_notice_line.dart';
import 'widgets/chat_notice_text.dart';
import 'widgets/chat_pending_files.dart';
import 'widgets/chat_record_strip.dart';
import 'widgets/chat_reply_strip.dart';
import 'widgets/chat_room_header.dart';
import 'widgets/chat_swipe_reply.dart';
import 'widgets/chat_room_menu.dart';
import 'widgets/chat_safety_notice.dart';

/// Maxfiy chat xonasi.
///
/// - Tarix, xona socketi va yuborish — [chatRoomProvider].
/// - Sarlavha va `read_only` — umumiy xonalar ro'yxatidan.
/// - Kontakt (telefon, havola, @username) yuborishdan oldin tekshiriladi va
///   ko'rsatishda `•••` bilan yashiriladi.
/// - Qo'ng'iroq: ruxsati borlar boshlaydi, boshqalar xonadagi qo'ng'iroqqa
///   qo'shiladi. Bildirishnomadan `?join=<callId>` bilan ochilsa, darhol qo'shiladi.
///   Kiruvchi qo'ng'iroq — tepada banner (qizil "Rad etish" backendga yoziladi,
///   yashil "Qabul qilish"); tasmada har qo'ng'iroq — bitta karta
///   ("Javobsiz qo'ng'iroq · 14:05 · Qayta qo'ng'iroq", "Audio qo'ng'iroq ·
///   12 daqiqa"); backend yozgan qo'ng'iroq havolasi — "Video qo'ng'iroq
///   boshlandi" qatori.
/// - Tezkor advokat xonasi: sarlavha ostida xizmat, ish raqami va holat;
///   advokat chatni xulosa bilan yakunlaydi; ish tugagach mijozga baholash
///   havolasi. Buyurtma xonasi buyurtma qulfiga bo'ysunadi.
/// - 📎 oynasi ([pickChatAttachments], Telegram'dagidek): galereya to'ri (birinchi
///   katak — Kamera, tanlanganlar raqamlanadi, «Yuborish · N» — darhol), pastda
///   Galereya · Fayl · Skaner (skaner bo'lsa) · Hujjat so'rash (faol advokat/yurist
///   buyurtma xonasida, mijozi ma'lum — [showDocRequestSheet]). Boshqa xonada,
///   mijozda va yopilgan chatda "Hujjat so'rash" yo'q.
/// - Matn bo'sh bo'lsa — mikrofon: ovozli xabar (javob iqtibosi bilan).
/// - Sarlavhada "⋮" ([ChatRoomMenuButton]): avtomatik o'chirish, chatni
///   o'chirish; advokat/yuristda boshida "TH AI'dan so'rash" (chat konteksti).
/// - Qo'ng'iroq tugmalari xonaga qarab ([chatRoomCanStartCallsProvider]): mijoz
///   — faqat o'z to'langan buyurtmasi xonasida; backend rad etgan xonada —
///   hech kimga (buyurtma sahifasida ham).
/// - Iqtibos bosilsa — asl xabarga; "Pastga" — "N ta yangi".
///
/// Tasma pastdan boshlanadi (eng yangisi pastda), boshida xavfsizlik
/// eslatmasi. Bir odamning ketma-ket xabarlari bir navbatga yopishadi; yangi
/// xabarlar yumshoq paydo bo'ladi (tarixdagilar — animatsiyasiz).
class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({super.key, required this.roomId});

  final String roomId;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _text = TextEditingController();
  final _files = <PickedChatFile>[];
  final _scroll = ScrollController();
  SecureMessage? _replyTo;

  /// Tahrirlanayotgan o'z xabarim (MD 2026-11-26 §12; yozish maydonida matni).
  SecureMessage? _editing;

  /// Tanlash rejimi (Telegram'dagidek): tanlangan xabarlar id'lari; bo'sh — rejim yo'q.
  final _picked = <String>{};
  bool _callBusy = false;
  bool _callRefused = false;
  bool _completeRefused = false;
  String? _joinCallId;
  bool _joinHandled = false;
  String? _blockedPreview;
  late final AppLifecycleListener _lifecycle;

  /// Ko'rsatilgan qatorlar: tarixdagilar va paydo bo'lib bo'lganlar qayta
  /// animatsiya qilinmaydi.
  final _seen = <String>{};
  bool _primed = false;

  /// Pastga qaytish tugmasi ko'rinadimi. Alohida bildirgich: chegaradan
  /// (400 pt) o'tilganda faqat tugma qayta quriladi — avval butun sahifa
  /// (sarlavha, yozish maydoni va ekrandagi hamma pufakcha) surish o'rtasida
  /// qayta qurilib, kadr tushib qolardi (2026-11-21, iPhone 11 Pro).
  final _away = ValueNotifier<bool>(false);

  /// Chat ichida qidirish (Telegram'dagidek): sarlavha o'rnida maydon, pastda "3 / 12" va ▲▼.
  bool _searching = false;
  final _searchText = TextEditingController();
  List<String> _hits = const [];
  int _hit = 0;
  Timer? _searchDebounce;

  String get _roomId => widget.roomId;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _text.addListener(_onComposing);
    // "Chiquvchi fayllar" qutisida fayl bo'lsa (skan yoki boshqa ilovadan, chat tanlab kelingan) — yuborishga tayyor.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // TH AI qoralamasi (masalan "Mijozga savollar") — yozish maydoniga, yuborilmaydi (MD 2026-11-26 §5).
      final draft = ref.read(chatComposerDraftProvider.notifier).take(_roomId);
      if (draft != null && _text.text.trim().isEmpty) {
        _text.text = draft;
        _text.selection = TextSelection.collapsed(offset: draft.length);
      }
      final out = ref.read(shareOutboxProvider.notifier).take();
      if (out == null || out.isEmpty) return;
      setState(() {
        _files.addAll([for (final f in out) PickedChatFile(path: f.path, name: f.name, size: f.size, temp: f.temp)]);
      });
    });
    // Faqat haqiqiy fon holatidan qaytganda (fayl tanlash oynasi kabi qisqa
    // `inactive` holat hisoblanmaydi): socket qayta ulanadi, tarix yangilanadi.
    var paused = false;
    _lifecycle = AppLifecycleListener(
      onPause: () => paused = true,
      onResume: () {
        if (!paused || !mounted) return;
        paused = false;
        if (ref.read(chatAllowedProvider)) ref.read(chatRoomProvider(_roomId).notifier).reconnectNow();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_joinCallId != null) return;
    try {
      final query = GoRouterState.of(context).uri.queryParameters;
      _joinCallId = query['join'] ?? '';
      // Bildirishnomadan (`transcription.*`, qo'ng'iroq yozuvi): chat ustida o'sha qo'ng'iroq matni.
      final transcriptCallId = (query['transcript'] ?? '').trim();
      if (transcriptCallId.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(openCallTranscript(context, roomId: _roomId, callId: transcriptCallId));
        });
      }
    } on GoError {
      _joinCallId = '';
    }
  }

  @override
  void dispose() {
    discardPickedChatFiles(_files);
    _lifecycle.dispose();
    _text.dispose();
    _scroll.dispose();
    _away.dispose();
    _searchText.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  ChatRoomController get _ctrl => ref.read(chatRoomProvider(_roomId).notifier);

  /// TH AI javob variantlari ochiqmi: tasdiqlangan, faol advokat/yurist (TH AI rad etmagan) va xabarlar ochiq.
  bool get _aiDraftsOpen => lawyerAiEntryOpen(ref) && ref.read(chatAllowedProvider);

  /// Variant tanlandi: yozish maydoniga (tahrirlab, o'zi yuboradi).
  void _pickDraft(String text) {
    ref.read(chatAiSuggestionsProvider(_roomId).notifier).close();
    setState(() {
      _editing = null;
      _text.text = text;
      _text.selection = TextSelection.collapsed(offset: text.length);
    });
  }

  /// "Yozmoqda…" (MD 2026-11-26 §8): matn bor — `start` (controller 4 s da bir marta yuboradi),
  /// bo'shadi — `stop`. Tahrirlashda yuborilmaydi.
  void _onComposing() {
    if (!mounted || !ref.read(chatAllowedProvider)) return;
    _ctrl.composing(_editing == null && _text.text.trim().isNotEmpty);
  }

  void _onScroll() => _away.value = _scroll.hasClients && _scroll.offset > 400;

  /// Eng yangi xabarlarga (tasma teskari: 0 — pastki chet).
  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _scroll.offset == 0) return;
      if (reduceMotionOf(context)) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
      }
    });
  }

  void _startSearch() {
    setState(() {
      _searching = true;
      _hits = const [];
      _hit = 0;
      _searchText.clear();
    });
  }

  void _endSearch() {
    _searchDebounce?.cancel();
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = false;
      _hits = const [];
      _hit = 0;
      _searchText.clear();
    });
  }

  /// Yozilgan so'z bo'yicha (250 ms kutib) — eng yangi topilgan xabarga o'tadi va yoritadi.
  void _onSearch(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || !_searching) return;
      final entries = ref.read(chatRoomProvider(_roomId)).value?.entries ?? const <ChatEntry>[];
      final hidden = ref.read(chatLocalProvider).hidden[_roomId] ?? const <String>{};
      final hits = chatSearchHits(entries, query, hidden: hidden);
      setState(() {
        _hits = hits;
        _hit = 0;
      });
      if (hits.isNotEmpty) unawaited(jumpToChatMessageIn(_scroll, context, roomId: _roomId, messageId: hits.first));
    });
  }

  /// [older] — tepaga (eskiroq xabar), aks holda pastga (yangiroq).
  void _stepSearch({required bool older}) {
    if (_hits.isEmpty) return;
    final next = (_hit + (older ? 1 : -1)).clamp(0, _hits.length - 1);
    if (next == _hit) return;
    setState(() => _hit = next);
    unawaited(jumpToChatMessageIn(_scroll, context, roomId: _roomId, messageId: _hits[next]));
  }

  /// Sarlavha bosildi — suhbatdosh profili; qaytgan amal shu yerda bajariladi.
  Future<void> _openProfile(ChatPeerProfileArgs args, String title) async {
    FocusScope.of(context).unfocus();
    final r = await ChatPeerProfileScreen.open(context, args);
    if (r == null || !mounted) return;
    switch (r.action) {
      case ChatProfileAction.audio:
        await _startCall(video: false, title: title);
      case ChatProfileAction.video:
        await _startCall(video: true, title: title);
      case ChatProfileAction.search:
        _startSearch();
      case ChatProfileAction.jump:
        await WidgetsBinding.instance.endOfFrame;
        if (mounted) await jumpToChatMessageIn(_scroll, context, roomId: _roomId, messageId: r.messageId);
    }
  }

  PreferredSizeWidget _searchAppBar(AppLocalizations l) {
    final cs = Theme.of(context).colorScheme;
    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 12,
      title: TextField(
        key: const ValueKey('chat-search-field'),
        controller: _searchText,
        autofocus: true,
        textInputAction: TextInputAction.search,
        onChanged: _onSearch,
        onSubmitted: (_) => _stepSearch(older: true),
        decoration: InputDecoration(
          hintText: l.chatSearchInChat,
          prefixIcon: const Icon(AppIcons.search, size: 20),
          isDense: true,
          filled: true,
          fillColor: cs.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
      actions: [
        TextButton(key: const ValueKey('chat-search-cancel'), onPressed: _endSearch, child: Text(l.commonCancel)),
        const SizedBox(width: 4),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (!ref.watch(chatAllowedProvider)) {
      return Scaffold(
        appBar: AppBar(title: Text(l.chatRoomTitle)),
        body: EmptyView(icon: AppIcons.duoLock, message: l.chatNotAvailable),
      );
    }
    final cs = Theme.of(context).colorScheme;
    final provider = chatRoomProvider(_roomId);
    final value = ref.watch(provider);
    ref.listen<ChatNotice?>(provider.select((v) => v.value?.notice), (_, n) {
      if (n != null) _onNotice(n);
    });
    // Yakunlandi (409, `result` xabari, o'zim yakunladim): yozuv qayta
    // o'qiladi — baholash oynasi shundan keyin ochiladi.
    ref.listen<bool>(provider.select((v) => v.value?.finished ?? false), (prev, next) {
      if (next && !(prev ?? false)) _refreshRecord();
    });
    final room = ref.watch(chatRoomInfoProvider(_roomId));
    // Reaksiyalar ro'yxati oldindan o'qiladi (menyu ochilganda tayyor bo'lsin).
    ref.watch(chatReactionsProvider);
    final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final isClient = ref.watch(sessionProvider.select((s) => s.isClient));
    final data = value.value;
    final peer = ChatPeer.of(room, me);
    // Tezkor advokat yozuvi: ro'yxatdagisi, aniqrog'i — o'zi (`GET .../{id}`).
    final listRecord = ref.watch(chatRoomRecordProvider(_roomId));
    final record = listRecord == null ? null : (ref.watch(chatRecordDetailProvider(listRecord.id)).value ?? listRecord);
    // Buyurtma qulfi faqat oddiy buyurtma xonasi uchun (jonli yangilanadi).
    final orderId = record == null ? (room?.orderId ?? '') : '';
    final lock = orderId.isEmpty ? null : ref.watch(chatOrderLockProvider((orderId: orderId, roomId: _roomId))).value;
    final service = record == null ? '' : chatServiceLabel(l, record);
    final roomTitle = room?.title;
    final title = peer.name.isNotEmpty
        ? peer.name
        : (service.isNotEmpty ? service : (roomTitle == null ? l.chatRoomTitle : serverText(context, roomTitle)));
    final people = (record?.participantCount ?? 0) > 0 ? record!.participantCount : (peer.group ? peer.count : 0);
    final groupRoom = peer.group || people > 2;
    final readOnly = room?.readOnly ?? false;
    // Web `finished`: 409/`result`/yakunlash, backend `read_only`, yozuvsiz
    // xonaning `completed`/`closed` holati, tugagan Tezkor advokat ishi yoki
    // yopilgan buyurtma.
    final finished =
        (data?.finished ?? false) ||
        readOnly ||
        (record == null && (room?.isClosedStatus ?? false)) ||
        (record?.isFinished ?? false) ||
        (lock?.chatReadOnly ?? false);
    final canCall =
        data != null &&
        !finished &&
        !_callRefused &&
        (lock?.callsAllowed ?? true) &&
        // Xonaga qarab: advokat/xodim — avvalgidek; mijoz — faqat o'z to'langan
        // buyurtmasi xonasida; backend rad etgan xonada — hech kimga.
        ref.watch(chatRoomCanStartCallsProvider((roomId: _roomId, orderId: orderId)));
    // Qo'ng'iroq belgilari mijoz–advokat chatida doim ko'rinadi va bosilganda doim qo'ng'iroq so'raladi
    // (2026-11-23, egasi: "chatning o'zida icon bo'lsin", ilova o'zi "faol buyurtma kerak" deb to'xtatmasin).
    // Ruxsat backendniki (MOBILE §6 — to'langan faol buyurtma xonasi): rad etsa, uning sababi ko'rsatiladi.
    final isSeller = ref.watch(sessionProvider.select((s) => s.isSeller));
    final showCalls = !canCall && data != null && !finished && !groupRoom && (isClient || isSeller);
    // Chatni faqat mijoz bo'lmagan ishtirokchi yakunlaydi (mijozga 403).
    final canComplete = data != null && record != null && !isClient && !finished && !_completeRefused;
    // Baholash — faqat shu ishning mijoziga va backend oynani ochiq desa.
    final canRate = finished && record != null && me.isNotEmpty && record.clientUserId == me && record.ratingOpen;
    // Kiruvchi qo'ng'iroq kartasi; o'sha qo'ng'iroqda allaqachon bo'lsam (boshqa
    // joydan qabul qildim, kapsula holatida), uni ilova bo'yi banner
    // jiringlatayotgan bo'lsa (javob bitta joyda — rad etish jiringlashni ham
    // to'xtatsin) yoki banner uni hal qilgan bo'lsa (rad etildi, javobsiz,
    // qabul qilib tugadi — karta qaytib chiqmasin) — chiqmaydi.
    final activeCallId = ref.watch(activeCallProvider.select((c) => c?.session.sessionId ?? ''));
    final ringingCallId = ref.watch(ringingCallIdProvider);
    final settledRings = ref.watch(settledRingsProvider);
    final pending = finished ? null : data?.incomingCall;
    final ChatCall? incoming =
        pending == null ||
            pending.id == activeCallId ||
            pending.id == ringingCallId ||
            settledRings.contains(pending.id)
        ? null
        : pending;
    final strip = ChatRecordStrip(
      service: service != title ? service : '',
      workId: record?.workId ?? '',
      status: record?.status ?? '',
      discussion: room?.isCancellationDiscussion ?? false,
    );
    final docAsk = data == null || finished ? null : _docAskTarget(room, me, peer);

    final joinId = _joinCallId ?? '';
    if (data != null && !_joinHandled && joinId.isNotEmpty) {
      _joinHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _join(joinId, title);
      });
    }
    // iOS "Harakatni kamaytirish" ham (faqat Android `disableAnimations` emas).
    final motion = motionDurationOf(context, const Duration(milliseconds: 240));
    final action = IconButton.styleFrom(foregroundColor: cs.primary);
    // Tor ekran (< 360 pt) yoki katta matn (×1,3 dan ortiq): sarlavhada faqat
    // "⋮" qoladi — qo'ng'iroqlar oynaning boshiga o'tadi, nom kesilmaydi.
    // "Chatni yakunlash" doim "⋮" ichida (sarlavhada 4 tugma nomni siqardi).
    final compact = MediaQuery.sizeOf(context).width < 360 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
    // Buyurtma ruxsat etgan turlar (`allowed_call_types`; bo'sh — ikkalasi).
    final callTypes = lock?.callTypes ?? const <String>[];
    final audioOk = callTypes.isEmpty || callTypes.contains(OrderCallFacts.audioKind);
    final videoOk = callTypes.isEmpty || callTypes.contains(OrderCallFacts.videoKind);
    // Suhbatdosh profili (sarlavha bosilsa, Telegram'dagidek): qo'ng'iroq turlari, buyurtma va havola shu yerdan.
    final one = !groupRoom && peer.others.isNotEmpty ? peer.others.first : null;
    final peerRole = (one?.role ?? peer.role).trim().toLowerCase();
    final callsHere = (canCall || showCalls) && !_callBusy;
    const lawyerRoles = {'advokat', 'advocate', 'advokat_tashkiloti', 'yurist', 'seller', 'lawyer'};
    final orderService = record != null ? service : (lock?.serviceTitle ?? '');
    final orderWork = record?.workId ?? lock?.workId ?? '';
    final lawyerId = (room?.sellerUserId ?? '').isNotEmpty ? room!.sellerUserId! : (one?.userId ?? '');
    final clientId =
        chatOrderClient(room, me)?.id ??
        ((room?.clientUserId ?? '').isNotEmpty ? room!.clientUserId! : (one?.userId ?? ''));
    final peerRoute = groupRoom
        ? ''
        : (isClient && lawyerRoles.contains(peerRole) && lawyerId.isNotEmpty)
        ? Routes.lawyer(lawyerId)
        : (isSeller && peerRole == 'client' && clientId.isNotEmpty)
        ? Routes.sellerClient(clientId)
        : '';
    final profileArgs = ChatPeerProfileArgs(
      roomId: _roomId,
      name: title,
      peerId: one?.userId ?? '',
      role: groupRoom ? '' : (one?.role ?? peer.role),
      group: groupRoom,
      people: people,
      members: peer.others,
      audio: callsHere && audioOk,
      video: callsHere && videoOk,
      finished: finished,
      orderLabel: [
        orderService,
        if (orderWork.isNotEmpty) '${l.chatProfileCase} #$orderWork',
      ].where((s) => s.isNotEmpty).join(' · '),
      orderIsRequest: record != null,
      orderRoute: record != null
          ? (isClient ? Routes.urgentRequest(record.id) : Routes.sellerUrgent(record.id))
          : (orderId.isEmpty ? '' : (isClient ? Routes.order(orderId) : Routes.sellerOrder(orderId))),
      peerRoute: peerRoute,
      peerRouteLabel: isClient ? l.chatProfileLawyerPage : l.chatProfileClientCard,
    );

    final pinnedId = ref.watch(chatLocalProvider.select((s) => s.pinnedMessages[_roomId])) ?? '';
    final hiddenIds = ref.watch(chatLocalProvider.select((s) => s.hidden[_roomId])) ?? const <String>{};
    SecureMessage? pinnedMessage;
    if (pinnedId.isNotEmpty && !hiddenIds.contains(pinnedId)) {
      for (final e in data?.entries ?? const <ChatEntry>[]) {
        if (e is MessageEntry && e.message.id == pinnedId) pinnedMessage = e.message;
      }
    }
    final selecting = _picked.isNotEmpty;

    return PopScope(
      canPop: !selecting && !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (selecting) {
          setState(_picked.clear);
        } else if (_searching) {
          _endSearch();
        }
      },
      child: Scaffold(
        appBar: selecting
            ? AppBar(
                automaticallyImplyLeading: false,
                leading: IconButton(
                  key: const ValueKey('chat-pick-close'),
                  tooltip: l.commonClose,
                  onPressed: () => setState(_picked.clear),
                  icon: const Icon(AppIcons.close),
                ),
                titleSpacing: 0,
                title: Text(l.chatSelectedMessages(_picked.length)),
                actions: [
                  IconButton(
                    key: const ValueKey('chat-pick-copy'),
                    tooltip: l.chatCopy,
                    style: action,
                    onPressed: _copyPicked,
                    icon: const Icon(AppIcons.copy),
                  ),
                  IconButton(
                    key: const ValueKey('chat-pick-forward'),
                    tooltip: l.chatMenuForward,
                    style: action,
                    onPressed: () => _forward(_messagesById(_picked)),
                    icon: const Icon(AppIcons.forward),
                  ),
                  IconButton(
                    key: const ValueKey('chat-pick-delete'),
                    tooltip: l.chatMenuDeleteForMe,
                    style: IconButton.styleFrom(foregroundColor: cs.error),
                    onPressed: _hidePicked,
                    icon: const Icon(AppIcons.delete),
                  ),
                  const SizedBox(width: 4),
                ],
              )
            : _searching
            ? _searchAppBar(l)
            : AppBar(
                titleSpacing: 0,
                title: ChatRoomHeader(
                  heroTag: ChatPeerProfileScreen.heroTag(_roomId),
                  onTap: data == null ? null : () => unawaited(_openProfile(profileArgs, title)),
                  tapLabel: l.chatProfileOpen,
                  title: title,
                  subtitle: _subtitle(
                    l,
                    data,
                    peer,
                    people,
                    groupRoom,
                    presence: groupRoom || peer.others.isEmpty
                        ? null
                        : ref.watch(chatPresenceProvider(_roomId).select((m) => m[peer.others.first.userId])),
                  ),
                  avatarName: peer.name,
                  group: groupRoom,
                  connecting: data != null && data.connection != WsStatus.open,
                ),
                actions: [
                  if ((canCall || showCalls) && _callBusy)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  else if ((canCall || showCalls) && !compact) ...[
                    if (audioOk)
                      IconButton(
                        tooltip: l.chatAudioCall,
                        style: action,
                        onPressed: () => _startCall(video: false, title: title),
                        icon: const Icon(AppIcons.call),
                      ),
                    if (videoOk)
                      IconButton(
                        tooltip: l.chatVideoCall,
                        style: action,
                        onPressed: () => _startCall(video: true, title: title),
                        icon: const Icon(AppIcons.video),
                      ),
                  ],
                  // "⋮": tor ekranda qo'ng'iroqlar, "Chatni yakunlash", advokat/yuristda
                  // "TH AI'dan so'rash" (chat konteksti bilan), so'ng avtomatik o'chirish
                  // va chatni o'chirish (403 — band yashiriladi).
                  ChatRoomMenuButton(
                    roomId: _roomId,
                    extra: [
                      if (data != null)
                        ChatRoomMenuItem(label: l.commonSearch, icon: AppIcons.search, onSelected: _startSearch),
                      if ((canCall || showCalls) && !_callBusy && compact) ...[
                        if (audioOk)
                          ChatRoomMenuItem(
                            label: l.chatAudioCall,
                            icon: AppIcons.call,
                            onSelected: () => _startCall(video: false, title: title),
                          ),
                        if (videoOk)
                          ChatRoomMenuItem(
                            label: l.chatVideoCall,
                            icon: AppIcons.video,
                            onSelected: () => _startCall(video: true, title: title),
                          ),
                      ],
                      if (canComplete)
                        ChatRoomMenuItem(
                          label: l.chatComplete,
                          icon: AppIcons.completed,
                          onSelected: () => _complete(record.id),
                        ),
                      if (_aiDraftsOpen && !finished)
                        ChatRoomMenuItem(
                          label: l.chatAiSuggest,
                          icon: AppIcons.sparkle,
                          onSelected: () => unawaited(ref.read(chatAiSuggestionsProvider(_roomId).notifier).request()),
                        ),
                      if (lawyerAiEntryOpen(ref))
                        ChatRoomMenuItem(
                          label: l.aiWorkAskAi,
                          icon: AppIcons.aiFill,
                          onSelected: () => openRoute(
                            context,
                            lawyerAiChatRoute(_roomId, title: _aiTitle(record?.workId ?? '', service, roomTitle)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 4),
                ],
              ),
        body: Column(
          children: [
            if (!strip.isEmpty) strip,
            // Qadalgan xabar (Telegram'dagidek): bosilsa — o'sha xabarga, × — olib tashlash.
            _ResizeIn(
              duration: motion,
              child: pinnedMessage == null
                  ? const SizedBox(width: double.infinity)
                  : _PinnedBar(
                      text: excerpt(chatMessageExcerpt(l, pinnedMessage), 120),
                      onTap: () => jumpToChatMessageIn(_scroll, context, roomId: _roomId, messageId: pinnedId),
                      onClose: () => ref.read(chatLocalProvider.notifier).pinMessage(_roomId, ''),
                    ),
            ),
            // Boshqa chatning eshitilayotgan ovozi (shu xonaniki pufakchada ko'rinadi).
            VoiceMiniPlayer(
              show: (id) => chatRoomOfVoice(id) != _roomId,
              onOpen: (id) {
                final room = chatRoomOfVoice(id);
                if (room.isEmpty) return;
                context.push(Routes.chatFor(seller: ref.read(sessionProvider).isSeller, roomId: room));
              },
            ),
            _ResizeIn(
              duration: motion,
              child: incoming == null
                  ? const SizedBox(width: double.infinity)
                  : ChatCallBanner(
                      name: _callerName(incoming, peer, title),
                      video: incoming.isVideo,
                      busy: _callBusy,
                      onAccept: () => _join(incoming.id, title),
                      onDecline: () => _ctrl.declineCall(incoming.id),
                    ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    // Telegram'dagidek naqshli fon (2026-11-26).
                    child: ChatWallpaper(
                      child: AnimatedSwitcher(
                        duration: motion,
                        child: _body(l, value, me, groupRoom, room, finished, title: title, canCall: canCall),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: 16,
                    bottom: 12,
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _away,
                      builder: (context, away, _) =>
                          ChatDownButton(roomId: _roomId, visible: away && data != null, onPressed: _toBottom),
                    ),
                  ),
                ],
              ),
            ),
            if (_searching)
              _ChatSearchNav(
                index: _hit,
                count: _hits.length,
                typed: _searchText.text.trim().length >= 2,
                onOlder: () => _stepSearch(older: true),
                onNewer: () => _stepSearch(older: false),
              )
            else if (data != null)
              finished
                  ? ChatClosedBanner(
                      readOnly: readOnly,
                      note: canRate ? l.chatRateLead : null,
                      action: canRate
                          ? FilledButton.icon(
                              style: AppButton.tonalStyle(context, minimumSize: const Size(0, 46)),
                              // So'rov sahifasidan kelingan bo'lsa — unga qaytadi (stek o'smasin).
                              onPressed: () => openRoute(context, Routes.urgentRequest(record.id)),
                              icon: const Icon(AppIcons.star, size: 20),
                              label: Text(l.chatRateWork),
                            )
                          : null,
                    )
                  : _composer(l, docAsk: docAsk),
          ],
        ),
      ),
    );
  }

  /// "+" oynasidagi "Mijozdan hujjat so'rash" kimdan ([chatOrderClient]):
  /// faol (tasdiqlangan) advokat/yurist, buyurtma xonasi va mijozi ma'lum,
  /// imkoniyat yoqilgan ([docRequestsEnabledProvider]) va backend
  /// "ishlamayapti" demagan (ro'yxat sessiyada o'qilgan bo'lsa; menyuning o'zi
  /// uni so'ramaydi). null — band chizilmaydi.
  ({String id, String name})? _docAskTarget(SecureRoom? room, String me, ChatPeer peer) {
    if (!ref.watch(sessionProvider.select((s) => s.isSeller && !s.sellerLimited))) return null;
    if (!ref.watch(docRequestsEnabledProvider)) return null;
    if (ref.watch(outgoingDocRequestsProvider.exists) &&
        (ref.watch(outgoingDocRequestsProvider).value?.unavailable ?? false)) {
      return null;
    }
    final client = chatOrderClient(room, me);
    if (client == null) return null;
    // Ismi ishtirokchilarda yo'q: ikki kishilik xonada suhbatdoshning o'zi mijoz.
    if (client.name.isEmpty && !peer.group && peer.name.isNotEmpty) return (id: client.id, name: peer.name);
    return client;
  }

  String _subtitle(
    AppLocalizations l,
    ChatRoomData? data,
    ChatPeer peer,
    int people,
    bool group, {
    PeerPresence? presence,
  }) {
    if (data == null) return '';
    switch (data.connection) {
      case WsStatus.open:
        break;
      case WsStatus.idle:
      case WsStatus.connecting:
        return l.chatConnecting;
      case WsStatus.closed:
        return l.chatReconnecting;
    }
    // Suhbatdosh yozmoqda (MD 2026-11-26 §8): guruhda — kim yozayotgani.
    if (data.typing.isNotEmpty) {
      final name = data.typing.first;
      return group && name.isNotEmpty ? l.chatTypingNamed(name) : l.chatTyping;
    }
    final who = group && people > 0
        ? l.chatParticipants(people)
        : (peer.role.isNotEmpty ? chatRoleLabel(l, peer.role) : '');
    // Onlayn holat (MD §9): faqat ikki kishilik xonada va backend ruxsat bergan bo'lsa.
    final seen = group ? '' : chatPresenceText(l, presence, now: DateTime.now());
    return [who, seen.isNotEmpty ? seen : l.chatSecured].where((s) => s.isNotEmpty).join(' · ');
  }

  Widget _body(
    AppLocalizations l,
    AsyncValue<ChatRoomData> value,
    String me,
    bool group,
    SecureRoom? room,
    bool finished, {
    required String title,
    required bool canCall,
  }) {
    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const _ThreadSkeleton(key: ValueKey('loading')),
      // 403: bu xona ko'ruvchiniki emas — bir marta aytiladi, qayta urinilmaydi.
      error: (e, _) => e is ApiError && e.isForbidden
          ? _Fill(
              key: const ValueKey('private'),
              child: EmptyView(icon: AppIcons.duoLock, message: l.chatPrivateRoom),
            )
          : _Fill(
              key: const ValueKey('error'),
              child: ErrorView(error: e, onRetry: () => ref.invalidate(chatRoomProvider(_roomId))),
            ),
      data: (d) => d.isEmpty
          ? _Fill(
              key: const ValueKey('empty'),
              child: EmptyView(
                icon: AppIcons.duoChats,
                title: l.chatEmptyTitle,
                message: l.chatEmptyText,
                action: const ChatSafetyNotice(),
              ),
            )
          : KeyedSubtree(
              key: const ValueKey('messages'),
              child: _messages(l, d, me, group || room == null, finished, title: title, canCall: canCall),
            ),
    );
  }

  Widget _messages(
    AppLocalizations l,
    ChatRoomData d,
    String me,
    bool nameBubbles,
    bool finished, {
    required String title,
    required bool canCall,
  }) {
    // Tarixdagi qatorlar animatsiyasiz; keyin kelganlari yumshoq chiqadi.
    if (!_primed) {
      _primed = true;
      _seen.addAll(d.entries.map((e) => e.key));
    }
    // Tugagan qo'ng'iroq — bitta karta: uning "boshlandi" qatori ko'rsatilmaydi.
    final endedCalls = {
      for (final e in d.entries)
        if (e is CallLineEntry && e.kind == CallLineKind.ended && e.callId.isNotEmpty) e.callId,
    };
    // Qatorlar (eski → yangi): boshida xavfsizlik eslatmasi, kun ajratgichlari.
    final rows = <Object>[const ChatSafetyNotice()];
    final byId = <String, SecureMessage>{};
    // "Faqat o'zimda" o'chirilgan xabarlar (shu telefonda).
    final hidden = ref.watch(chatLocalProvider.select((s) => s.hidden[_roomId])) ?? const <String>{};
    DateTime? lastDay;
    for (final e in d.entries) {
      if (e is CallLineEntry && e.kind == CallLineKind.started && endedCalls.contains(e.callId)) continue;
      if (e is MessageEntry && e.message.id.isNotEmpty && hidden.contains(e.message.id)) continue;
      if (e is MessageEntry) byId[e.message.id] = e.message;
      final local = e.at.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (day != lastDay) {
        rows.add(day);
        lastDay = day;
      }
      rows.add(e);
    }
    // Ro'yxat teskari (0 — eng yangisi): kalit → indeks, yangi xabar kelganda
    // pufakchalar holati (fayl yuklanishi va h.k.) saqlanadi.
    final indexOf = <Key, int>{};
    for (var i = 0; i < rows.length; i++) {
      indexOf[_rowKey(rows[i])] = rows.length - 1 - i;
    }
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      itemCount: rows.length,
      findChildIndexCallback: (key) => indexOf[key],
      itemBuilder: (context, index) {
        final i = rows.length - 1 - index;
        final row = rows[i];
        final key = _rowKey(row);
        if (row is ChatSafetyNotice) return KeyedSubtree(key: key, child: row);
        if (row is DateTime) {
          return ChatDaySeparator(
            key: key,
            label: chatDayLabel(l, row, lang: Localizations.localeOf(context).languageCode),
          );
        }
        final entry = row as ChatEntry;
        final mine = switch (entry) {
          final MessageEntry e => me.isNotEmpty && e.message.senderId == me,
          final CallLineEntry e => e.outgoing,
        };
        final fresh = _seen.add(entry.key) && (entry is! MessageEntry || entry.isLocal || !mine);
        return ChatAppear(
          key: key,
          animate: fresh,
          alignment: mine ? Alignment.bottomRight : Alignment.bottomLeft,
          child: switch (entry) {
            final CallLineEntry e => ChatCallLine(
              entry: e,
              // Tugagan qo'ng'iroq — qayta qo'ng'iroq (huquq bo'lsa, chat ochiq).
              onCallBack: e.kind == CallLineKind.ended && canCall
                  ? () => _startCall(video: e.video, title: title)
                  : null,
              // Davom etayotgani — qo'shilish (yoki ochiq qo'ng'iroq ekraniga qaytish).
              onJoin: e.kind == CallLineKind.started && !finished && e.callId.isNotEmpty
                  ? () => _join(e.callId, title)
                  : null,
              // Tezkor Himoya'dagi to'xtagan yozuv — advokatga "Qo'ng'iroq matni".
              footer: ChatCallTranscriptRow.forLine(
                ref,
                roomId: _roomId,
                entry: e,
                subtitle: '${e.video ? l.chatVideoCall : l.chatAudioCall} · ${formatDateTime(e.at)}',
              ),
            ),
            final MessageEntry e => _bubble(
              l,
              e,
              i > 0 ? rows[i - 1] : null,
              byId,
              me,
              nameBubbles,
              finished,
              next: i + 1 < rows.length ? rows[i + 1] : null,
            ),
          },
        );
      },
    );
  }

  static Key _rowKey(Object row) => switch (row) {
    ChatSafetyNotice() => const ValueKey('safety'),
    final DateTime day => ValueKey('day-${day.millisecondsSinceEpoch}'),
    final ChatEntry e => ValueKey(e.key),
    _ => ValueKey(row),
  };

  Widget _bubble(
    AppLocalizations l,
    MessageEntry e,
    Object? prev,
    Map<String, SecureMessage> byId,
    String me,
    bool nameBubbles,
    bool finished, {
    Object? next,
  }) {
    final m = e.message;
    if (noticeMessageTypes.contains(m.messageType)) {
      // Backend yozgan qo'ng'iroq havolasi — xom havola emas: faqat havola
      // bo'lsa — "Video qo'ng'iroq boshlandi" qatori, matn ichida — shu yozuv.
      if (isCallLinkOnly(m.content)) return ChatCallLine.link(at: m.createdAt ?? e.at);
      return ChatNoticeLine(message: hasCallLink(m.content) ? _withCallLabel(m, l.chatCallStarted) : m);
    }
    final mine = me.isNotEmpty && m.senderId == me;
    // Bir odamning 5 daqiqa ichidagi ketma-ket xabarlari — bitta navbat.
    final joins =
        prev is MessageEntry &&
        prev.message.senderId == m.senderId &&
        !noticeMessageTypes.contains(prev.message.messageType) &&
        e.at.difference(prev.at).inMinutes < 5;
    // Navbatning oxirgi xabari — Telegram'dagidek "dum" bilan.
    final joinsNext =
        next is MessageEntry &&
        next.message.senderId == m.senderId &&
        !noticeMessageTypes.contains(next.message.messageType) &&
        next.at.difference(e.at).inMinutes < 5;
    final quote = m.replyTo ?? (m.replyToId.isNotEmpty ? byId[m.replyToId]?.asReply() : null);
    final sender = m.sender;
    String? senderLabel;
    if (!mine && !joins && nameBubbles && sender != null) {
      senderLabel = [
        chatSenderName(l, sender.name),
        if (sender.role.isNotEmpty) chatRoleLabel(l, sender.role),
      ].join(' · ');
    }
    Widget bubble({bool interactive = true}) => ChatMessageBubble(
      roomId: _roomId,
      entry: e,
      mine: mine,
      joinsPrev: joins,
      tail: !joinsNext,
      senderLabel: senderLabel,
      quoteName: quote == null ? null : chatSenderName(l, quote.sender?.name),
      quoteText: quote == null ? null : excerpt(chatReplyExcerpt(l, quote, byId[quote.id]), 120),
      onLongPress: interactive ? () => _actions(e, finished, mine: mine, preview: bubble(interactive: false)) : null,
      onReact: interactive && !finished && m.id.isNotEmpty ? (emoji) => _react(m.id, emoji) : null,
      onRetry: interactive && e.isFailed && !finished ? () => _ctrl.retry(e.key) : null,
      onDiscard: interactive && e.isFailed ? () => _ctrl.discard(e.key) : null,
    );
    final canReply = !finished && !e.isLocal && !e.isPending && !e.isFailed && m.id.isNotEmpty;
    // Telegram'dagidek: chapga surib javob berish; bosib turish — ko'tarilgan pufakcha va menyu.
    final keyed = KeyedSubtree(key: _bubbleKeys.putIfAbsent(e.key, GlobalKey.new), child: bubble());
    if (_picked.isNotEmpty) {
      // Tanlash rejimi: bosish — tanlash/olish; chapda doira, tanlangani ko'k fon bilan.
      final selectable = !e.isLocal && !e.isPending && m.id.isNotEmpty;
      final on = _picked.contains(m.id);
      final cs = Theme.of(context).colorScheme;
      return GestureDetector(
        key: ValueKey('chat-pick-${m.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: selectable ? () => setState(() => on ? _picked.remove(m.id) : _picked.add(m.id)) : null,
        child: AnimatedContainer(
          duration: motionDurationOf(context, const Duration(milliseconds: 180)),
          color: on ? cs.primary.withValues(alpha: 0.12) : Colors.transparent,
          child: Row(
            children: [
              AnimatedOpacity(
                duration: motionDurationOf(context, const Duration(milliseconds: 180)),
                opacity: selectable ? 1 : 0,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: AnimatedContainer(
                    duration: motionDurationOf(context, const Duration(milliseconds: 180)),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? cs.primary : Colors.transparent,
                      border: Border.all(color: on ? cs.primary : cs.outline, width: 1.6),
                    ),
                    child: on ? Icon(AppIcons.check, size: 14, color: cs.onPrimary) : null,
                  ),
                ),
              ),
              Expanded(child: IgnorePointer(child: keyed)),
            ],
          ),
        ),
      );
    }
    return ChatSwipeReply(onReply: canReply ? () => setState(() => _replyTo = m) : null, child: keyed);
  }

  Future<void> _react(String id, String emoji) async {
    try {
      await _ctrl.toggleReaction(id, emoji);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  // ── Tanlash, qadash, boshqa chatga yuborish ───────────────────────

  /// Tanlangan (yoki bitta) xabarlar, tasma tartibida.
  List<SecureMessage> _messagesById(Set<String> ids) {
    final d = ref.read(chatRoomProvider(_roomId)).value;
    if (d == null) return const [];
    return [
      for (final e in d.entries)
        if (e is MessageEntry && ids.contains(e.message.id)) e.message,
    ];
  }

  static String _textOf(SecureMessage m) {
    final body = bodyTextOf(m);
    return body == metadataOnly ? '' : body.trim();
  }

  Future<void> _copyPicked() async {
    final l = AppLocalizations.of(context);
    final text = _messagesById(_picked).map(_textOf).where((t) => t.isNotEmpty).join('\n\n');
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: maskContacts(text)));
    if (!mounted) return;
    setState(_picked.clear);
    showSnack(context, l.chatCopied);
  }

  Future<void> _hidePicked() async {
    final list = _messagesById(_picked);
    setState(_picked.clear);
    await _deleteMessages(list);
  }

  /// O'chirish (MD 2026-11-26 §12): hammasi o'zimniki va 48 soat ichida bo'lsa — "Hamma uchun" ham taklif
  /// qilinadi; "Faqat o'zimda" — hamma qurilmalarimda (eski backendda — shu telefonda).
  Future<void> _deleteMessages(List<SecureMessage> list) async {
    final l = AppLocalizations.of(context);
    if (list.isEmpty) return;
    final everyoneOk = list.every((m) => m.canDeleteForEveryone);
    final choice = await showSelectSheet<String>(
      context,
      title: list.length == 1 ? l.chatDeleteMineTitle : l.chatDeleteMineTitleMany(list.length),
      options: [
        SelectOption(value: 'me', label: l.chatDeleteForMe, icon: AppIcons.delete),
        if (everyoneOk)
          SelectOption(value: 'everyone', label: l.chatDeleteForEveryone, icon: AppIcons.deleteFill, destructive: true),
      ],
    );
    if (choice == null || !mounted) return;
    final everyone = choice == 'everyone';
    final local = <String>[];
    try {
      for (final m in list) {
        if (await _ctrl.deleteMessage(m.id, everyone: everyone)) local.add(m.id);
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, e, codes: {'message_delete_forbidden': l.chatDeleteFailed});
      return;
    }
    // Eski backend: "faqat o'zimda" shu telefonda.
    if (local.isNotEmpty) ref.read(chatLocalProvider.notifier).hideMessages(_roomId, local);
    if (!mounted) return;
    if (list.any((m) => m.id == _replyTo?.id)) setState(() => _replyTo = null);
    showSnack(context, l.chatMessageDeleted);
  }

  /// Matnli xabar(lar)ni boshqa chatga yuborish: chat tanlanadi (qidiruv bilan), matn o'sha
  /// chatga oddiy xabar bo'lib ketadi (kontakt tekshiruvi o'sha). Fayllar yuborilmaydi.
  Future<void> _forward(List<SecureMessage> messages) async {
    final l = AppLocalizations.of(context);
    final texts = messages.map(_textOf).where((t) => t.isNotEmpty).toList();
    if (texts.isEmpty) {
      showSnack(context, l.chatForwardNone);
      return;
    }
    final me = ref.read(sessionProvider).user?.id ?? '';
    final rooms = (ref.read(chatRoomsProvider).value ?? const <SecureRoom>[])
        .where((r) => r.id != _roomId && !r.readOnly && !r.isClosedStatus)
        .toList();
    if (rooms.isEmpty) {
      showSnack(context, l.chatForwardNoRooms);
      return;
    }
    final target = await showSelectSheet<String>(
      context,
      title: l.chatForwardTitle,
      options: [
        for (final (i, r) in rooms.indexed)
          SelectOption(
            value: r.id,
            label: () {
              final p = ChatPeer.of(r, me);
              return p.name.isNotEmpty
                  ? p.name
                  : (r.title == null ? l.chatRoomFallback(i + 1) : serverText(context, r.title));
            }(),
            icon: AppIcons.chatFill,
          ),
      ],
    );
    if (target == null || !mounted) return;
    setState(_picked.clear);
    final repo = ref.read(chatRepositoryProvider);
    try {
      for (final t in texts) {
        await repo.sendText(target, t);
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
      return;
    }
    if (!mounted) return;
    final seller = ref.read(sessionProvider).isSeller;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l.chatForwarded),
          action: SnackBarAction(
            label: l.chatForwardOpen,
            onPressed: () => context.push(Routes.chatFor(seller: seller, roomId: target)),
          ),
        ),
      );
  }

  /// Rasmni yuborishdan oldin tahrirlash: natija — yangi vaqtinchalik JPEG, eski nusxa (ilovaniki
  /// bo'lsa) o'chiriladi.
  Future<void> _editImage(PickedChatFile f) async {
    final out = await openImageEditor(context, f.path);
    if (out == null || !mounted) return;
    final i = _files.indexOf(f);
    if (i < 0) {
      unawaited(out.delete().then((_) {}, onError: (Object _) {}));
      return;
    }
    final dot = f.name.lastIndexOf('.');
    final base = dot <= 0 ? f.name : f.name.substring(0, dot);
    final edited = PickedChatFile(path: out.path, name: '$base.jpg', size: await out.length(), temp: true);
    if (!mounted) return;
    if (f.temp) discardPickedChatFiles([f]);
    setState(() => _files[i] = edited);
  }

  /// Bosib turish menyusi uchun pufakcha kalitlari.
  final _bubbleKeys = <String, GlobalKey>{};

  Widget _composer(AppLocalizations l, {({String id, String name})? docAsk}) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final reply = _replyTo;
    final blocked = _blockedPreview;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MotionSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (blocked != null)
                    ChatContactNote(preview: blocked, onClose: () => setState(() => _blockedPreview = null)),
                  if (_editing case final ed?)
                    ChatReplyStrip(
                      key: const ValueKey('chat-edit-strip'),
                      title: l.chatEditing,
                      text: excerpt(chatMessageExcerpt(l, ed), 140),
                      onCancel: () => setState(() {
                        _editing = null;
                        _text.clear();
                      }),
                    )
                  else if (reply != null)
                    ChatReplyStrip(
                      title: l.chatReplyingTo(chatSenderName(l, reply.sender?.name)),
                      text: excerpt(chatMessageExcerpt(l, reply), 140),
                      onCancel: () => setState(() => _replyTo = null),
                      onTap: reply.id.isEmpty
                          ? null
                          : () => jumpToChatMessageIn(_scroll, context, roomId: _roomId, messageId: reply.id),
                    ),
                  if (ref.watch(chatAiSuggestionsProvider(_roomId)) case final ai when ai.open)
                    ChatAiSuggestionsStrip(
                      state: ai,
                      onPick: _pickDraft,
                      onRetry: () => unawaited(ref.read(chatAiSuggestionsProvider(_roomId).notifier).retry()),
                      onClose: () => ref.read(chatAiSuggestionsProvider(_roomId).notifier).close(),
                    ),
                  if (_files.isNotEmpty)
                    ChatPendingFiles(
                      files: _files,
                      onEdit: _editImage,
                      onRemove: (f) {
                        discardPickedChatFiles([f]);
                        setState(() => _files.remove(f));
                      },
                      onClear: () {
                        discardPickedChatFiles(_files);
                        setState(_files.clear);
                      },
                    ),
                ],
              ),
            ),
            ChatComposer(
              controller: _text,
              hint: _files.isEmpty ? l.chatPlaceholder : l.chatCaptionHint,
              hasFiles: _files.isNotEmpty,
              onAttach: () => _attach(docAsk),
              onSend: _send,
              onVoiceNote: _sendVoice,
            ),
          ],
        ),
      ),
    );
  }

  // ── Amallar ───────────────────────────────────────────────────────

  /// Ovozli xabar (yozish panelidan): javob iqtibosi bilan yuboriladi, iqtibos tozalanadi.
  void _sendVoice(VoiceNoteFile note) {
    final reply = _replyTo;
    setState(() => _replyTo = null);
    _toBottom();
    unawaited(_ctrl.sendVoice(note, replyTo: reply));
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final editing = _editing;
    if (editing != null) {
      final text = _text.text.trim();
      if (text.isEmpty) return;
      if (chatContacts(text).isNotEmpty) {
        showSnack(context, l.commonContactBlocked);
        return;
      }
      try {
        await _ctrl.editMessage(editing.id, text);
        if (!mounted) return;
        setState(() {
          _editing = null;
          _text.clear();
        });
      } catch (e) {
        if (mounted) showErrorSnack(context, e, codes: {'message_edit_forbidden': l.chatEditFailed});
      }
      return;
    }
    final reply = _replyTo;
    if (_files.isNotEmpty) {
      final caption = _text.text;
      // Izohdagi kontakt: hech narsa yuborilmaydi, fayllar va matn qoladi.
      if (chatContacts(caption).isNotEmpty) {
        showSnack(context, l.commonContactBlocked);
        return;
      }
      final files = List<PickedChatFile>.of(_files);
      setState(() {
        _files.clear();
        _text.clear();
        _replyTo = null;
        _blockedPreview = null;
      });
      _toBottom();
      await _ctrl.sendFiles(files, caption: caption, replyTo: reply);
      return;
    }
    switch (_ctrl.sendText(_text.text, replyTo: reply)) {
      case ChatSendResult.sent:
        setState(() {
          _text.clear();
          _replyTo = null;
          _blockedPreview = null;
        });
        _toBottom();
      case ChatSendResult.contactBlocked:
        // Matn maydonda qoladi — tahrirlab qayta yuborish mumkin.
        showSnack(context, l.commonContactBlocked);
      case ChatSendResult.empty:
      case ChatSendResult.closed:
        break;
    }
  }

  /// 📎 oynasi — Telegram'dagidek ([pickChatAttachments]: galereya to'ri, pastda Galereya · Fayl · Skaner ·
  /// Hujjat so'rash). [docAsk] — buyurtma xonasining mijozi ([_docAskTarget]): bo'lsa, "Hujjat so'rash" ham.
  /// Galereyadan «Yuborish · N» — darhol yuboriladi (maydondagi matn izoh bo'ladi, Telegram'dagidek);
  /// kamera, skan va fayl — navbatga (izoh yozib yuborish mumkin).
  Future<void> _attach(({String id, String name})? docAsk) async {
    final picked = await pickChatAttachments(context, ref, docAsk: docAsk);
    if (!mounted || picked.files.isEmpty) return;
    setState(() {
      _files.addAll(picked.files);
      if (_files.length > maxTrayFiles) {
        discardPickedChatFiles(_files.sublist(maxTrayFiles));
        _files.removeRange(maxTrayFiles, _files.length);
      }
    });
    if (picked.send && _editing == null) await _send();
  }

  Future<void> _actions(MessageEntry e, bool finished, {required bool mine, required Widget preview}) async {
    final l = AppLocalizations.of(context);
    final m = e.message;
    // Iqtibos server id'sini talab qiladi; yakunlangan chatga javob yo'q.
    final canReply = !finished && !e.isLocal && !e.isPending && !e.isFailed && m.id.isNotEmpty;
    final body = bodyTextOf(m);
    final canCopy = body.isNotEmpty && body != metadataOnly;
    final canHide = !e.isLocal && !e.isPending && m.id.isNotEmpty && !m.isDeleted;
    final canEdit = !finished && mine && m.canEdit && m.messageType == 'text' && canCopy && !m.isDeleted;
    final reactions = finished || !canHide ? const <String>[] : (ref.read(chatReactionsProvider).value ?? const []);
    if (!canReply && !canCopy && !canHide) return;
    final aiDrafts = !finished && _aiDraftsOpen;
    final key = _bubbleKeys[e.key];
    if (key == null) return;
    final pinned = ref.read(chatLocalProvider).pinnedMessages[_roomId] == m.id;
    // Telegram'dagidek: pufakcha ko'tariladi, orqa fon xiralashadi, ostida menyu.
    final action = await showChatContextMenu<String>(
      context,
      anchor: key,
      preview: Material(type: MaterialType.transparency, child: preview),
      alignEnd: mine,
      // Telegram'dagidek: menyu tepasida reaksiyalar (MD §13).
      header: reactions.isEmpty
          ? null
          : _ReactionBar(
              emojis: reactions,
              chosen: {
                for (final r in m.reactions)
                  if (r.mine) r.emoji,
              },
            ),
      actions: [
        if (canReply) ChatMenuAction(value: 'reply', label: l.chatReply, icon: AppIcons.reply),
        // TH AI javob variantlari (MD 2026-11-26 §4): suhbatdoshning xabariga, tasdiqlangan advokat/yuristda.
        if (aiDrafts && !mine && canHide) ChatMenuAction(value: 'ai', label: l.chatAiSuggest, icon: AppIcons.sparkle),
        if (canCopy) ChatMenuAction(value: 'copy', label: l.chatCopy, icon: AppIcons.copy),
        if (canEdit) ChatMenuAction(value: 'edit', label: l.chatMenuEdit, icon: AppIcons.edit),
        if (canCopy && canHide) ChatMenuAction(value: 'forward', label: l.chatMenuForward, icon: AppIcons.forward),
        if (canHide)
          ChatMenuAction(
            value: 'pin',
            label: pinned ? l.chatMenuUnpinMessage : l.chatMenuPinMessage,
            icon: pinned ? AppIcons.pushPinSlash : AppIcons.pushPin,
          ),
        if (canHide) ChatMenuAction(value: 'select', label: l.chatMenuSelect, icon: AppIcons.success),
        if (canHide && !finished)
          ChatMenuAction(value: 'hide', label: l.chatMenuDelete2, icon: AppIcons.delete, danger: true),
      ],
    );
    if (!mounted) return;
    if (action != null && action.startsWith('react:')) {
      try {
        await _ctrl.toggleReaction(m.id, action.substring(6));
      } catch (err) {
        if (mounted) showErrorSnack(context, err);
      }
      return;
    }
    switch (action) {
      case 'edit':
        setState(() {
          _editing = m;
          _replyTo = null;
          _text.text = bodyTextOf(m);
          _text.selection = TextSelection.collapsed(offset: _text.text.length);
        });
      case 'reply':
        setState(() => _replyTo = m);
      case 'ai':
        setState(() => _replyTo = m);
        unawaited(ref.read(chatAiSuggestionsProvider(_roomId).notifier).request(messageId: m.id));
      case 'copy':
        // Nusxada ham kontaktlar yashirin qoladi.
        await Clipboard.setData(ClipboardData(text: maskContacts(body)));
        if (mounted) showSnack(context, l.chatCopied);
      case 'forward':
        await _forward([m]);
      case 'pin':
        ref.read(chatLocalProvider.notifier).pinMessage(_roomId, pinned ? '' : m.id);
        HapticFeedback.selectionClick();
      case 'select':
        setState(() => _picked.add(m.id));
      case 'hide':
        await _deleteMessages([m]);
    }
  }

  /// Ish tugagani bilindi: yozuv (holat, baholash oynasi) va ro'yxat yangilanadi.
  void _refreshRecord() {
    final r = ref.read(chatRoomRecordProvider(_roomId));
    if (r == null) return;
    ref.invalidate(chatRecordDetailProvider(r.id));
    unawaited(ref.read(chatUrgentRecordsProvider.notifier).reload());
  }

  /// Tezkor advokat chatini yakunlash: xulosa (ixtiyoriy) pastki oynada —
  /// advokatning Tezkor so'rov sahifasidagi bilan bitta oyna ([showReasonSheet];
  /// Material dialog emas). 403 — bu hisob yakunlay olmaydi: oyna yopiladi,
  /// amal ekrandan olinadi va qisqa xabar; 422 `summary` — maydon ostida;
  /// boshqa xato — oynada (qayta urinish mumkin, yozilgan xulosa qoladi).
  Future<void> _complete(String recordId) async {
    final l = AppLocalizations.of(context);
    var refused = false;
    final done = await showReasonSheet(
      context,
      icon: AppIcons.duoChatText,
      title: l.chatComplete,
      lead: l.chatCompleteConfirm,
      label: l.chatCompleteSummary,
      hint: l.chatCompleteSummaryHint,
      helper: l.chatCompleteSummaryHelp,
      maxLength: 2000,
      confirmLabel: l.chatCompleteSubmit,
      busyLabel: l.chatCompleteBusy,
      keepLabel: l.commonBack,
      textErrorKeys: const ['summary'],
      submit: (_, summary) => _ctrl.completeUrgentChat(recordId, summary),
      onError: (e) {
        if (e is ApiError && e.isForbidden) {
          refused = true;
          return true;
        }
        return false;
      },
    );
    if (!mounted) return;
    if (refused) {
      setState(() => _completeRefused = true);
      showSnack(context, l.chatCompleteFailed);
    } else if (done == true) {
      showSnack(context, l.chatCompletedOk);
    }
  }

  void _onNotice(ChatNotice n) {
    final l = AppLocalizations.of(context);
    if (n.kind == ChatNoticeKind.contactBlocked) setState(() => _blockedPreview = n.detail);
    showSnack(context, chatNoticeText(l, Localizations.localeOf(context).languageCode, n));
  }

  /// Qo'ng'iroq boshlash. [title] — qo'ng'iroq ekranidagi nom (suhbatdosh);
  /// backendga qo'ng'iroq nomi — "Audio qo'ng'iroq" / "Video qo'ng'iroq"
  /// (web kabi; qabul qiluvchiga o'z ismi chiqmasin).
  Future<void> _startCall({required bool video, required String title}) async {
    if (_callBusy) return;
    // Boshqa xonadagi qo'ng'iroq davom etmoqda — telefon kabi avval so'raladi
    // (yangisi boshlansa, hozirgisi tugaydi; suhbatdoshga bexabar jiringlamasin).
    final active = ref.read(activeCallProvider);
    if (active != null && active.session.roomId != _roomId && !await _confirmEndCurrent()) return;
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final callTitle = chatCallTitle(Localizations.localeOf(context).languageCode, video: video);
    setState(() => _callBusy = true);
    try {
      final session = await _ctrl.startCall(video: video, title: title, callTitle: callTitle);
      if (!mounted) return;
      if (!session.canJoin) {
        showSnack(context, l.chatCallFailed);
        return;
      }
      unawaited(openCall(ref, session));
    } catch (e) {
      if (!mounted) return;
      showSnack(context, _callFailedText(l, e));
      // Tashqi advokat taklifi rad etildi (`external_seller_invite_forbidden` —
      // kontroller faqat mijoz bilan qayta urinib ham bo'lmadi) — xona yopilmagan.
      if (ChatRoomController.isInviteForbidden(e)) return;
      // Rad etildi (402/403): bu xonada qo'ng'iroq yo'q — tugma olib tashlanadi,
      // buyurtma sahifasida ham (callRefusalsProvider). 404/405/422 — faqat
      // xabar, tugmalar qoladi (boshqa tur yoki keyinroq).
      if (CallStartFailure.of(e) == CallStartFailure.refused) {
        ref.read(callRefusalsProvider.notifier).refuse(_roomId);
        setState(() => _callRefused = true);
      }
    } finally {
      if (mounted) setState(() => _callBusy = false);
    }
  }

  Future<void> _join(String callId, String title) async {
    if (_callBusy) return;
    // O'sha qo'ng'iroqda allaqachon bo'lsam (kapsula holatida) — ekraniga
    // qaytiladi, qayta ulanilmaydi.
    final active = ref.read(activeCallProvider);
    if (active?.session.sessionId == callId) {
      ref.read(activeCallProvider.notifier).showScreen();
      return;
    }
    // Boshqa qo'ng'iroq davom etmoqda — qo'shilsa, u tugaydi: avval so'raladi.
    if (active != null && !await _confirmEndCurrent()) return;
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    setState(() => _callBusy = true);
    try {
      final session = await _ctrl.joinCall(callId, title: title);
      if (!mounted) return;
      if (session == null) {
        showSnack(context, l.chatCallOver);
      } else if (!session.canJoin) {
        showSnack(context, l.chatCallFailed);
      } else {
        unawaited(openCall(ref, session));
      }
    } catch (_) {
      if (mounted) showSnack(context, l.chatCallFailed);
    } finally {
      if (mounted) setState(() => _callBusy = false);
    }
  }

  /// Qo'ng'iroq boshlanmagani sababi:
  /// - kodli rad etish (tashqi advokat: faol buyurtma kerak, faqat shu mijoz —
  ///   `external_seller_*`, MOBILE §6) va 402 (imkoniyat yoqilmagan — neytral
  ///   izoh) — `errorText` ning matni;
  /// - qolgani — umumiy "Qo'ng'iroqni boshlab bo'lmadi".
  String _callFailedText(AppLocalizations l, Object e) {
    final code = e is ApiError ? e.errorCode.trim() : '';
    if (code.startsWith('external_seller_') || (e is ApiError && e.status == 402)) return errorText(context, e);
    return l.chatCallFailed;
  }

  /// "Hozirgi qo'ng'iroq tugaydi" — boshqa qo'ng'iroq davom etayotganda yangisini
  /// boshlash yoki unga qo'shilishdan oldin (bir vaqtda bitta qo'ng'iroq).
  Future<bool> _confirmEndCurrent() async {
    final l = AppLocalizations.of(context);
    final ok = await showActionSheet<bool>(
      context,
      builder: (ctx) => ActionSheet(
        icon: AppIcons.duoPhone,
        title: l.chatCallEndCurrentTitle,
        lead: l.chatCallEndCurrentText,
        confirmLabel: l.chatCallEndCurrentConfirm,
        onConfirm: () => Navigator.of(ctx).pop(true),
        cancelLabel: l.commonCancel,
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );
    return ok == true;
  }

  /// TH AI kontekstidagi sarlavha (web `SecureChat`: "ISH · xizmat"; bo'lmasa
  /// xona nomi). Suhbatdosh ismi yuborilmaydi.
  static String _aiTitle(String workId, String service, String? roomTitle) {
    final parts = [workId.trim(), service.trim()].where((s) => s.isNotEmpty);
    return parts.isNotEmpty ? parts.join(' · ') : (roomTitle ?? '').trim();
  }

  /// Kiruvchi qo'ng'iroq kartasidagi ism: guruhda — chaqiruvchining o'zi,
  /// bo'lmasa suhbatdosh; noma'lum bo'lsa — chat sarlavhasi.
  static String _callerName(ChatCall call, ChatPeer peer, String title) {
    for (final p in peer.others) {
      if (p.userId.isNotEmpty && p.userId == call.callerUserId && p.name.trim().isNotEmpty) return p.name.trim();
    }
    return peer.group || peer.name.isEmpty ? title : peer.name;
  }

  /// Xabar nusxasi: qo'ng'iroq havolalari o'rnida [label].
  static SecureMessage _withCallLabel(SecureMessage m, String label) => SecureMessage(
    id: m.id,
    senderId: m.senderId,
    content: withCallLabel(m.content, label),
    isBlocked: m.isBlocked,
    blockReason: m.blockReason,
    createdAt: m.createdAt,
    messageType: m.messageType,
    file: m.file,
    sender: m.sender,
    replyToId: m.replyToId,
    replyTo: m.replyTo,
    meta: m.meta,
  );
}

/// Tarix yuklanayotganda: pufakchalar shaklidagi skelet.
class _ThreadSkeleton extends StatelessWidget {
  const _ThreadSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bubble(double width, double height, {bool mine = false}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Align(
        alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Skeleton(width: width, height: height, radius: 18),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          bubble(200, 56),
          bubble(150, 40),
          bubble(230, 44, mine: true),
          bubble(250, 72),
          bubble(170, 40, mine: true),
        ],
      ),
    );
  }
}

/// Bo'sh yoki xato holati: joy yetmasa (kichik ekran, klaviatura) aylantiriladi.
class _Fill extends StatelessWidget {
  const _Fill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: child,
      ),
    ),
  );
}

/// Kiruvchi qo'ng'iroq kartasi joyi: balandlik silliq o'zgaradi. "Harakatni
/// kamaytirish"da (nol muddat) AnimatedSize ishlatilmaydi — u o'lchami
/// o'zgarganda o'z joylashuvi ichida o'zini qayta "iflos" qiladi (Flutter xatosi).
/// Menyu tepasidagi reaksiyalar qatori: bosilsa menyu `react:<emoji>` bilan yopiladi; o'zimniki — ko'k doirada.
class _ReactionBar extends StatelessWidget {
  const _ReactionBar({required this.emojis, required this.chosen});

  final List<String> emojis;
  final Set<String> chosen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final e in emojis)
            InkResponse(
              key: ValueKey('chat-react-$e'),
              radius: 22,
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).pop('react:$e');
              },
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: chosen.contains(e) ? cs.primary.withValues(alpha: 0.16) : null,
                ),
                child: Text(e, style: const TextStyle(fontSize: 22)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Xona tepasidagi qadalgan xabar paneli: chapda ko'k chiziq, "Qadalgan xabar" va matn boshi, o'ngda ×.
class _PinnedBar extends StatelessWidget {
  const _PinnedBar({required this.text, required this.onTap, required this.onClose});

  final String text;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: theme.brightness == Brightness.dark ? cs.surfaceContainer : cs.surface,
      child: InkWell(
        key: const ValueKey('chat-pinned-bar'),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: cs.outlineVariant, width: 0.6)),
          ),
          padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 34,
                decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.chatPinnedMessage,
                      style: theme.textTheme.labelMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                    ),
                    Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('chat-pinned-close'),
                tooltip: l.chatMenuUnpinMessage,
                onPressed: onClose,
                icon: Icon(AppIcons.close, size: 18, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Qidiruvning pastki paneli (Telegram'dagidek, yozish maydoni o'rnida): "3 / 12" yoki "Topilmadi", ▲ — eskiroq,
/// ▼ — yangiroq. Tugmalar ≥ 48 pt.
class _ChatSearchNav extends StatelessWidget {
  const _ChatSearchNav({
    required this.index,
    required this.count,
    required this.typed,
    required this.onOlder,
    required this.onNewer,
  });

  final int index;
  final int count;
  final bool typed;
  final VoidCallback onOlder;
  final VoidCallback onNewer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final label = count > 0 ? l.chatSearchCount(index + 1, count) : (typed ? l.chatSearchNone : '');
    return Material(
      color: theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  key: const ValueKey('chat-search-count'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: count > 0 ? cs.onSurface : cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('chat-search-older'),
                tooltip: l.chatSearchOlder,
                onPressed: count > 0 && index < count - 1 ? onOlder : null,
                icon: Transform.rotate(angle: 3.14159265, child: const Icon(AppIcons.expand)),
              ),
              IconButton(
                key: const ValueKey('chat-search-newer'),
                tooltip: l.chatSearchNewer,
                onPressed: count > 0 && index > 0 ? onNewer : null,
                icon: const Icon(AppIcons.expand),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResizeIn extends StatelessWidget {
  const _ResizeIn({required this.duration, required this.child});

  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (duration == Duration.zero) return child;
    return AnimatedSize(duration: duration, curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: child);
  }
}
