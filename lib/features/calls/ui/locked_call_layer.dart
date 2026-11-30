import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_actions.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_view.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/waiting_call_capsule.dart';

/// Qulf USTIDAGI qo'ng'iroq (egasi qarori 2026-11-21: ilova qulfi yoqilgan
/// bo'lsa kiruvchi qo'ng'iroq qulf ustida chiqadi — faqat javob berish va
/// qo'ng'iroq tugmalari, ma'lumotlar qulf ortida qoladi). `app.dart` ilova
/// qulfi paneli ustiga (`AppLockGate.callLayer`) va Android'da telefon qulfi
/// ustida ochilgan ilovada (to'liq ekranli qo'ng'iroq) butun ilova ustiga qo'yadi.
///
/// - Jiringlash ([ringingCallProvider]) — to'liq ekran: avatar, ism, turi,
///   qizil "Rad etish" va yashil "Qabul qilish" (ilova ichidagi sahifadagidek;
///   "Xabar" va "Kamerasiz" yo'q — chat qulf ortida);
/// - davom etayotgan qo'ng'iroq ([activeCallProvider]) — audio ko'rinishi:
///   holat va vaqt, Karnay · Video · Ovozsiz / · Tugatish · "Qulfni ochish"
///   ([onUnlock]: ilova qulfida — PIN klaviatura, telefon qulfida — tizim
///   qulfini ochish). Chat, "Kichraytirish", kapsula yo'q. Yozib olish:
///   "yozib olinmoqda" kapsulasi va menga kelgan rozilik/ruxsat kartasi
///   (javob berish mumkin); boshlash/to'xtatish tugmasi yo'q;
/// - qo'ng'iroq paytida kelgan ikkinchi qo'ng'iroq — tepada karta ("Rad etish"
///   va "Qabul qilish · hozirgisi tugaydi").
///
/// Qatlam navigator va Overlay dan tashqarida: dialog, pastki oyna va tooltip
/// ishlatilmaydi (ovoz chiqishi — tanlov oynasisiz almashadi).
class LockedCallLayer extends ConsumerWidget {
  const LockedCallLayer({super.key, required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeCallProvider);
    final ringing = ref.watch(ringingCallProvider);
    final waiting = ref.watch(waitingCallProvider);
    final Widget body;
    if (active != null) {
      body = _LockedActiveCall(key: ValueKey('call-${active.id}'), session: active.session, onUnlock: onUnlock);
    } else if (ringing != null) {
      body = _LockedIncoming(key: ValueKey('ring-${ringing.call.callId}'), call: ringing.call);
    } else {
      body = _LockedIdle(onUnlock: onUnlock);
    }
    final duration = motionDurationOf(context, const Duration(milliseconds: 260));
    // Qatlam to'liq qoplaydi: bo'sh joyga bosish ham ostidagi panelga
    // (ilovaga) o'tmaydi.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: AppTheme.dark(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          child: Material(
            color: AppColors.callShade,
            child: Stack(
              fit: StackFit.expand,
              children: [
                body,
                if (active != null && waiting != null)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 4,
                    left: 8,
                    right: 8,
                    child: AnimatedSwitcher(
                      duration: duration,
                      child: WaitingCallCapsule(
                        key: ValueKey(waiting.call.callId),
                        waiting: waiting,
                        onDecline: ref.read(waitingCallProvider.notifier).decline,
                        onAccept: () => unawaited(ref.read(waitingCallProvider.notifier).endAndAccept()),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kiruvchi qo'ng'iroq qulf ustida: faqat "Rad etish" va "Qabul qilish".
class _LockedIncoming extends ConsumerWidget {
  const _LockedIncoming({super.key, required this.call});

  final IncomingCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ring = ref.watch(incomingRingProvider(call));
    final name = call.isSupport ? l.callRingSupport : (ring.callerName.isNotEmpty ? ring.callerName : l.callsSomeone);
    final kind = ring.isMeeting
        ? (call.isVideo ? l.callsIncomingMeet : l.callsIncomingMeetAudio)
        : (call.isVideo ? l.callsKindVideo : l.callsKindAudio);
    final ringing = ring.phase == RingPhase.ringing;
    final topic = ring.isMeeting && call.title.isNotEmpty && call.title != name ? call.title : '';
    final error = ringing ? ring.error : null;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: IncomingCallView(
        name: name,
        avatarName: call.isSupport ? '' : ring.callerName,
        photoUrl: ring.avatarUrl,
        kind: kind,
        topic: topic.isEmpty ? '' : serverText(context, topic),
        error: error == null ? null : errorText(context, error),
        video: call.isVideo,
        ringing: ringing,
        accepting: ring.phase == RingPhase.accepting,
        tooltips: false,
        onDecline: () => declineIncoming(ref, call),
        // Qo'ng'iroq ekrani qulf ostida ochiladi; qulf ustida — shu qatlam.
        onAccept: () => unawaited(answerIncoming(ref, call, instant: true)),
      ),
    );
  }
}

/// Davom etayotgan qo'ng'iroq qulf ustida — audio ko'rinishi (qo'ng'iroq
/// ekranidagi bilan bir xil), faqat qo'ng'iroq tugmalari.
class _LockedActiveCall extends ConsumerStatefulWidget {
  const _LockedActiveCall({super.key, required this.session, required this.onUnlock});

  final CallSession session;
  final VoidCallback onUnlock;

  @override
  ConsumerState<_LockedActiveCall> createState() => _LockedActiveCallState();
}

class _LockedActiveCallState extends ConsumerState<_LockedActiveCall> {
  /// Qo'ng'iroq tugagan payt (davomiylik qotadi).
  DateTime? _endedAt;

  /// Quloqchin ulanganda karnay tanlangan (majburlangan).
  bool _speakerForced = false;

  NotifierProvider<CallController, CallViewState> get _provider => callControllerProvider(widget.session);

  @override
  void initState() {
    super.initState();
    if (ref.read(_provider).phase == CallPhase.ended) _endedAt = DateTime.now();
  }

  /// Quloqchin ulangan: karnay ↔ quloqchin (tanlov oynasisiz — Overlay yo'q).
  Future<void> _toggleRoute() async {
    final ctrl = ref.read(_provider.notifier);
    final speaker = !_speakerForced;
    if (ref.read(_provider).speakerOn != speaker) await ctrl.toggleSpeaker();
    await forceCallSpeaker(speaker);
    if (mounted) setState(() => _speakerForced = speaker);
  }

  /// Ulanib bo'lmagan qo'ng'iroqni tugatish ("Aloqa uzildi" → "Tugatish").
  void _close() {
    ref.read(_provider.notifier).leaveFailed();
    ref.read(activeCallProvider.notifier).finish(widget.session);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(_provider);
    final headset = ref.watch(callHeadsetProvider).value ?? const CallHeadset();
    final info = ref.watch(callMetaProvider(widget.session));
    final photos = <String, String>{
      for (final p in info?.participants ?? const [])
        if (p.userId.isNotEmpty && p.avatarUrl.isNotEmpty) p.userId: p.avatarUrl,
    };
    ref.listen(_provider.select((v) => v.phase), (_, next) {
      if (next == CallPhase.ended) _endedAt ??= DateTime.now();
    });
    ref.listen(callHeadsetProvider.select((v) => v.value?.connected ?? false), (_, connected) {
      if (!connected && _speakerForced) setState(() => _speakerForced = false);
    });
    final ctrl = ref.read(_provider.notifier);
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
      toast: null,
      onMic: ctrl.toggleMic,
      onCamera: ctrl.toggleCamera,
      onSwitchCamera: ctrl.switchCamera,
      onSpeaker: ctrl.toggleSpeaker,
      onRoute: () => unawaited(_toggleRoute()),
      onHangUp: () => unawaited(ctrl.hangUp()),
      onMinimize: widget.onUnlock,
      onChat: null,
      onRetry: () => unawaited(ctrl.retry()),
      onClose: _close,
      // Yozib olish qulf ustida: kim yozayotgani ko'rinadi, menga kelgan
      // rozilik/ruxsat so'roviga javob beriladi (boshlash, to'xtatish,
      // ulashish — qulf ochilgach).
      recIntents: ctrl.recIntents,
    );
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: CallAudioLayout(view: view, locked: true, onUnlock: widget.onUnlock),
    );
  }
}

/// Qo'ng'iroq tugagan, telefon qulfi ustida ilova hali ochiq (tizim uni bir
/// lahzada qulf ortiga o'tkazadi): faqat fon va "Qulfni ochish" — ma'lumot
/// ko'rinmaydi.
class _LockedIdle extends StatelessWidget {
  const _LockedIdle({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const CallBackdrop(dim: true),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 34),
              child: RingActionButton(
                label: l.callsUnlock,
                icon: AppIcons.lockOpen,
                size: CallControls.buttonSize,
                tooltip: false,
                onPressed: onUnlock,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ilova qulfi paneli tepasida (qatlam yig'ilganda — PIN kiritilayotganda):
/// «Qo'ng'iroqqa qaytish · 03:12» — bosilsa qo'ng'iroq yana qulf ustida.
class LockedCallReturnPill extends ConsumerWidget {
  const LockedCallReturnPill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeCallProvider);
    if (active == null) return const SizedBox(width: double.infinity);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: CallReturnPill(session: active.session, onTap: onTap),
    );
  }
}
