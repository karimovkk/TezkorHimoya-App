import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_detail_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_actions.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Uchrashuvga kirish" tugmasi: join-token olinadi va qo'ng'iroq ekrani
/// ochiladi; qo'ng'iroqdan chiqqach ro'yxat va tafsilot yangilanadi. Faqat
/// qo'ng'iroq va xona id lari bo'lsa ko'rsatiladi (`UrgentRules.joinable`).
///
/// 2026-11-21 (advokat v3 "A"): to'liq enli [WideButton] — nomi "…" bilan
/// kesilmaydi; audio qo'ng'iroqda telefon, videoda kamera belgisi; ulanish
/// paytida belgi o'rnida aylana. [compact] — ro'yxat kartasida (46 pt);
/// [kind] — ko'k (asosiy) yoki och ko'k (ikkinchi darajali). Ulanish mantig'i
/// o'zgarmagan.
///
/// Web: `UrgentAssignedPanel.tsx` (join tugmasi → `CallRoom`).
class UrgentJoinButton extends ConsumerStatefulWidget {
  const UrgentJoinButton({super.key, required this.request, this.compact = false, this.kind = WideButtonKind.primary});

  final AssignedUrgent request;
  final bool compact;
  final WideButtonKind kind;

  @override
  ConsumerState<UrgentJoinButton> createState() => _UrgentJoinButtonState();
}

class _UrgentJoinButtonState extends ConsumerState<UrgentJoinButton> {
  bool _busy = false;

  /// Shu so'rovning qo'ng'irog'i hozir davom etmoqda (kichraytirilgan bo'lsa ham).
  bool _inCall(ActiveCall? c) =>
      c != null && widget.request.callId.isNotEmpty && c.session.sessionId == widget.request.callId;

  Future<void> _join() async {
    if (_busy) return;
    // Qo'ng'iroq davom etmoqda — ekraniga qaytiladi (qayta ulanilmaydi).
    if (_inCall(ref.read(activeCallProvider))) {
      ref.read(activeCallProvider.notifier).showScreen();
      return;
    }
    final l = AppLocalizations.of(context);
    final r = widget.request;
    final title = [
      WorkLabels.urgentKind(l, r.serviceKind, fallback: r.serviceTitle),
      r.workId,
    ].where((s) => s.isNotEmpty).join(' · ');
    setState(() => _busy = true);
    CallSession session;
    try {
      session = await ref.read(urgentActionsProvider).join(r, title: title);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
      return;
    } finally {
      // Aylana faqat join-token olinguncha: qo'ng'iroq kichraytirilsa tugma
      // "Qo'ng'iroqqa qaytish" bo'ladi, qotib qolmaydi.
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (!session.canJoin) {
      showSnack(context, l.sellerWorkUrgentJoinFailed);
      return;
    }
    await openCall(ref, session);
    // Uchrashuvdan chiqqach yozuv odatda o'zgaradi (web `onEnd: load`).
    if (mounted) await _refreshAfterCall(r.id);
  }

  Future<void> _refreshAfterCall(String id) async {
    try {
      if (ref.read(assignedUrgentProvider.exists)) await ref.read(assignedUrgentProvider.notifier).refresh();
      if (mounted && ref.read(assignedUrgentDetailProvider(id).exists)) {
        await ref.read(assignedUrgentDetailProvider(id).notifier).refresh();
      }
    } catch (_) {
      // Yangilash keyinroq (hodisa yoki qo'lda).
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final audio = widget.request.callChannel == 'audio';
    final inCall = _inCall(ref.watch(activeCallProvider));
    return WideButton(
      label: inCall ? l.callsBackToCall : l.sellerWorkUrgentJoinMeeting,
      icon: audio ? AppIcons.callFill : AppIcons.videoFill,
      kind: widget.kind,
      height: widget.compact ? 46 : null,
      busy: _busy,
      onPressed: _busy ? null : _join,
    );
  }
}
