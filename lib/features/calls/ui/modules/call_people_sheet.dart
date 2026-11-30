import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_host_tools.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_people.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';

/// "Ishtirokchilar" oynasidan qaytgan tanlov.
enum CallPeopleResult {
  /// "Odam qo'shish" — taklif oynasi ochilsin.
  invite,
}

/// "Ishtirokchilar · N" oynasini ochadi.
Future<CallPeopleResult?> showCallPeopleSheet(BuildContext context, {required CallSession session}) =>
    showCallFloatingSheet<CallPeopleResult>(context, builder: (_) => CallPeopleSheet(session: session));

/// Ishtirokchilar (web `CallRoom.tsx` "people" paneli): holat — Tashkilotchi,
/// Ulandi (gapirayotgani — "Gapirmoqda", avatar atrofida ko'k halqa), Taklif
/// qilingan; oxirida xira — Chiqdi, Rad etdi, Chiqarilgan. Mikrofon holati
/// o'ngda.
///
/// Tashkilotchi amallari (ruxsat bo'lsa, o'zi va boshqa tashkilotchidan
/// tashqari): "Ovozini o'chirish / yoqish" va "Chiqarish" (shu oynaning
/// o'zida tasdiqlanadi). 403 olgan amal tugmasi yo'qoladi.
class CallPeopleSheet extends ConsumerStatefulWidget {
  const CallPeopleSheet({super.key, required this.session});

  final CallSession session;

  @override
  ConsumerState<CallPeopleSheet> createState() => _CallPeopleSheetState();
}

class _CallPeopleSheetState extends ConsumerState<CallPeopleSheet> {
  /// Chiqarish tasdiqlanmoqda (shu odam).
  CallPerson? _confirm;

  /// Amal yopildi (403) — qisqa izoh.
  bool _gone = false;

  CallHostToolsController get _tools => ref.read(callHostToolsProvider(widget.session).notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) _tools.clearError();
    });
  }

  Future<void> _mute(CallPerson p) async {
    setState(() => _gone = false);
    final r = await _tools.setMic(p.userId, enabled: !p.micOn);
    if (mounted && r == CallHostResult.gone) setState(() => _gone = true);
  }

  Future<void> _remove(CallPerson p) async {
    final r = await _tools.remove(p.userId);
    if (!mounted) return;
    setState(() {
      _confirm = null;
      _gone = r == CallHostResult.gone;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final view = ref.watch(callPeopleProvider(widget.session));
    final host = ref.watch(callHostViewProvider(widget.session));
    final tools = ref.watch(callHostToolsProvider(widget.session));
    final confirm = _confirm;
    if (confirm != null) {
      final name = confirm.name.isNotEmpty ? confirm.name : l.callsSomeone;
      final error = tools.errorOf(CallHostAction.remove);
      return CallFloatingSheet(
        handle: false,
        child: CallSheetBody(
          icon: AppIcons.personOff,
          danger: true,
          title: l.callRoomRemoveTitle(name),
          lead: l.callRoomRemoveLead,
          error: error == null ? '' : errorText(context, error),
          busy: tools.isBusy(CallHostAction.remove),
          confirmLabel: l.callRoomRemove,
          onConfirm: () => unawaited(_remove(confirm)),
          cancelLabel: l.commonBack,
          onCancel: () => setState(() => _confirm = null),
        ),
      );
    }
    final error = tools.errorOf(CallHostAction.mute) ?? tools.errorOf(CallHostAction.remove);
    final note = _gone
        ? l.callRoomActionGone
        : (error == null ? '' : '${l.callRoomActionFailed} ${errorText(context, error)}');
    final Widget list;
    if (view.people.isEmpty && !view.loaded) {
      list = const _Skeleton();
    } else if (view.people.isEmpty) {
      list = Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(l.callRoomPeopleEmpty, textAlign: TextAlign.center, style: CallSheetText.lead()),
      );
    } else {
      list = ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: view.people.length,
        separatorBuilder: (_, _) => const CallSheetDivider(indent: 60),
        itemBuilder: (_, i) {
          final p = view.people[i];
          return CallPersonRow(
            person: p,
            onMute: p.canMute ? () => unawaited(_mute(p)) : null,
            onRemove: p.canKick ? () => setState(() => _confirm = p) : null,
          );
        },
      );
    }
    return CallFloatingSheet(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
            child: CallSheetHeader(l.callRoomPeopleCount(view.count)),
          ),
          if (host.canInvite) ...[
            CallSheetButton(
              label: l.callRoomInvite,
              icon: AppIcons.personAdd,
              kind: CallSheetButtonKind.glass,
              onPressed: () => Navigator.of(context).pop(CallPeopleResult.invite),
            ),
            const SizedBox(height: 8),
          ],
          if (note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  note,
                  textAlign: TextAlign.center,
                  style: CallSheetText.small(alpha: 1, color: _gone ? AppColors.callOnDark : AppColors.callMissed),
                ),
              ),
            ),
          Flexible(child: list),
        ],
      ),
    );
  }
}

/// Ishtirokchi qatori: avatar (gapirayotgan bo'lsa — ko'k halqa), ism va
/// holat, o'ngda mikrofon; tashkilotchi amallari — ostida kapsula tugmalar.
class CallPersonRow extends StatelessWidget {
  const CallPersonRow({super.key, required this.person, this.onMute, this.onRemove});

  final CallPerson person;

  /// null — ovozsiz qilish ruxsati yo'q.
  final VoidCallback? onMute;

  /// null — chiqarish ruxsati yo'q.
  final VoidCallback? onRemove;

  static String statusOf(AppLocalizations l, CallPerson p) => switch (p.state) {
    CallPersonState.host => p.speaking ? '${l.callRoomHost} · ${l.callRoomStatusSpeaking}' : l.callRoomHost,
    CallPersonState.live => p.speaking ? l.callRoomStatusSpeaking : l.callRoomStatusLive,
    CallPersonState.invited => l.callRoomStatusInvited,
    CallPersonState.left => l.callRoomStatusLeft,
    CallPersonState.declined => l.callRoomStatusDeclined,
    CallPersonState.removed => l.callRoomStatusRemoved,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = person;
    final out = p.state.out;
    final name = p.name.isNotEmpty ? p.name : l.callsSomeone;
    final shown = p.me ? l.callRoomYouSuffix(name) : name;
    final micLabel = p.micOn ? l.callRoomMicOn : l.callsMicOff;
    final actions = [
      if (onMute != null)
        _ActionPill(
          label: p.micOn ? l.callRoomMute : l.callRoomUnmute,
          icon: p.micOn ? AppIcons.micOff : AppIcons.mic,
          busy: p.busy,
          onTap: onMute,
        ),
      if (onRemove != null)
        _ActionPill(label: l.callRoomRemove, icon: AppIcons.personOff, danger: true, onTap: p.busy ? null : onRemove),
    ];
    return Opacity(
      opacity: out ? 0.5 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: 4),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.speaking ? AppColors.callBlueOnDark : AppColors.callOnDark.withValues(alpha: 0),
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: CallAvatar(name: name, photoUrl: p.avatarUrl, size: 40, reserve: false, dim: out),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Uzun ism (familiya, otasining ismi) — so'z bo'linmaydi.
                      FitText(
                        shown,
                        minScale: 0.5,
                        style: const TextStyle(
                          fontFamily: AppText.body,
                          fontSize: 16.5,
                          height: 1.28,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: AppColors.callOnDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        statusOf(l, p),
                        style: CallSheetText.small(
                          alpha: p.speaking ? 1 : 0.6,
                          color: p.speaking ? AppColors.callBlueOnDark : AppColors.callOnDark,
                        ),
                      ),
                    ],
                  ),
                ),
                if (p.connected && !out)
                  SizedBox(
                    width: 44,
                    child: Tooltip(
                      message: micLabel,
                      child: Semantics(
                        label: micLabel,
                        excludeSemantics: true,
                        child: Icon(
                          p.micOn ? AppIcons.mic : AppIcons.micOff,
                          size: 22,
                          color: AppColors.callOnDark.withValues(alpha: p.micOn ? 0.9 : 0.5),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // Amallar avatar ostidan boshlanadi — 393 pt da ikkalasi bir qatorda.
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 8),
                child: Wrap(spacing: 8, runSpacing: 8, children: actions),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.icon,
    required this.onTap,
    this.danger = false,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.callMissed : AppColors.callOnDark;
    return Semantics(
      button: true,
      enabled: onTap != null && !busy,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.callOnDark.withValues(alpha: 0.1),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy)
                  const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.callOnDark),
                  )
                else
                  Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppText.body,
                      fontSize: 14.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: fg,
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

/// Ro'yxat yuklanmoqda (skelet).
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            children: [
              const Skeleton(width: 44, height: 44, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 150.0 - i * 20, height: 14),
                    const SizedBox(height: 8),
                    const Skeleton(width: 80, height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
