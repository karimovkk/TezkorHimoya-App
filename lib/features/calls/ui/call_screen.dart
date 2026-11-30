import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_chat.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_host_tools.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_room_modules.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_background_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_chat_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_invite_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_more_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_people_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_room_buttons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_time_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_duration_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_end_view.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_notice.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_self_view.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_stage.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_top_bar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_rec_chip.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_record_action.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_done_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_notice_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_prompt_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_waiting_notice.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_pulse.dart';

/// LiveKit qo'ng'iroq ekrani — egasi tanlagan "iPhone" uslubi (2026-11-21,
/// tasdiqlangan prototip `test_preview/variants/call_v1`). Ochish — faqat
/// `openCall(ref, session)` (`core/calls/active_call.dart`): ekranni
/// `CallHost` ildiz navigatorida oddiy sahifa qilib ochadi (GoRouter yo'li
/// emas — router yangilanganda qo'ng'iroq uzilmaydi).
///
/// - Audio (va hali video kelmagan) — qorong'i ko'k fon, avatar, katta ism,
///   holat qatori (vaqt / "Chaqirilmoqda…" gudok ritmida tarqaluvchi halqalar
///   bilan / "Aloqa tiklanmoqda…" / "Javob bermadi" / "Rad etildi"), pastda
///   2 × 3 katak: Karnay (quloqchin ulansa — "Ovoz" va tanlov oynasi) · Video ·
///   Ovozsiz / Chat · Tugatish · Kichraytirish.
/// - Video (suhbatdosh videosi bor yoki bir necha kishi) — video butun
///   ekranda, tepada ism va vaqt, chapda "Kichraytirish", o'ngda "Chat",
///   pastda panel: kamerani almashtirish · kamera · ovozsiz · karnay ·
///   tugatish. O'z kamerangiz — sudraladigan, burchakka yopishadigan oyna.
/// - Tugadi — hammasi xira, "Qo'ng'iroq tugadi · 03:12", o'zi yopiladi;
///   ulanib bo'lmadi — "Aloqa uzildi" va "Qayta ulanish" / "Tugatish".
/// - "X qo'shildi / chiqdi", "Qo'ng'iroq video rejimga o'tdi" — qisqa
///   xabarlar; pauza, ruxsat yo'q va h.k. — doimiy kapsulalar.
/// - Uchrashuvni yozib olish (8-band): tugma — tepada o'ngda (video'da —
///   "Chat" ostida); kim yozayotgani — qizil nuqtali kapsula (xabarlar
///   qatorida birinchi; video katagida — ism oldida nuqta); menga kelgan
///   rozilik/ruxsat so'rovi — pastda qorong'i karta (prototip `call_v1`,
///   12/13), o'zimning kutishim va "Yozuv saqlandi" — xabarlar qatorida;
///   bir martalik natijalar — qisqa xabar. Qo'ng'iroq tugagach saqlangan
///   yozuv haqida «Uchrashuv yozuvi saqlandi · Ochish» (`callKeeperProvider`).
/// - Qo'ng'iroq modullari (2026-11-23, web `CallRoom.tsx` bilan tenglik —
///   `logic/modules/`, `ui/modules/`): vaqti cheklangan uchrashuvda vaqt
///   o'rnida "Qoldi 12:34" (pauzada — "To'xtatildi · 04:10", 2 daqiqa
///   qolganda qizil, ohang, tebranish va qisqa xabar; vaqt tugasa —
///   "Uchrashuv vaqti tugadi"); tepada chapda "Yana" (ishtirokchilar, odam
///   qo'shish, pauza, uzaytirish, hamma uchun tugatish / o'zim chiqish);
///   "Chat" — uchrashuv ichidagi chat (o'qilmaganlar soni, ichida — xona
///   chati).
///
/// "Orqaga" va "Kichraytirish" — tugatish emas: sahifa yopiladi, qo'ng'iroq
/// davom etadi (tepada «Qo'ng'iroqqa qaytish»). Qo'ng'iroq (LiveKit) va Live
/// Activity ekranga bog'liq emas (`callKeeperProvider`). Ekran yopilganda
/// (tugagan yoki ulanib bo'lmagan qo'ng'iroq) faol qo'ng'iroq yakunlanadi;
/// ustida oyna ochiq bo'lsa — u ham yopiladi.
class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key, required this.session});

  final CallSession session;

  /// Yozib olish natijasi (qisqa xabar) shuncha turadi — matnlari uzunroq
  /// ("Mijoz veb-saytdan — u faqat yozib olinayotganini ko'radi").
  static const recToastFor = Duration(milliseconds: 4500);

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  Timer? _closeTimer;
  bool _closed = false;

  /// Qo'ng'iroq tugagan payt (davomiylik qotadi).
  DateTime? _endedAt;

  /// Qisqa xabar ("X qo'shildi") va uni yashiruvchi taymer.
  ({IconData icon, String text})? _toast;
  Timer? _toastTimer;

  /// Qayta ulanishdan keyin "qo'shildi/chiqdi" aytilmaydi (LiveKit
  /// suhbatdoshlarni qayta "kiritadi").
  DateTime? _quietUntil;

  /// Quloqchin ulanganda karnay tanlangan (majburlangan).
  bool _speakerForced = false;

  static const toastFor = Duration(milliseconds: 2600);
  static const quietAfterReconnect = Duration(seconds: 3);

  /// Boshqa tomon tugatdi — "Qo'ng'iroq tugadi" shuncha ko'rinib, yopiladi.
  static const endedShow = Duration(milliseconds: 1500);

  /// O'zim tugatdim (bildirishnomadagi tugma ham) — zaxira: tugatish so'rovi
  /// cho'zilsa ham ekran shundan keyin yopiladi.
  static const endedByMeShow = Duration(milliseconds: 1000);

  NotifierProvider<CallController, CallViewState> get _provider => callControllerProvider(widget.session);

  @override
  void initState() {
    super.initState();
    // Ekran allaqachon tugagan qo'ng'iroq uchun ochildi (kam uchraydi —
    // kapsula bosilgan payt tugadi): qisqa ko'rinib, o'zi yopiladi.
    if (ref.read(_provider).phase == CallPhase.ended) {
      _endedAt = DateTime.now();
      _closeTimer = Timer(endedShow, _close);
    }
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }

  // ── Yopish, tugatish, kichraytirish ────────────────────────────────

  /// Ekran yopiladi va qo'ng'iroq yakunlanadi (tugagan, ulanib bo'lmagan yoki
  /// "Tugatish"). Avval sahifa (ustidagi oynalar bilan) yopiladi, keyin faol
  /// qo'ng'iroq — xost o'sha sahifani qayta olib tashlamasin. Ustida boshqa
  /// sahifa bo'lsa — qo'ng'iroq sahifasini xost olib tashlaydi.
  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    _closeTimer?.cancel();
    ref.read(_provider.notifier).leaveFailed();
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    if (route != null && route.isActive) {
      if (route.isCurrent) {
        if (navigator.canPop()) navigator.pop();
      } else if (ref.read(activeCallProvider)?.screen ?? false) {
        // Ustida faqat oyna (tanlov oynasi, dialog) — u ham yopiladi.
        navigator.popUntil((r) => identical(r, route));
        navigator.pop();
      }
    }
    ref.read(activeCallProvider.notifier).finish(widget.session);
  }

  Future<void> _hangUp() async {
    await ref.read(_provider.notifier).hangUp();
    _close();
  }

  /// Qo'ng'iroq davom etadi — sahifa yopiladi, tepada «Qo'ng'iroqqa qaytish».
  void _minimize() {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
  }

  /// Shu qo'ng'iroq xonasining chati — qo'ng'iroq ustida ochiladi (qo'ng'iroq
  /// davom etadi, tepada kapsula); chatdan qaytilsa — yana qo'ng'iroq. Chat
  /// allaqachon qo'ng'iroq ostida ochiq bo'lsa — faqat kichraytiriladi.
  void _openChat() {
    final roomId = widget.session.roomId ?? '';
    final router = GoRouter.maybeOf(context);
    if (roomId.isEmpty || router == null) return;
    final seller = ref.read(sessionProvider).user?.isSeller ?? false;
    final target = Routes.chatFor(seller: seller, roomId: roomId);
    var below = '';
    try {
      below = router.state.uri.path;
    } catch (_) {
      // Router holati hali yo'q.
    }
    if (below == Uri.parse(target).path) {
      _minimize();
      return;
    }
    openRoute(context, target);
  }

  // ── Modullar: ichki chat, "Yana", ishtirokchilar, taklif, uzaytirish ──

  /// Uchrashuv ichidagi chat. Xona a'zosiga ichida "Xona chatini ochish"
  /// (doimiy chat — qo'ng'iroq ustida, qo'ng'iroq davom etadi).
  Future<void> _openCallChat() async {
    final member = (widget.session.roomId ?? '').isNotEmpty && ref.read(callMetaProvider(widget.session)) != null;
    await showCallChatSheet(context, session: widget.session, onRoomChat: member ? _openChat : null);
  }

  /// "Yana" oynasi va undan tanlangan amal.
  Future<void> _openMore() async {
    final l = AppLocalizations.of(context);
    // Fon effektlari: telefon ko'tarsa va qo'ng'iroqda kamera bo'lishi mumkin bo'lsa (kamera o'chiq bo'lsa ham —
    // tanlov kamera yoqilganda qo'llanadi).
    final bg = ref.read(callBackgroundProvider.notifier);
    final effects = bg.mayBeSupported && await bg.supported();
    if (!mounted) return;
    final call = ref.read(_provider);
    final r = await showCallMoreSheet(
      context,
      session: widget.session,
      effects: effects && call.camControl && !call.paused,
    );
    if (!mounted || r == null) return;
    switch (r) {
      case CallMoreResult.people:
        await _openPeople();
      case CallMoreResult.invite:
        await _openInvite();
      case CallMoreResult.background:
        await showCallBackgroundSheet(context, session: widget.session);
      case CallMoreResult.endAll:
        await _endForAll();
      case CallMoreResult.leave:
        _leaveOnly();
      case CallMoreResult.paused:
        _showToast(AppIcons.pauseCircle, l.callRoomPausedToast);
      case CallMoreResult.resumed:
        // "Uchrashuv davom etmoqda" — pauza tugaganini ekran o'zi aytadi.
        break;
      case CallMoreResult.extended:
        _showToast(AppIcons.timer, l.callRoomExtendedToast);
      case CallMoreResult.freeSpent:
        _showToast(AppIcons.timer, l.callRoomFreeUsed);
      case CallMoreResult.gone:
        _showToast(AppIcons.lock, l.callRoomActionGone);
    }
  }

  Future<void> _openPeople() async {
    final r = await showCallPeopleSheet(context, session: widget.session);
    if (mounted && r == CallPeopleResult.invite) await _openInvite();
  }

  Future<void> _openInvite() async {
    final l = AppLocalizations.of(context);
    final r = await showCallInviteSheet(context, session: widget.session);
    if (!mounted || r == null) return;
    _showToast(
      r == CallInviteResult.sent ? AppIcons.personAdd : AppIcons.lock,
      r == CallInviteResult.sent ? l.callRoomInviteSent : l.callRoomInviteFailed,
    );
  }

  /// "Hamma uchun tugatish": chaqiruvchi — oddiy tugatish (`POST …/end`);
  /// chaqiruvchi bo'lmagan tashkilotchi — avval uchrashuv tugatiladi, keyin
  /// o'zi chiqadi.
  Future<void> _endForAll() async {
    if (!widget.session.isCaller) {
      final l = AppLocalizations.of(context);
      final r = await ref.read(callHostToolsProvider(widget.session).notifier).endMeeting();
      if (!mounted) return;
      if (r != CallHostResult.done) {
        // Tugatilmadi — qo'ng'iroqda qolamiz, sababi qisqa xabarda.
        _showToast(AppIcons.lock, r == CallHostResult.gone ? l.callRoomActionGone : l.callRoomActionFailed);
        return;
      }
    }
    await _hangUp();
  }

  /// "O'zim chiqish" (ko'p kishilik uchrashuv chaqiruvchisi): sahifa yopiladi
  /// va qo'ng'iroq yakunlanadi — boshqaruvchi yopilishda faqat `leave`
  /// yuboradi (uchrashuv qolganlar uchun davom etadi).
  void _leaveOnly() {
    if (_closed || !mounted) return;
    _closed = true;
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent && navigator.canPop()) navigator.pop();
    ref.read(activeCallProvider.notifier).finish(widget.session);
  }

  Future<void> _openRoute(CallHeadset headset) async {
    await showCallAudioRoute(
      context,
      current: _speakerForced ? CallAudioRoute.speaker : CallAudioRoute.headset,
      headsetName: headset.name,
      onSelect: (route) => unawaited(_selectRoute(route)),
    );
  }

  /// Quloqchin ulanganda: karnay — majburlanadi (quloqchin ustidan), quloqchin —
  /// karnay o'chadi.
  Future<void> _selectRoute(CallAudioRoute route) async {
    final ctrl = ref.read(_provider.notifier);
    final speaker = route == CallAudioRoute.speaker;
    if (ref.read(_provider).speakerOn != speaker) await ctrl.toggleSpeaker();
    await forceCallSpeaker(speaker);
    if (mounted) setState(() => _speakerForced = speaker);
  }

  // ── Qisqa xabarlar ─────────────────────────────────────────────────

  void _showToast(IconData icon, String text, {Duration duration = toastFor}) {
    if (!mounted || text.isEmpty) return;
    _toastTimer?.cancel();
    setState(() => _toast = (icon: icon, text: text));
    _toastTimer = Timer(duration, () {
      if (mounted) setState(() => _toast = null);
    });
  }

  /// "X qo'shildi / chiqdi": birinchi kelgan suhbatdosh (javob berildi) va
  /// oxirgi chiqqan (bo'sh xona sanog'i bor) aytilmaydi; ulanish va qayta
  /// ulanish paytida — jim.
  void _peersChanged(CallViewState? prev, CallViewState next, AppLocalizations l) {
    if (prev == null || !next.isActive || next.phase == CallPhase.reconnecting) return;
    final quiet = _quietUntil;
    if (quiet != null && DateTime.now().isBefore(quiet)) return;
    final before = {for (final p in prev.peers) p.identity: p.name};
    final after = {for (final p in next.peers) p.identity: p.name};
    String nameOf(String n) => n.trim().isNotEmpty ? n.trim() : l.callsSomeone;
    for (final e in after.entries) {
      if (!before.containsKey(e.key) && before.isNotEmpty) {
        _showToast(AppIcons.personFill, l.callsJoined(nameOf(e.value)));
      }
    }
    for (final e in before.entries) {
      if (!after.containsKey(e.key) && after.isNotEmpty) {
        _showToast(AppIcons.personFill, l.callsLeft(nameOf(e.value)));
      }
    }
  }

  // ── Ko'rinish ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(_provider);
    final headset = ref.watch(callHeadsetProvider).value ?? const CallHeadset();
    // Ishtirokchilar rasmi — `GET call` ro'yxatidan (`user_id` = LiveKit identity).
    final info = ref.watch(callMetaProvider(widget.session));
    final photos = <String, String>{
      for (final p in info?.participants ?? const [])
        if (p.userId.isNotEmpty && p.avatarUrl.isNotEmpty) p.userId: p.avatarUrl,
    };

    ref.listen(_provider.select((v) => v.phase), (prev, next) {
      if (next == CallPhase.ended) {
        _endedAt ??= DateTime.now();
        final mine = ref.read(_provider).endedByMe;
        _closeTimer ??= Timer(mine ? endedByMeShow : endedShow, _close);
      }
      if (prev == CallPhase.reconnecting && next != CallPhase.reconnecting) {
        _quietUntil = DateTime.now().add(quietAfterReconnect);
      }
    });
    ref.listen(_provider.select((v) => v.declinedName), (prev, next) {
      // Uchrashuvda kimdir rad etdi (boshqalar bilan gaplashib turibman). Yolg'iz
      // bo'lsam — holat qatori yoki doimiy xabar aytadi.
      if (next != null && next != prev && ref.read(_provider).peers.isNotEmpty) {
        _showToast(AppIcons.callOff, l.callsDeclinedBy(next.isNotEmpty ? next : l.callsSomeone));
      }
    });
    ref.listen(_provider.select((v) => v.upgradedToVideo), (prev, next) {
      if (next && prev != true) _showToast(AppIcons.videoFill, l.callsUpgradedToVideo);
    });
    ref.listen(_provider.select((v) => v.paused), (prev, next) {
      if (prev == true && !next) _showToast(AppIcons.callFill, l.callsResumed);
    });
    // Uchrashuv uzaytirildi (`call.extended`): ikkala tomonda — uzaytirgan
    // tashkilotchi ham, to'lagan mijoz ham ko'radi (o'zi "Yana" oynasidan
    // uzaytirgan tashkilotchida o'sha xabar takrorlanmaydi — bitta joy).
    ref.listen(_provider.select((v) => v.extendedSeq), (prev, next) {
      if (prev != null && next > prev) _showToast(AppIcons.timer, l.callRoomExtendedToast);
    });
    // Aloqa tiklandi — vaqtincha o'chirilgan kamera o'zi qaytdi.
    ref.listen(_provider.select((v) => v.videoSuspended), (prev, next) {
      if (prev == true && !next && ref.read(_provider).camOn) _showToast(AppIcons.videoFill, l.callQualityVideoBack);
    });
    ref.listen<CallViewState>(_provider, (prev, next) => _peersChanged(prev, next, l));
    // Yozib olishning bir martalik natijalari ("X rozi bo'ldi", "Javob bo'lmadi"…).
    ref.listen(_provider.select((v) => v.rec.notice), (prev, next) {
      if (next != null && next != prev) {
        _showToast(
          callRecordingNoticeIcon(next.kind),
          callRecordingNoticeText(l, next),
          duration: CallScreen.recToastFor,
        );
      }
    });
    ref.listen(callHeadsetProvider.select((v) => v.value?.connected ?? false), (_, connected) {
      if (!connected && _speakerForced) setState(() => _speakerForced = false);
    });
    // Modullar (qolgan vaqt, ichki chat, uzaytirish, tashkilotchi amallari) —
    // ekran ochiq ekan tirik.
    ref.watch(callRoomModulesProvider(widget.session));
    // 2 daqiqa qoldi: ohang va tebranish — modulda, matn — shu yerda.
    ref.listen(callClockProvider(widget.session).select((c) => c.warnSeq), (prev, next) {
      if (prev == null || next <= prev) return;
      final extend = ref.read(callHostViewProvider(widget.session)).canExtend;
      _showToast(
        AppIcons.timer,
        extend ? l.callRoomTimeWarningHost : l.callRoomTimeWarning,
        duration: CallScreen.recToastFor,
      );
    });

    final finished = s.phase == CallPhase.ended || s.phase == CallPhase.failed;
    final stage = !finished && (s.peers.any((p) => p.video != null) || s.peers.length >= 2);
    final title = widget.session.title.trim().isNotEmpty
        ? widget.session.title.trim()
        : (s.peers.isNotEmpty && s.peers.first.name.isNotEmpty ? s.peers.first.name : l.callsTitle);
    final view = CallViewData(
      state: s,
      session: widget.session,
      title: title,
      photos: photos,
      me: ref.watch(sessionProvider.select((v) => v.user?.id ?? '')),
      headset: headset,
      speakerForced: _speakerForced,
      endedAt: _endedAt,
      toast: _toast,
      onMic: ref.read(_provider.notifier).toggleMic,
      onCamera: ref.read(_provider.notifier).toggleCamera,
      onSwitchCamera: ref.read(_provider.notifier).switchCamera,
      onSpeaker: ref.read(_provider.notifier).toggleSpeaker,
      onRoute: () => unawaited(_openRoute(headset)),
      onHangUp: () => unawaited(_hangUp()),
      onMinimize: _minimize,
      // Uchrashuv ichidagi chat (LiveKit data — xona bo'lmasa ham ishlaydi);
      // xona chati — uning ichida.
      onChat: () => unawaited(_openCallChat()),
      onMore: () => unawaited(_openMore()),
      onRetry: () => unawaited(ref.read(_provider.notifier).retry()),
      onClose: _close,
      recIntents: ref.read(_provider.notifier).recIntents,
    );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        // "Orqaga" bilan yopildi: tugagan yoki ulanib bo'lmagan qo'ng'iroq
        // yakunlanadi; davom etayotgani — kichraytirildi (kapsula).
        final phase = ref.read(_provider).phase;
        if (phase == CallPhase.ended || phase == CallPhase.failed) {
          ref.read(_provider.notifier).leaveFailed();
          ref.read(activeCallProvider.notifier).finish(widget.session);
        }
      },
      // Qo'ng'iroq har doim qorong'i, to'liq ekranli; status bar oq.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Theme(
          data: AppTheme.dark(),
          child: Scaffold(
            backgroundColor: AppColors.callShade,
            body: stage ? _StageLayout(view: view) : CallAudioLayout(view: view),
          ),
        ),
      ),
    );
  }
}

/// Qo'ng'iroq ekranining ma'lumoti va amallari (audio va video joylashuv,
/// ilova qulfi ustidagi qo'ng'iroq qatlami ham).
class CallViewData {
  const CallViewData({
    required this.state,
    required this.session,
    required this.title,
    required this.photos,
    required this.me,
    required this.headset,
    required this.speakerForced,
    required this.endedAt,
    required this.toast,
    required this.onMic,
    required this.onCamera,
    required this.onSwitchCamera,
    required this.onSpeaker,
    required this.onRoute,
    required this.onHangUp,
    required this.onMinimize,
    required this.onChat,
    required this.onRetry,
    required this.onClose,
    this.recIntents,
    this.onMore,
  });

  final CallViewState state;
  final CallSession session;
  final String title;

  /// Ishtirokchilar rasmi (`identity` → havola).
  final Map<String, String> photos;

  /// Mening `user_id` im.
  final String me;
  final CallHeadset headset;
  final bool speakerForced;
  final DateTime? endedAt;
  final ({IconData icon, String text})? toast;
  final VoidCallback onMic;
  final VoidCallback onCamera;
  final VoidCallback onSwitchCamera;
  final VoidCallback onSpeaker;
  final VoidCallback onRoute;
  final VoidCallback onHangUp;
  final VoidCallback onMinimize;
  final VoidCallback? onChat;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  /// Yozib olish amallari (null — yozib olish ko'rsatilmaydi).
  final RecIntents? recIntents;

  /// "Yana" oynasi (null — tugma yo'q: ilova qulfi ustida).
  final VoidCallback? onMore;

  bool get finished => state.phase == CallPhase.ended || state.phase == CallPhase.failed;

  /// "Yana" tugmasi (suhbat davomida; ilova qulfi ustida — yo'q).
  Widget? moreButton(AppLocalizations l, {bool onVideo = false}) {
    final more = onMore;
    if (more == null || !state.isActive) return null;
    return CallMoreButton(label: l.callRoomMore, onTap: more, onVideo: onVideo);
  }

  /// Katta avatar rasmi: suhbatdosh (hali kelmagan bo'lsa — men emas birinchi
  /// ishtirokchi).
  String get photo {
    for (final p in state.peers) {
      final url = photos[p.identity];
      if (url != null) return url;
    }
    for (final e in photos.entries) {
      if (e.key != me) return e.value;
    }
    return '';
  }

  /// Chaqiruvchi hali javob kutmoqda ("Chaqirilmoqda…", gudok).
  bool get calling =>
      session.isCaller &&
      !state.rejected &&
      !state.unanswered &&
      state.startedAt == null &&
      (state.phase == CallPhase.connecting || state.phase == CallPhase.waiting);

  /// Mikrofon o'chiq (faqat ulangandan keyin — ulanish paytida "yoqilmagan").
  bool get muted => state.isActive && !state.micOn;

  /// Karnay / quloqchin tugmasi (quloqchin ulansa — "Ovoz" va tanlov oynasi).
  CallControl route(AppLocalizations l) {
    if (headset.connected) {
      return CallControl(
        l.callsAudioOut,
        icon: speakerForced ? AppIcons.callSpeaker : AppIcons.callHeadphones,
        kind: CallButtonKind.selected,
        onPressed: finished ? null : onRoute,
      );
    }
    return CallControl(
      l.callsSpeaker,
      icon: AppIcons.callSpeaker,
      kind: state.speakerOn ? CallButtonKind.selected : CallButtonKind.glass,
      onPressed: state.canSwitchSpeaker && !finished ? onSpeaker : null,
    );
  }

  bool get cameraEnabled => state.camControl && state.isActive && !state.camBusy && !state.paused;

  /// Ism ostidagi holat matni ([icon] — oldidagi belgi, [hint] — ostidagi izoh).
  /// [timeUp] — vaqti cheklangan uchrashuvning vaqti tugadi (backend o'zi
  /// yopdi): "Uchrashuv vaqti tugadi".
  ({String text, IconData? icon, String? hint}) status(AppLocalizations l, {bool timeUp = false}) {
    final s = state;
    switch (s.phase) {
      case CallPhase.ended:
        final reason = s.endReason;
        if (reason == CallEndReason.noAnswer) return (text: l.callsNoReply, icon: null, hint: null);
        if (reason == CallEndReason.declined) return (text: l.callsRejected, icon: null, hint: null);
        if (reason == CallEndReason.timeLimit || (timeUp && reason != CallEndReason.hungUp)) {
          return (text: l.callRoomTimeUp, icon: AppIcons.timer, hint: null);
        }
        final started = s.startedAt;
        if (started == null) return (text: l.callsEnded, icon: null, hint: null);
        final until = endedAt ?? DateTime.now();
        return (text: l.callsEndedTime(callClock(until.difference(started))), icon: null, hint: null);
      case CallPhase.failed:
        return s.dropped
            ? (text: l.callsLost, icon: AppIcons.offline, hint: l.callsDroppedHint)
            : (text: l.callsCantConnect, icon: AppIcons.offline, hint: null);
      case CallPhase.reconnecting:
        return (text: l.callsReconnecting, icon: AppIcons.offline, hint: l.callsReconnectingHint);
      case CallPhase.connecting:
      case CallPhase.waiting:
        if (s.rejected) return (text: l.callsRejected, icon: null, hint: null);
        if (s.unanswered) return (text: l.callsNoReply, icon: null, hint: null);
        if (calling) return (text: l.callsRinging, icon: AppIcons.callSpeakerLine, hint: null);
        if (s.phase == CallPhase.connecting) return (text: l.callsConnecting, icon: null, hint: null);
        if (s.startedAt != null) return (text: '', icon: null, hint: null);
        return (text: l.callsWaitingOthers, icon: null, hint: null);
      case CallPhase.live:
        return (text: s.startedAt == null ? l.callsLive : '', icon: null, hint: null);
    }
  }

  /// Vaqt ko'rsatiladimi (suhbat davom etmoqda).
  bool get timed =>
      state.startedAt != null &&
      (state.phase == CallPhase.live || (state.phase == CallPhase.waiting && !state.rejected && !state.unanswered));

  /// Doimiy xabarlar: yozib olish (kim yozmoqda, mening kutishim, "Yozuv
  /// saqlandi"), pauza, ovozsiz qilindi, bo'sh xona, ruxsat yo'q. [locked] —
  /// ilova qulfi ustida: yozib olish faqat ko'rinadi (to'xtatish oynasi,
  /// ulashish va "Saqlandi" kartasi yo'q).
  /// [recChip] false — "yozib olinmoqda" kapsulasi alohida joyda (video
  /// ko'rinishda — tepa panelda vaqt ostida).
  List<Widget> notices(AppLocalizations l, {bool locked = false, bool recChip = true}) {
    final s = state;
    if (finished) return const [];
    final t = toast;
    final rec = s.rec;
    final intents = recIntents ?? RecIntents.none;
    final done = rec.done;
    return [
      if (recChip && CallRecChip.shows(rec)) CallRecChip(rec: rec, intents: intents, interactive: !locked),
      if (RecWaitingNotice.shows(rec) && recIntents != null) RecWaitingNotice(rec: rec, onCancel: intents.cancel),
      if (done != null && recIntents != null && !locked)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: RecDoneCard(done: done, onDismiss: intents.dismissDone, padding: EdgeInsets.zero),
        ),
      if (s.paused) CallNotice(icon: AppIcons.pauseCircle, text: l.callsPaused),
      if (s.hostMuted && !s.micOn) CallNotice(icon: AppIcons.callMicOff, text: l.callsMutedByHost),
      // Aloqa sust — kamera vaqtincha o'chirildi (moslashuvchan sifat, w2-meetings).
      if (s.videoSuspended) CallNotice(icon: AppIcons.offline, text: l.callQualityVideoPaused),
      if (s.emptyLeft != null) CallNotice(icon: AppIcons.timer, text: l.callsEmptyEnding(s.emptyLeft!), live: true),
      if (s.declinedName != null && s.peers.isEmpty && !s.rejected)
        CallNotice(
          icon: AppIcons.callOff,
          text: l.callsNoAnswer(s.declinedName!.isNotEmpty ? s.declinedName! : l.callsSomeone),
        ),
      if (s.micDenied) CallNotice(icon: AppIcons.callMicOff, text: l.callsMicDenied),
      if (s.camDenied) CallNotice(icon: AppIcons.callVideoOff, text: l.callsCamDenied),
      if (t != null) CallNotice(key: ValueKey(t), icon: t.icon, text: t.text, live: true),
    ];
  }

  /// Yozib olish tugmasi (faqat suhbat davomida o'zi ko'rinadi; null —
  /// yozib olish yo'q yoki qo'ng'iroq tugagan).
  Widget? recordButton({bool onVideo = false}) {
    final intents = recIntents;
    if (intents == null || finished) return null;
    final s = state;
    return CallRecordAction(
      rec: s.rec,
      intents: intents,
      live: s.phase == CallPhase.live,
      reconnecting: s.phase == CallPhase.reconnecting,
      video: s.videoAllowed,
      onVideo: onVideo,
    );
  }

  /// Yozib olish tugmasi ko'rinadimi (suhbat davomida).
  bool get recordVisible =>
      recIntents != null && !finished && (state.phase == CallPhase.live || state.phase == CallPhase.reconnecting);

  /// Menga kelgan rozilik/ruxsat so'rovi (null — yo'q).
  CallRecState? get recPrompt => recIntents != null && !finished && RecPromptCard.shows(state.rec) ? state.rec : null;
}

/// Menga kelgan yozib olish so'rovi — qo'ng'iroq ustida, pastda qorong'i
/// karta (prototip `call_v1`, 12/13), orqasi xira. Karta va xira qatlam
/// ostidagi tugmalarni yopadi, lekin xira qatlam bosishni o'tkazadi (tepadagi
/// tugmalar ishlayveradi). Sig'masa — karta ichidagi matn suriladi.
class _RecPromptLayer extends StatelessWidget {
  const _RecPromptLayer({required this.view});

  final CallViewData view;

  @override
  Widget build(BuildContext context) {
    final rec = view.recPrompt;
    final pad = MediaQuery.paddingOf(context);
    final duration = motionDurationOf(context, const Duration(milliseconds: 220));
    final bottom = math.max(8.0, pad.bottom - 18);
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: rec == null ? 0 : 1,
            duration: duration,
            child: ColoredBox(color: AppColors.callShade.withValues(alpha: 0.42)),
          ),
        ),
        if (rec != null)
          LayoutBuilder(
            builder: (context, box) => Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, bottom),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 520,
                    maxHeight: math.max(160, box.maxHeight - pad.top - bottom - 12),
                  ),
                  child: RecPromptCard(rec: rec, intents: view.recIntents!, padding: EdgeInsets.zero),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Holat qatori: vaqt (vaqti cheklangan uchrashuvda — "Qoldi 12:34" /
/// "To'xtatildi · 04:10"), "Chaqirilmoqda…" (gudok belgisi), "Aloqa
/// tiklanmoqda…" (ostida izoh), "Qo'ng'iroq tugadi · 12:34" yoki "Uchrashuv
/// vaqti tugadi".
class _Status extends ConsumerWidget {
  const _Status({required this.view});

  final CallViewData view;

  static TextStyle style({double alpha = 0.74, double size = 17}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: size,
    height: 1.3,
    letterSpacing: -0.2,
    color: AppColors.callOnDark.withValues(alpha: alpha),
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = view.state;
    final clock = ref.watch(callClockProvider(view.session));
    if (view.timed) {
      return clock.timed
          ? CallTimeLeftText(clock: clock, style: style(), textAlign: TextAlign.center)
          : CallDurationText(startedAt: s.startedAt!, style: style(), textAlign: TextAlign.center);
    }
    // Vaqt tugaganini qolgan vaqt soati bilan solishtiramiz (bir xil soat).
    final timeUp = s.phase == CallPhase.ended && clock.expiredAt(ref.read(callRoomNowProvider)());
    final st = view.status(l, timeUp: timeUp);
    final ended = s.phase == CallPhase.ended;
    final main = style(alpha: ended ? 0.62 : 0.74);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (st.icon != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: ExcludeSemantics(child: Icon(st.icon, size: 18, color: main.color)),
              ),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(st.text, textAlign: TextAlign.center, style: main),
            ),
          ],
        ),
        if (st.hint != null) ...[
          const SizedBox(height: 4),
          Text(st.hint!, textAlign: TextAlign.center, style: style(alpha: 0.5, size: 14)),
        ],
      ],
    );
  }
}

/// Audio (va hali video kelmagan) qo'ng'iroq: avatar, ism, holat, katak.
/// Holat almashganda joylashuv o'zgarmaydi — hech narsa sakramaydi. Past
/// ekranda avatar va tugmalar kichikroq; sig'masa — tepa qism suriladi.
///
/// [locked] — ilova qulfi (yoki telefon qulfi) ustida: faqat qo'ng'iroq
/// tugmalari — Chat yo'q (ma'lumot qulf ortida), "Kichraytirish" o'rnida
/// "Qulfni ochish" ([onUnlock]); tooltip yo'q (Overlay yo'q).
class CallAudioLayout extends ConsumerWidget {
  const CallAudioLayout({super.key, required this.view, this.locked = false, this.onUnlock});

  final CallViewData view;
  final bool locked;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = view.state;
    final ended = s.phase == CallPhase.ended;
    final failed = s.phase == CallPhase.failed;
    final pad = MediaQuery.paddingOf(context);
    final unread = locked || view.onChat == null
        ? 0
        : ref.watch(callChatProvider(view.session).select((c) => c.unread));
    final more = locked ? null : view.moreButton(l);
    return LayoutBuilder(
      builder: (context, box) {
        // Prototipdagidek: ekran balandligi bo'yicha (iPhone mini, 11 Pro —
        // ixcham; SE kabi past ekran — kichik avatar va tugmalar).
        final compact = box.maxHeight < 830;
        final tiny = box.maxHeight < 700;
        final avatar = tiny ? 84.0 : 120.0;
        final rings = view.calling
            ? RingStyle.waves
            : (s.phase == CallPhase.reconnecting ? RingStyle.dashed : RingStyle.none);
        final notices = view.notices(l, locked: locked);
        final local = s.localVideo;
        final record = locked ? null : view.recordButton();
        final grid = failed
            ? CallEndView(onRetry: view.onRetry, onEnd: view.onClose, compact: tiny, tooltips: !locked)
            : CallControls(
                dim: ended,
                compact: tiny,
                tooltips: !locked,
                top: [
                  view.route(l),
                  CallControl(
                    l.callsModeVideo,
                    icon: AppIcons.videoFill,
                    kind: s.camOn ? CallButtonKind.selected : CallButtonKind.glass,
                    onPressed: view.cameraEnabled ? view.onCamera : null,
                  ),
                  CallControl(
                    l.callsMute,
                    icon: AppIcons.callMicOff,
                    kind: view.muted ? CallButtonKind.selected : CallButtonKind.glass,
                    onPressed: s.canToggleMic ? view.onMic : null,
                  ),
                ],
                bottom: [
                  if (locked)
                    null
                  else
                    CallControl(
                      l.callsChat,
                      icon: AppIcons.chatFill,
                      badge: unread,
                      badgeLabel: unread > 0 ? l.callRoomUnread(unread) : '',
                      onPressed: view.onChat,
                    ),
                  CallControl(
                    l.callsEnd,
                    glyph: CallHangUpGlyph(
                      size: (tiny ? CallControls.compactSize : CallControls.buttonSize) * 0.46,
                      color: AppColors.callOnDark.withValues(alpha: ended ? 0.7 : 1),
                    ),
                    kind: CallButtonKind.decline,
                    onPressed: view.onHangUp,
                  ),
                  if (locked)
                    CallControl(l.callsUnlock, icon: AppIcons.lockOpen, onPressed: onUnlock)
                  else
                    CallControl(l.callsMinimize, icon: AppIcons.callMinimize, onPressed: view.onMinimize),
                ],
              );
        final bottomGap = tiny ? 16.0 : (compact ? 24.0 : 34.0);
        // O'z kamerangiz oynasi katak ustida (pastki o'ng burchak) — avatar va
        // ismni to'smaydi; sudrab boshqa burchakka qo'yiladi.
        final gridTop = box.maxHeight - pad.bottom - bottomGap - (tiny ? 214 : 258);
        return Stack(
          fit: StackFit.expand,
          children: [
            CallBackdrop(dim: ended),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: Column(
                          children: [
                            SizedBox(height: tiny ? 12 : (compact ? 20 : 34)),
                            Opacity(
                              opacity: s.phase == CallPhase.reconnecting ? 0.62 : 1,
                              child: CallAvatar(
                                name: view.title,
                                photoUrl: view.photo,
                                size: avatar,
                                rings: rings,
                                dim: ended,
                              ),
                            ),
                            const SizedBox(height: 10),
                            CallName(view.title, size: compact ? 32 : 34),
                            const SizedBox(height: 8),
                            _Status(view: view),
                            for (final n in notices) ...[const SizedBox(height: 10), n],
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                    grid,
                    SizedBox(height: bottomGap),
                  ],
                ),
              ),
            ),
            if (local != null && !view.finished)
              CallSelfView(
                track: local,
                size: tiny ? CallSelfView.compactSize : CallSelfView.defaultSize,
                area: Rect.fromLTRB(14, pad.top + 8, box.maxWidth - 14, gridTop - 10),
              ),
            // Yozib olish — tepada o'ngda (avatar va ism o'rtada, ularga tegmaydi).
            if (record != null) Positioned(top: pad.top + 4, right: 10, child: record),
            // "Yana" — tepada chapda (yozib olishga nosimmetrik).
            if (more != null) Positioned(top: pad.top + 4, left: 10, child: more),
            _RecPromptLayer(view: view),
          ],
        );
      },
    );
  }
}

/// Video qo'ng'iroq: suhbatdosh videosi butun ekranda (bir necha kishi —
/// katak), tepada ism va vaqt, pastda panel, o'z kamerangiz — sudraladigan
/// oyna.
class _StageLayout extends ConsumerWidget {
  const _StageLayout({required this.view});

  final CallViewData view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = view.state;
    final pad = MediaQuery.paddingOf(context);
    final panelBottom = pad.bottom + 6;
    const panel = CallControlBar.height;
    final local = s.localVideo;
    final clock = ref.watch(callClockProvider(view.session));
    final unread = view.onChat == null ? 0 : ref.watch(callChatProvider(view.session).select((c) => c.unread));
    final notices = view.notices(l, recChip: false);
    final recChip = CallRecChip.shows(s.rec) && !view.finished
        ? CallRecChip(rec: s.rec, intents: view.recIntents ?? RecIntents.none)
        : null;
    final st = view.status(l);
    final status = view.timed
        ? (clock.timed
              ? CallTimeLeftText(clock: clock, textAlign: TextAlign.center)
              : CallDurationText(startedAt: s.startedAt!, textAlign: TextAlign.center))
        : Text(st.text, textAlign: TextAlign.center);
    final camLabel = s.camOn ? l.callsCamOff : (s.videoAllowed ? l.callsCamOn : l.callsCamUpgrade);
    final record = view.recordButton(onVideo: true);
    return LayoutBuilder(
      builder: (context, box) {
        // Yozib olish tugmasi "Chat" ostida, "Yana" — "Kichraytirish" ostida:
        // katak ulardan pastdan boshlanadi.
        final twoRows = view.recordVisible || (view.onMore != null && s.isActive);
        final topReserve = pad.top + (twoRows ? 116 : 96) + (recChip != null ? 24 : 0);
        return Stack(
          fit: StackFit.expand,
          children: [
            CallStage(
              peers: s.peers,
              photos: view.photos,
              recording: s.rec.recBy.keys.toSet(),
              padding: EdgeInsets.only(top: topReserve, bottom: panelBottom + panel + 12),
              // O'z kameram oynasi pastki qatorning oxirgi plitkasini yopmasin.
              stripEndInset: local != null ? CallSelfView.defaultSize.width + 8 : 0,
            ),
            // Tepada va pastda yengil soya: oq yozuv va tugmalar har kadrda ko'rinadi.
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: pad.top + 130,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.callShade.withValues(alpha: 0.5), AppColors.callShade.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 240,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.callShade.withValues(alpha: 0), AppColors.callShade.withValues(alpha: 0.5)],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: pad.top + 6,
              left: 14,
              right: 14,
              child: Column(
                children: [
                  CallTopBar(
                    name: view.title,
                    status: status,
                    onMinimize: view.onMinimize,
                    onChat: view.onChat,
                    chatBadge: unread,
                    belowChat: record,
                    belowMinimize: view.moreButton(l, onVideo: true),
                    belowStatus: recChip,
                  ),
                  for (final n in notices) ...[const SizedBox(height: 8), n],
                ],
              ),
            ),
            if (local != null)
              CallSelfView(
                track: local,
                area: Rect.fromLTRB(14, topReserve, box.maxWidth - 14, box.maxHeight - panelBottom - panel - 14),
              ),
            Positioned(
              left: 12,
              right: 12,
              bottom: panelBottom,
              height: panel,
              child: CallControlBar(
                cells: [
                  CallControl(
                    l.callsSwitchCam,
                    icon: AppIcons.cameraSwitch,
                    onPressed: s.camOn && s.canSwitchCamera && s.isActive ? view.onSwitchCamera : null,
                  ),
                  CallControl(
                    camLabel,
                    icon: s.camOn ? AppIcons.videoFill : AppIcons.callVideoOff,
                    kind: s.camOn ? CallButtonKind.glass : CallButtonKind.selected,
                    onPressed: view.cameraEnabled ? view.onCamera : null,
                  ),
                  CallControl(
                    l.callsMute,
                    icon: AppIcons.callMicOff,
                    kind: view.muted ? CallButtonKind.selected : CallButtonKind.glass,
                    onPressed: s.canToggleMic ? view.onMic : null,
                  ),
                  view.route(l),
                  CallControl(
                    l.callsEnd,
                    glyph: const CallHangUpGlyph(size: 26),
                    kind: CallButtonKind.decline,
                    onPressed: view.onHangUp,
                  ),
                ],
              ),
            ),
            _RecPromptLayer(view: view),
          ],
        );
      },
    );
  }
}
