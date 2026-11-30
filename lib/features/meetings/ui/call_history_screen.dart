import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_join_button.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_labels.dart';

/// «Qo'ng'iroqlar tarixi» (`MaterialPageRoute`, «Uchrashuvlar» sahifasidan) —
/// telefon jurnali kabi, kunlar bo'yicha: chiquvchi, qabul qilingan, rad
/// etilgan, javobsiz (va hozir davom etayotgan); video/audio va davomiylik.
/// Manba — o'sha `GET /calls/invited` ([meetingsProvider]; rad etgan va
/// chiqarilganlarim ham shu yerda).
///
/// Bosilsa: uchrashuv hozir davom etayotgan va qo'shilish mumkin bo'lsa —
/// qo'shilish ([joinMeeting]); aks holda — o'sha xonaning chati
/// (`Routes.chatFor`; chat hisobga yopiq bo'lsa `openRoute` aytadi).
class CallHistoryScreen extends ConsumerStatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  ConsumerState<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends ConsumerState<CallHistoryScreen> {
  /// Hozir ulanilayotgan qator (aylana).
  String? _joining;

  Future<void> _refresh() async {
    try {
      await ref.read(meetingsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  void _open(MeetingItem m, DateTime now) {
    if (MeetingRules.join(m, now).ok) {
      unawaited(
        joinMeeting(
          context,
          ref,
          m,
          onBusy: (b) {
            if (mounted) setState(() => _joining = b ? m.callId : null);
          },
        ),
      );
      return;
    }
    final seller = ref.read(sessionProvider).user?.isSeller ?? false;
    openRoute(context, Routes.chatFor(seller: seller, roomId: m.roomId));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(meetingsProvider);
    final Widget body;
    if (value.isLoading && !value.hasValue) {
      body = const _HistorySkeleton();
    } else if (value.hasError && !value.hasValue) {
      body = ErrorView(error: value.error, onRetry: () => ref.invalidate(meetingsProvider));
    } else {
      final s = value.requireValue;
      final items = MeetingRules.history(s.items);
      if (s.missing || items.isEmpty) {
        body = RefreshIndicator.adaptive(
          onRefresh: _refresh,
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: EmptyView(
                  icon: AppIcons.duoPhone,
                  title: s.missing ? l.meetingsUnavailableTitle : l.meetingsLogEmptyTitle,
                  message: s.missing ? l.meetingsUnavailableText : l.meetingsLogEmptyText,
                ),
              ),
            ),
          ),
        );
      } else {
        body = _list(context, items);
      }
    }
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.meetingsHistory, maxLines: 1)),
      ),
      body: body,
    );
  }

  Widget _list(BuildContext context, List<MeetingItem> items) {
    final l = AppLocalizations.of(context);
    final now = ref.read(meetingsClockProvider)();
    final me = ref.watch(sessionProvider.select((v) => v.user?.id ?? ''));
    final lang = Localizations.localeOf(context).toString();
    // Kunlar bo'yicha: sarlavha va bitta oq karta (qatorlar orasida 1 px
    // chiziq) — bildirishnomalar va buyurtmalardagi kun guruhlari kabi.
    final groups = <(String, List<Widget>)>[];
    String? day;
    for (final m in items) {
      final at = (m.startedAt ?? m.endedAt)?.toLocal();
      final key = at == null ? '' : '${at.year}-${at.month}-${at.day}';
      if (key != day) {
        day = key;
        groups.add((_dayLabel(l, at, now, lang), <Widget>[]));
      }
      groups.last.$2.add(
        _CallLogRow(
          key: ValueKey('log-${m.callId}'),
          item: m,
          me: me,
          now: now,
          busy: _joining == m.callId,
          onTap: _joining == null ? () => _open(m, now) : null,
        ),
      );
    }
    final line = Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6);
    final rows = <Widget>[
      for (final (label, logs) in groups) ...[
        _DayHeader(text: label),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, row) in logs.indexed) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, indent: 68, color: line),
                  row,
                ],
              ],
            ),
          ),
        ),
      ],
    ];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(0, 4, 0, 24 + bottom),
        children: rows,
      ),
    );
  }

  static String _dayLabel(AppLocalizations l, DateTime? at, DateTime now, String lang) {
    if (at == null) return '';
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(at.year, at.month, at.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return l.meetingsLogToday;
    if (diff == 1) return l.meetingsLogYesterday;
    return formatLongDate(at, lang);
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox(height: 8);
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: FitText(
          text,
          style: theme.textTheme.titleSmall!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
          minScale: 0.7,
        ),
      ),
    );
  }
}

/// Tarix qatori (kun kartasi ichida): tur belgisi (javobsiz — qizil belgi,
/// rad etilgan — kulrang, qolgani — ko'k), nom, tur · video/audio ·
/// davomiylik, o'ngda vaqt; hozir qo'shilish mumkin bo'lsa — o'ngda kamera
/// (telefon) belgisi (chap belgilar bilan bir xil ingichka chiziq), aks holda «›».
class _CallLogRow extends StatelessWidget {
  const _CallLogRow({
    super.key,
    required this.item,
    required this.me,
    required this.now,
    required this.busy,
    required this.onTap,
  });

  final MeetingItem item;
  final String me;
  final DateTime now;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final kind = MeetingRules.logKind(item, me);
    final color = switch (kind) {
      CallLogKind.missed => cs.error,
      CallLogKind.declined => cs.onSurfaceVariant,
      _ => cs.primary,
    };
    final name = MeetingLabels.title(l, item, me);
    final duration = kind == CallLogKind.outgoing || kind == CallLogKind.answered
        ? MeetingLabels.duration(l, item.seconds)
        : '';
    final at = item.startedAt ?? item.endedAt;
    // Tor ekran yoki katta matn — vaqt o'ngda emas, izoh qatorida (nomga joy).
    final mq = MediaQuery.of(context);
    final tight = mq.textScaler.scale(1) > 1.3 || mq.size.width < 360;
    final sub = [
      MeetingLabels.logKind(l, kind),
      // Bekor qilingan va muddati o'tgan uchrashuv — shu so'z bilan.
      if (item.callStatus == 'cancelled') l.meetingsCancelled,
      if (item.callStatus == 'expired') l.meetingsExpired,
      item.isAudio ? l.meetingsAudio : l.meetingsVideo,
      if (duration.isNotEmpty) duration,
      if (tight && at != null) formatTime(at),
    ].join(' · ');
    final joinable = MeetingRules.join(item, now).ok;
    return Semantics(
      button: true,
      hint: joinable ? (MeetingRules.rejoin(item, me) ? l.meetingsRejoin : l.meetingsJoin) : l.meetingsLogOpenChat,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 40,
                  child: Center(
                    child: busy
                        ? SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
                          )
                        : Icon(MeetingLabels.logIcon(kind), size: 24, color: color),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        name,
                        style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                        minScale: 0.6,
                      ),
                      const SizedBox(height: 2),
                      FitText(
                        sub,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                        minScale: 0.7,
                      ),
                    ],
                  ),
                ),
                if (at != null && !tight) ...[
                  const SizedBox(width: 12),
                  Text(
                    formatTime(at),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                if (joinable) ...[
                  const SizedBox(width: 8),
                  Icon(item.isAudio ? AppIcons.call : AppIcons.video, size: 20, color: cs.primary),
                ] else ...[
                  const SizedBox(width: 4),
                  Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    children: [
      const Skeleton(width: 80, height: 14),
      const SizedBox(height: 14),
      for (var i = 0; i < 6; i++) ...[
        const Row(
          children: [
            Skeleton(width: 32, height: 32, radius: 16),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Skeleton(width: 180, height: 14), SizedBox(height: 8), Skeleton(width: 120, height: 11)],
              ),
            ),
            SizedBox(width: 12),
            Skeleton(width: 40, height: 12),
          ],
        ),
        const SizedBox(height: 22),
      ],
    ],
  );
}
