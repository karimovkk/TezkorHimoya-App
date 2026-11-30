import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_actions.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';

/// Uchrashuvga qo'shilish (kartadagi tugma va tarix qatori uchun bitta yo'l):
/// shu qo'ng'iroq hozir ochiq bo'lsa — ekraniga qaytadi (qayta ulanmaydi);
/// aks holda join-token → qo'ng'iroq ekrani ([openCall]), tugagach ro'yxat
/// yangilanadi. Xato — qisqa xabar. [onBusy] — join-token kutilayotganda.
Future<void> joinMeeting(BuildContext context, WidgetRef ref, MeetingItem m, {ValueChanged<bool>? onBusy}) async {
  if (MeetingActions.inCall(ref.read(activeCallProvider), m.callId)) {
    ref.read(activeCallProvider.notifier).showScreen();
    return;
  }
  final l = AppLocalizations.of(context);
  onBusy?.call(true);
  CallSession session;
  try {
    session = await ref.read(meetingActionsProvider).join(m);
  } catch (e) {
    if (context.mounted) showErrorSnack(context, e);
    return;
  } finally {
    // Aylana faqat join-token olinguncha.
    if (context.mounted) onBusy?.call(false);
  }
  if (!context.mounted) return;
  if (!session.canJoin) {
    showSnack(context, l.meetingsJoinFailed);
    return;
  }
  await openCall(ref, session);
  // Uchrashuvdan chiqqach holat o'zgaradi (web `onEnd: refreshHistory`).
  if (context.mounted && ref.read(meetingsProvider.exists)) {
    try {
      await ref.read(meetingsProvider.notifier).refresh();
    } catch (_) {
      // Keyingi hodisa yoki qo'lda.
    }
  }
}

/// «Qo'shilish» / «Qayta kirish» tugmasi ([joinMeeting]). Shu qo'ng'iroq
/// hozir ochiq bo'lsa — «Qo'ng'iroqqa qaytish». Qo'shilib bo'lmasa
/// ([MeetingRules.join]) — chizilmaydi (sababi kartadagi holat qatorida).
/// Nomi "…" bilan kesilmaydi ([WideButton]).
class MeetingJoinButton extends ConsumerStatefulWidget {
  const MeetingJoinButton({
    super.key,
    required this.item,
    required this.now,
    this.label,
    this.kind = WideButtonKind.primary,
  });

  final MeetingItem item;
  final DateTime now;

  /// Bo'lmasa — «Qo'shilish» / «Qayta kirish».
  final String? label;
  final WideButtonKind kind;

  @override
  ConsumerState<MeetingJoinButton> createState() => _MeetingJoinButtonState();
}

class _MeetingJoinButtonState extends ConsumerState<MeetingJoinButton> {
  bool _busy = false;

  Future<void> _join() async {
    if (_busy) return;
    await joinMeeting(
      context,
      ref,
      widget.item,
      onBusy: (b) {
        if (mounted) setState(() => _busy = b);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = widget.item;
    final join = MeetingRules.join(m, widget.now);
    final inCall = MeetingActions.inCall(ref.watch(activeCallProvider), m.callId);
    // Qo'shilib bo'lmasa (hali ochilmagan, `can_start_now: false`) — tugma yo'q.
    if (!join.ok && !inCall) return const SizedBox.shrink();
    final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final label = inCall
        ? l.callsBackToCall
        : (widget.label ?? (MeetingRules.rejoin(m, me) ? l.meetingsRejoin : l.meetingsJoin));
    return WideButton(
      label: label,
      icon: m.isAudio ? AppIcons.callFill : AppIcons.videoFill,
      kind: widget.kind,
      busy: _busy,
      onPressed: _busy ? null : _join,
    );
  }
}
