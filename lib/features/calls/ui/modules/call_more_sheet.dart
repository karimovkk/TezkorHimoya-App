import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_limits.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_host_tools.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_people.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_background_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';

/// "Yana" oynasidan qaytgan tanlov yoki bajarilgan amal.
enum CallMoreResult {
  /// "Ishtirokchilar · N" — ro'yxat oynasi.
  people,

  /// "Odam qo'shish" — taklif oynasi.
  invite,

  /// "Fon effektlari" — xiralashtirish va virtual fon oynasi.
  background,

  /// "Hamma uchun tugatish".
  endAll,

  /// "O'zim chiqish" — uchrashuv qolganlar uchun davom etadi.
  leave,

  /// Pauza qo'yildi.
  paused,

  /// Davom ettirildi.
  resumed,

  /// Uchrashuv uzaytirildi.
  extended,

  /// Qisqa uzaytirish allaqachon ishlatilgan edi (409).
  freeSpent,

  /// Amal bu hisobga yopiq (403/404/405) — tugma olib tashlandi.
  gone,
}

/// "Yana" oynasini ochadi (qo'ng'iroq ustida, suzuvchi). null — yopildi.
Future<CallMoreResult?> showCallMoreSheet(BuildContext context, {required CallSession session, bool effects = false}) =>
    showCallFloatingSheet<CallMoreResult>(
      context,
      builder: (_) => CallMoreSheet(session: session, effects: effects),
    );

/// "Yana" — ishtirokchilar, taklif va tashkilotchi amallari (ruxsatlar bo'yicha;
/// web `CallRoom.tsx` telefon "more" oynasi va tashkilotchi tugmalari):
///
/// - hamma: "Ishtirokchilar · N";
/// - taklif ruxsati: "Odam qo'shish";
/// - tashkilotchi (`can_end`): "Pauza · 5 daqiqa" / "Davom ettirish",
///   "+3 daqiqa qo'shish" (bir marta; pauzada nofaol), "Hamma uchun tugatish";
/// - ko'p kishilik uchrashuv chaqiruvchisi: "O'zim chiqish".
///
/// Pauza va uzaytirish oynaning o'zida bajariladi (qatorda aylana);
/// muvaffaqiyatda oyna yopiladi, xato — qatorda (qayta bosish — qayta urinish).
class CallMoreSheet extends ConsumerStatefulWidget {
  const CallMoreSheet({super.key, required this.session, this.effects = false});

  final CallSession session;

  /// "Fon effektlari" qatori (telefon ko'tarsa va qo'ng'iroqda kamera bo'lishi mumkin bo'lsa).
  final bool effects;

  @override
  ConsumerState<CallMoreSheet> createState() => _CallMoreSheetState();
}

class _CallMoreSheetState extends ConsumerState<CallMoreSheet> {
  @override
  void initState() {
    super.initState();
    // Oldingi ochilishdan qolgan xato ko'rsatilmasin.
    Future.microtask(() {
      if (mounted) ref.read(callHostToolsProvider(widget.session).notifier).clearError();
    });
  }

  void _pop(CallMoreResult r) {
    if (mounted) Navigator.of(context).pop(r);
  }

  Future<void> _togglePause(bool paused) async {
    final r = await ref.read(callHostToolsProvider(widget.session).notifier).togglePause();
    if (r == CallHostResult.done) _pop(paused ? CallMoreResult.resumed : CallMoreResult.paused);
    if (r == CallHostResult.gone) _pop(CallMoreResult.gone);
  }

  Future<void> _extendFree() async {
    final r = await ref.read(callHostToolsProvider(widget.session).notifier).extendFree();
    switch (r) {
      case CallHostResult.done:
        _pop(CallMoreResult.extended);
      case CallHostResult.spent:
        _pop(CallMoreResult.freeSpent);
      case CallHostResult.gone:
        _pop(CallMoreResult.gone);
      case CallHostResult.busy || CallHostResult.failed:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final host = ref.watch(callHostViewProvider(widget.session));
    final tools = ref.watch(callHostToolsProvider(widget.session));
    final count = ref.watch(callPeopleProvider(widget.session).select((p) => p.count));
    String failure(CallHostAction a, String lead) {
      final e = tools.errorOf(a);
      return e == null ? '' : '$lead ${errorText(context, e)}';
    }

    final pausing = tools.isBusy(CallHostAction.pause) || tools.isBusy(CallHostAction.resume);
    final rows = <Widget>[
      CallSheetRow(
        icon: AppIcons.people,
        title: l.callRoomPeopleCount(count),
        chevron: true,
        onTap: () => _pop(CallMoreResult.people),
      ),
      if (host.canInvite)
        CallSheetRow(
          icon: AppIcons.personAdd,
          title: l.callRoomInvite,
          chevron: true,
          onTap: () => _pop(CallMoreResult.invite),
        ),
      if (widget.effects)
        CallSheetRow(
          key: const ValueKey('call-more-effects'),
          icon: AppIcons.effects,
          title: l.callBackgroundTitle,
          subtitle: callBackgroundName(l, ref.watch(callBackgroundProvider.select((b) => b.selected))),
          chevron: true,
          onTap: () => _pop(CallMoreResult.background),
        ),
      if (host.showPause)
        CallSheetRow(
          icon: host.paused ? AppIcons.playFill : AppIcons.pauseCircle,
          title: host.paused ? l.callRoomResume : l.callRoomPause(CallLimits.pauseMinutes),
          subtitle: host.paused ? l.callRoomResumeHint : l.callRoomPauseHint,
          error: host.paused
              ? failure(CallHostAction.resume, l.callRoomResumeError)
              : failure(CallHostAction.pause, l.callRoomPauseError),
          busy: pausing,
          onTap: () => unawaited(_togglePause(host.paused)),
        ),
      if (host.freeOffered)
        CallSheetRow(
          icon: AppIcons.addCircle,
          title: l.callRoomFreeExtend(host.freeMinutes),
          subtitle: host.paused ? l.callRoomExtendPaused : l.callRoomFreeExtendHint,
          error: failure(CallHostAction.freeExtend, l.callRoomExtendError),
          busy: tools.isBusy(CallHostAction.freeExtend),
          onTap: host.paused ? null : () => unawaited(_extendFree()),
        ),
      if (host.canEnd)
        CallSheetRow(
          icon: AppIcons.callEnd,
          title: l.callRoomEndAll,
          subtitle: l.callRoomEndAllHint,
          danger: true,
          onTap: () => _pop(CallMoreResult.endAll),
        ),
      if (host.caller && host.multiParty)
        CallSheetRow(
          icon: AppIcons.logout,
          title: l.callRoomLeave,
          subtitle: l.callRoomLeaveHint,
          onTap: () => _pop(CallMoreResult.leave),
        ),
    ];
    return CallFloatingSheet(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 8), child: CallSheetHeader(l.callRoomMore)),
            for (final (i, row) in rows.indexed) ...[if (i > 0) const CallSheetDivider(), row],
          ],
        ),
      ),
    );
  }
}
