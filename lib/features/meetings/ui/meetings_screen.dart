import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/call_permissions.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_actions.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/call_history_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_new_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_card.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_skeleton.dart';

/// «Uchrashuvlar» (advokat va yurist; 2026-11-23, web `MeetingLauncher.tsx` —
/// faqat funksiyalar, dizayn — advokat v3 uslubida):
/// - tepada (bo'lsa) «Uchrashuv davom etmoqda — qaytasizmi?» kartasi — men
///   chiqib ketgan faol uchrashuv ([MeetingRules.resumable]);
/// - «Yangi uchrashuv» (tashkilotchilik huquqi bo'lsa va backend rad
///   etmagan bo'lsa) — [MeetingNewScreen]; huquqi yo'q advokat va yuristda
///   (tashqi advokat, 2026-11-21 — `meetings.manage` yo'q) o'rnida bir
///   qatorlik izoh: mijoz bilan qo'ng'iroq to'langan buyurtma chatidan;
/// - kapsula filtr (bitta qator): «Hammasi» · Faol · Rejalashtirilgan ·
///   O'tgan (sonlari bilan). Kirishda doim «Hammasi» (2026-11-24, egasi:
///   "avtomatik filtr yonishi kerak emas"): guruhlar — Faol, Rejalashtirilgan,
///   O'tgan (sarlavhasi va soni bilan, bo'sh guruh chizilmaydi). Filtr
///   almashganda ro'yxat silliq almashadi ([FilterSwitcher]); filtrda
///   uchrashuv yo'q — glifli karta;
/// - faol/rejalashtirilgan — to'liq karta, holat qatori va «Qo'shilish» /
///   «Qayta kirish» (join-token → qo'ng'iroq; tashkilotchi — `caller_user_id`
///   men bo'lsam); o'tgan — ixcham karta;
/// - rad etgan va chiqarilgan uchrashuvlarim ko'rsatilmaydi (tarixda — bor);
/// - sarlavhada «Qo'ng'iroqlar tarixi» ([CallHistoryScreen]).
///
/// Yangilanish — [meetingsProvider] (hodisalar, rejalashtirilgan boshlanish),
/// ilovaga qaytganda va pastga tortib. Tasdiqlanmagan hisobda bo'lim yopiq
/// (so'rov yuborilmaydi).
class MeetingsScreen extends ConsumerWidget {
  const MeetingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final open = ref.watch(meetingsOpenProvider);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.meetingsTitle, maxLines: 1)),
        actions: [
          if (open)
            IconButton(
              tooltip: l.meetingsHistory,
              icon: const Icon(AppIcons.history),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CallHistoryScreen())),
            ),
          const HelpAction(),
          const SizedBox(width: 4),
        ],
      ),
      body: open ? const _MeetingsBody() : EmptyView(icon: AppIcons.duoLock, message: l.meetingsClosed),
    );
  }
}

class _MeetingsBody extends ConsumerStatefulWidget {
  const _MeetingsBody();

  @override
  ConsumerState<_MeetingsBody> createState() => _MeetingsBodyState();
}

class _MeetingsBodyState extends ConsumerState<_MeetingsBody> {
  /// Tanlangan filtr; null — «Hammasi» (kirishda).
  MeetingFilter? _filter;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    // Ilovaga qaytganda (web: sahifa ko'ringanda) — qayta o'qiladi.
    _life = AppLifecycleListener(
      onResume: () => unawaited(ref.read(meetingsProvider.notifier).refresh().catchError((_) {})),
    );
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(meetingsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _create() async {
    final started = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const MeetingNewScreen()));
    if (started == true && mounted) {
      // Yangi uchrashuv ko'rinsin: "O'tgan" yoki "Rejalashtirilgan"da turgan bo'lsa — «Hammasi».
      if (_filter != MeetingFilter.active) setState(() => _filter = null);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final host = ref.watch(callHostAllowedProvider) && !ref.watch(meetingHostRefusedProvider);
    // Tashqi advokat (2026-11-21, MOBILE §6): uchrashuv ocholmaydi — qo'ng'iroq
    // faqat to'langan buyurtma chatida, shu mijoz bilan. Bir qatorlik izoh.
    final orderCallsOnly = !host && ref.watch(sessionProvider.select((s) => s.isSeller));
    final value = ref.watch(meetingsProvider);
    if (value.isLoading && !value.hasValue) return MeetingListSkeleton(button: host);
    if (value.hasError && !value.hasValue) {
      return ErrorView(error: value.error, onRetry: () => ref.invalidate(meetingsProvider));
    }
    final s = value.requireValue;
    // Ro'yxat ustida — och ko'k (kartalardagi «Qo'shilish» asosiy); bo'sh holatda — asosiy.
    Widget newButton({bool primary = false}) => WideButton(
      label: l.meetingsNew,
      icon: AppIcons.add,
      kind: primary ? WideButtonKind.primary : WideButtonKind.tonal,
      onPressed: () => unawaited(_create()),
    );
    if (s.missing) {
      return _Scroll(
        onRefresh: _refresh,
        child: EmptyView(
          icon: AppIcons.duoVideo,
          title: l.meetingsUnavailableTitle,
          message: l.meetingsUnavailableText,
          action: OutlinedButton.icon(
            onPressed: () => unawaited(_refresh()),
            icon: const Icon(AppIcons.refresh, size: 18),
            label: Text(l.commonRetry),
          ),
        ),
      );
    }
    final visible = s.items.where(MeetingRules.visible).toList();
    if (visible.isEmpty) {
      return _Scroll(
        onRefresh: _refresh,
        child: EmptyView(
          icon: AppIcons.duoVideo,
          title: l.meetingsEmptyTitle,
          message: l.meetingsEmptyText,
          action: host
              ? ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: newButton(primary: true))
              : (orderCallsOnly
                    ? ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: const _OrderCallsHint())
                    : null),
        ),
      );
    }
    final now = ref.read(meetingsClockProvider)();
    final me = ref.watch(sessionProvider.select((v) => v.user?.id ?? ''));
    final filter = _filter;
    final groups = {for (final f in MeetingFilter.values) f: MeetingRules.group(s.items, f)};
    final total = groups.values.fold(0, (n, g) => n + g.length);
    final current = ref.watch(activeCallProvider.select((c) => c?.session.sessionId));
    final resume = MeetingRules.resumable(
      s.items,
      currentCallId: current,
      recordCallId: ref.read(meetingActionsProvider).recordCallId(),
    );
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottom),
        children: [
          if (resume != null) ...[
            MeetingResumeCard(key: ValueKey('resume-${resume.callId}'), item: resume, now: now, me: me),
            const SizedBox(height: 16),
          ],
          if (host) ...[
            newButton(),
            const SizedBox(height: 16),
          ] else if (orderCallsOnly) ...[
            const _OrderCallsHint(),
            const SizedBox(height: 14),
          ],
          LayoutBuilder(
            builder: (context, c) {
              List<CapsuleFilter<MeetingFilter?>> items({required bool counts}) => [
                CapsuleFilter<MeetingFilter?>(value: null, label: l.commonAll, count: counts ? total : null),
                for (final f in MeetingFilter.values)
                  CapsuleFilter<MeetingFilter?>(
                    value: f,
                    label: _label(l, f),
                    count: counts ? groups[f]!.length : null,
                  ),
              ];
              // Juda tor joyda (320 pt, katta matn) bitta kapsula son bilan
              // sig'masa — sonlarsiz (nom bo'linmasin).
              final tight = CapsuleFilterBar.defaultPaddings.last;
              final fits = items(counts: true)
                  .every((i) => CapsuleFilterBar.rowWidth(context, [i], tight) <= c.maxWidth);
              return CapsuleFilterBar<MeetingFilter?>(
                key: const ValueKey('meetings-filters'),
                value: filter,
                semanticLabel: l.meetingsTitle,
                onChanged: (f) => setState(() => _filter = f),
                items: items(counts: fits),
              );
            },
          ),
          const SizedBox(height: 12),
          FilterSwitcher(
            filterKey: filter ?? 'all',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: filter == null
                  ? [
                      for (final f in MeetingFilter.values)
                        if (groups[f]!.isNotEmpty) ...[
                          _GroupHead(title: _label(l, f), count: groups[f]!.length, image: _glyph(f)),
                          for (final m in groups[f]!) ...[_card(m, me, now), const SizedBox(height: 12)],
                        ],
                    ]
                  : [
                      if (groups[filter]!.isEmpty)
                        _EmptyCard(
                          image: _glyph(filter),
                          text: switch (filter) {
                            MeetingFilter.active => l.meetingsEmptyActive,
                            MeetingFilter.scheduled => l.meetingsEmptyScheduled,
                            MeetingFilter.past => l.meetingsEmptyPast,
                          },
                        )
                      else
                        for (final m in groups[filter]!) ...[_card(m, me, now), const SizedBox(height: 12)],
                    ],
            ),
          ),
        ],
      ),
    );
  }

  static String _label(AppLocalizations l, MeetingFilter f) => switch (f) {
    MeetingFilter.active => l.meetingsFilterActive,
    MeetingFilter.scheduled => l.meetingsFilterScheduled,
    MeetingFilter.past => l.meetingsFilterPast,
  };

  /// Guruh glifi: faol — video, rejalashtirilgan — kalendar, o'tgan — tarix.
  static String _glyph(MeetingFilter f) => switch (f) {
    MeetingFilter.active => 'assets/images/glyphs/video.png',
    MeetingFilter.scheduled => 'assets/images/glyphs/calendar.png',
    MeetingFilter.past => 'assets/images/glyphs/history.png',
  };

  Widget _card(MeetingItem m, String me, DateTime now) => MeetingRules.groupOf(m) == MeetingFilter.past
      ? MeetingPastCard(key: ValueKey('past-${m.callId}'), item: m, me: me, now: now)
      : MeetingCard(key: ValueKey('card-${m.callId}'), item: m, me: me, now: now);
}

/// "Yangi uchrashuv" o'rnidagi bir qatorlik izoh (tashqi advokat va yurist):
/// mijoz bilan qo'ng'iroq to'langan buyurtma chatidan boshlanadi. Kulrang
/// matn, ko'k belgi — tugma emas.
class _OrderCallsHint extends StatelessWidget {
  const _OrderCallsHint();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(AppIcons.info, size: 18, color: cs.primary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l.meetingsOrderCallsHint,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bo'sh holat — pastga tortib yangilanadi.
class _Scroll extends StatelessWidget {
  const _Scroll({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (c.maxHeight - bottom).clamp(0.0, double.infinity)),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// «Hammasi» ichidagi guruh sarlavhasi: glif va "Faol · 2" (son nomga
/// bo'linmas bo'shliq bilan yopishadi).
class _GroupHead extends StatelessWidget {
  const _GroupHead({required this.title, required this.count, required this.image});

  final String title;
  final int count;
  final String image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 10),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            TintedGlyph(image: image, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: FitText(
                '$title\u00A0· $count',
                minScale: 0.6,
                style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filtrda uchrashuv yo'q — glifli oq karta (yolg'iz matn emas).
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.image, required this.text});

  final String image;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: TintedGlyph(image: image, size: 46)),
          const SizedBox(height: 12),
          FitText(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}
