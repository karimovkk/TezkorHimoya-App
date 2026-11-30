import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/chat_quick_reply.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_quick_reply_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_view.dart';

/// Kiruvchi qo'ng'iroq — egasi tanlagan "iPhone" uslubi (2026-11-21,
/// tasdiqlangan prototip `test_preview/variants/call_v1`): qorong'i ko'k fon,
/// tepada katta avatar (rasm yoki bosh harflar; jiringlash davomida uzluksiz
/// to'lqinlar), katta ism, "[TH] Tezkor Himoya · audio qo'ng'iroq" (yoki
/// "uchrashuvga taklif"); pastda qizil "Rad etish" va yashil "Qabul qilish",
/// ustida "Xabar" (tayyor qisqa javoblar oynasi — prototip 17: tanlansa
/// qo'ng'iroq rad etiladi va javob shu chatga ketadi; "Boshqa xabar…" — chat
/// ochiladi) va video qo'ng'iroqda "Kamerasiz" (faqat ovoz bilan qabul qilish).
///
/// Ohang, tebranish, 60 s va Android bildirishnomasi — jiringlash
/// boshqaruvchisida ([incomingRingProvider]); ekran faqat ko'rsatadi. Qabul:
/// join-token → `openCall` (qo'ng'iroq ekrani shu sahifa o'rnida,
/// animatsiyasiz); xato bo'lsa — jiringlash davom etadi, sababi ekranda.
/// Qo'ng'iroq boshqa joyda hal bo'lsa ekran o'zi yopiladi (javobsiz
/// qo'ng'iroq xabarini tinglovchi beradi). Orqaga tugmasi — rad etish.
class IncomingCallScreen extends ConsumerStatefulWidget {
  const IncomingCallScreen({super.key, required this.payload});

  /// User socket hodisasi yoki `GET /calls/invited` elementi.
  final Map<String, dynamic> payload;

  @override
  ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen> {
  late final IncomingCall _call = IncomingCall.fromJson(widget.payload);
  late final IncomingCallWatcher _watcher;
  late final AppLifecycleListener _lifecycle;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _watcher = ref.read(incomingCallWatcherProvider.notifier);
    _lifecycle = AppLifecycleListener(onResume: _recheck);
    if (!_call.isValid) WidgetsBinding.instance.addPostFrameCallback((_) => _close());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    // Widget hayot siklida provider o'zgartirilmaydi — keyingi microtaskda.
    if (_call.isValid) {
      final watcher = _watcher;
      final callId = _call.callId;
      scheduleMicrotask(() => watcher.settle(callId));
    }
    super.dispose();
  }

  void _recheck() {
    if (mounted && _call.isValid) unawaited(ref.read(incomingRingProvider(_call).notifier).recheck());
  }

  void _close() {
    if (_closing || !mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _closing = true;
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(Routes.splash);
    }
  }

  /// [camera] false — "Kamerasiz": video qo'ng'iroq faqat ovoz bilan
  /// qabul qilinadi (kamera umuman yoqilmaydi; keyin "Video" bilan yoqsa bo'ladi).
  Future<void> _accept({bool camera = true}) async {
    final session = await ref.read(incomingRingProvider(_call).notifier).accept();
    if (!mounted || session == null) return;
    // Qo'ng'iroq ekrani shu sahifa o'rnida: avval jiringlash sahifasi yopiladi
    // (go_router o'z ro'yxatidan o'chiradi), keyin qo'ng'iroq ildiz navigatorida
    // animatsiyasiz ochiladi — u ostidagi sahifaga bog'lanadi va router
    // yangilanganda ham joyida qoladi.
    final calls = ref.read(activeCallProvider.notifier);
    _closing = true;
    final router = GoRouter.of(context);
    if (router.canPop()) router.pop();
    unawaited(calls.open(camera ? session : _audioOnly(session), instant: true));
  }

  void _decline() {
    ref.read(incomingRingProvider(_call).notifier).decline();
    _close();
  }

  /// "Xabar" — iPhone'dagi "Xabar bilan javob berish": tayyor qisqa javoblar
  /// oynasi. Tanlansa — qo'ng'iroq rad etiladi va javob shu chatga ketadi
  /// (chat xonasi oddiy xabar kabi yuboradi); "Boshqa xabar…" — rad etiladi va
  /// chat ochiladi. Oyna yopilsa — jiringlash davom etadi (u orada tugagan
  /// bo'lsa — sahifa yopiladi).
  Future<void> _message() async {
    final reply = await showCallQuickReplies(context);
    if (!mounted) return;
    if (reply == null) {
      if (ref.read(incomingRingProvider(_call)).isClosed) _close();
      return;
    }
    final seller = ref.read(sessionProvider).user?.isSeller ?? false;
    final target = Routes.chatFor(seller: seller, roomId: _call.roomId);
    if (!reply.custom) ref.read(chatQuickReplyProvider.notifier).put(_call.roomId, reply.text);
    _decline();
    final navigator = rootNavigatorKey.currentContext;
    if (navigator != null && navigator.mounted) openRoute(navigator, target);
  }

  @override
  Widget build(BuildContext context) {
    if (!_call.isValid) return const Scaffold(backgroundColor: AppColors.callShade);
    final l = AppLocalizations.of(context);
    final ring = ref.watch(incomingRingProvider(_call));
    ref.listen(incomingRingProvider(_call).select((s) => s.phase), (_, next) {
      if (next != RingPhase.over) return;
      // Javobsiz / bekor qilingan — xabarni tinglovchi beradi ("Javobsiz
      // qo'ng'iroq — X"); boshqa qurilmada hal bo'lgan — jim.
      final reason = ref.read(incomingRingProvider(_call)).endReason;
      if (reason == null || reason == RingEndReason.gone) showSnack(context, l.callsEnded);
      _close();
    });

    final name = _call.isSupport ? l.callRingSupport : (ring.callerName.isNotEmpty ? ring.callerName : l.callsSomeone);
    final video = _call.isVideo;
    final kind = ring.isMeeting
        ? (video ? l.callsIncomingMeet : l.callsIncomingMeetAudio)
        : (video ? l.callsKindVideo : l.callsKindAudio);
    final ringing = ring.phase == RingPhase.ringing;
    final accepting = ring.phase == RingPhase.accepting;
    final error = ringing ? ring.error : null;
    // "Xabar" — shu chatga yozish (uchrashuv va yordam qo'ng'irog'ida yo'q).
    final canMessage = !ring.isMeeting && !_call.isSupport;
    final topic = ring.isMeeting && _call.title.isNotEmpty && _call.title != name ? _call.title : '';

    return PopScope(
      canPop: false,
      // Orqaga — rad etish (qabul qilinayotganda ham: join-token sekin
      // kelsa, foydalanuvchi qo'ng'iroqni rad eta oladi).
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _decline();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Theme(
          data: AppTheme.dark(),
          child: Scaffold(
            backgroundColor: AppColors.callShade,
            body: IncomingCallView(
              name: name,
              avatarName: _call.isSupport ? '' : ring.callerName,
              photoUrl: ring.avatarUrl,
              kind: kind,
              // Uchrashuv mavzusi — backend matni, ilova yozuvida.
              topic: topic.isEmpty ? '' : serverText(context, topic),
              error: error == null ? null : errorText(context, error),
              video: video,
              ringing: ringing,
              accepting: accepting,
              onDecline: _decline,
              onAccept: () => unawaited(_accept()),
              // "Xabar" — shu chatga yozish (uchrashuv va yordam qo'ng'irog'ida yo'q).
              onMessage: canMessage ? () => unawaited(_message()) : null,
              onNoCamera: () => unawaited(_accept(camera: false)),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Kamerasiz" qabul: o'sha qo'ng'iroq, lekin kamera yoqilmaydi — siyosatda
/// video o'chiq (`quality_policy.video_enabled: false`) va turi audio.
/// Suhbatdosh videosi ko'rinaveradi; kamerani keyin "Video" bilan yoqsa bo'ladi.
CallSession _audioOnly(CallSession s) => s.copyWith(
  callType: 'audio',
  raw: {
    ...s.raw,
    'quality_policy': {...dict(s.raw['quality_policy']), 'video_enabled': false},
  },
);
