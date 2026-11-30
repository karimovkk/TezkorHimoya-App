import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_join_button.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_labels.dart';

/// Faol yoki rejalashtirilgan uchrashuv kartasi (advokat v3 uslubi — oq
/// karta, fonsiz belgi, bitta asosiy tugma): nom (to'liq, "…" yo'q),
/// tashkilotchi, ishtirokchilar soni, holat qatori ([StateBar]: Faol ·
/// «HH:MM da ochiladi» · «Hozir qo'shilib bo'lmaydi»), pastda «Qo'shilish» /
/// «Qayta kirish» ([MeetingJoinButton]).
class MeetingCard extends StatelessWidget {
  const MeetingCard({super.key, required this.item, required this.me, required this.now});

  final MeetingItem item;
  final String me;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bar = MeetingLabels.stateBar(l, item, now);
    final join = MeetingRules.join(item, now);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MeetingHead(item: item, me: me),
          const SizedBox(height: 12),
          StateBar(icon: bar.icon, title: bar.title, text: bar.text, tone: bar.tone),
          // Qo'shilib bo'lmasa tugma yo'q — sababi holat qatorida; vaqti kelganda
          // ro'yxat o'zi yangilanadi va tugma paydo bo'ladi.
          if (join.ok) ...[const SizedBox(height: 12), MeetingJoinButton(item: item, now: now)],
        ],
      ),
    );
  }
}

/// Karta boshi: belgi, nom, tashkilotchi va ishtirokchilar soni.
class MeetingHead extends StatelessWidget {
  const MeetingHead({super.key, required this.item, required this.me});

  final MeetingItem item;
  final String me;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final meta = theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon: MeetingLabels.glyph(item), size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FitText(
                MeetingLabels.title(l, item, me),
                style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
                minScale: 0.7,
              ),
              const SizedBox(height: 3),
              if (!MeetingLabels.titleIsCaller(item, me))
                FitText(MeetingLabels.host(l, item, me), style: meta, minScale: 0.7),
              if (item.participantCount > 0) ...[
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(AppIcons.people, size: 16, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FitText(MeetingLabels.people(l, item.participantCount), style: meta, minScale: 0.7),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// O'tgan uchrashuv — ixcham karta (Buyurtmalardagi yakunlangan ish uslubi):
/// chapda doira belgi (tugagan — to'q, qolgani — kulrang), nom, holat
/// («Tugagan · 12:34», «Bekor qilingan», «Muddati o'tgan», «Javobsiz») va
/// sana, tashkilotchi va ishtirokchilar.
class MeetingPastCard extends StatelessWidget {
  const MeetingPastCard({super.key, required this.item, required this.me, required this.now});

  final MeetingItem item;
  final String me;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = MeetingRules.stateOf(item, now);
    final done = state == MeetingState.ended;
    final icon = switch (state) {
      MeetingState.cancelled => AppIcons.close,
      MeetingState.expired => AppIcons.hourglass,
      MeetingState.missed => AppIcons.callMissed,
      _ => item.isAudio ? AppIcons.callFill : AppIcons.videoFill,
    };
    final at = item.endedAt ?? item.startedAt;
    final meta = theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant);
    final first = [MeetingLabels.pastState(l, item, now), if (at != null) MeetingLabels.when(at, now)].join(' · ');
    final second = [
      if (!MeetingLabels.titleIsCaller(item, me)) MeetingLabels.host(l, item, me),
      if (item.participantCount > 0) MeetingLabels.people(l, item.participantCount),
    ].join(' · ');
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: done ? cs.onSurface : cs.surfaceContainerHighest),
            child: Icon(icon, size: 20, color: done ? cs.surface : cs.onSurfaceVariant),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  MeetingLabels.title(l, item, me),
                  style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
                  minScale: 0.7,
                ),
                const SizedBox(height: 3),
                FitText(first, style: meta.copyWith(fontWeight: FontWeight.w600), minScale: 0.7),
                const SizedBox(height: 2),
                FitText(second, style: meta, minScale: 0.7),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// «Uchrashuv davom etmoqda — qaytasizmi?» — men chiqib ketgan faol uchrashuv
/// (yoki ilova yopilib qolgan qo'ng'iroq). Och ko'k karta, nom va «Qaytish».
class MeetingResumeCard extends StatelessWidget {
  const MeetingResumeCard({super.key, required this.item, required this.now, this.me = ''});

  final MeetingItem item;
  final DateTime now;
  final String me;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      container: true,
      liveRegion: true,
      child: AppCard(
        color: dark ? cs.surfaceContainerHigh : Color.alphaBlend(cs.primary.withValues(alpha: 0.07), cs.surface),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(icon: item.isAudio ? AppIcons.callFill : AppIcons.videoFill, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        l.meetingsResumeTitle,
                        style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                        minScale: 0.7,
                      ),
                      const SizedBox(height: 2),
                      FitText(
                        MeetingLabels.title(l, item, me),
                        style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant),
                        minScale: 0.7,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            MeetingJoinButton(item: item, now: now, label: l.meetingsResumeAction, kind: WideButtonKind.primary),
          ],
        ),
      ),
    );
  }
}
