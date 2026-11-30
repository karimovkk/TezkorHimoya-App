import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Qaysi sahifaning yuklanish shakli (2026-11-21, v3). Tezkor advokat bosh
/// sahifasi va xizmat sahifasi o'z skeletini chizadi (`UrgentServiceGridSkeleton`,
/// forma sahifasi).
enum UrgentSkeletonKind {
  /// So'rov sahifasi: nom va sana, ish kartasi (nomsiz) va kapsulalar.
  request,

  /// "Mening so'rovlarim": filtr kapsulalari, ish kartalari va ixcham karta.
  list,
}

/// Yuklanish skeleti (spinner o'rniga): sahifaning yangi tuzilishini
/// takrorlaydi — ma'lumot kelganda joylar sakramaydi. "Harakatni
/// kamaytirish"da to'lqinsiz ([Skeleton]). Surilmaydi.
class UrgentSkeleton extends StatelessWidget {
  const UrgentSkeleton({super.key, required this.kind});

  final UrgentSkeletonKind kind;

  @override
  Widget build(BuildContext context) {
    final (padding, children) = switch (kind) {
      UrgentSkeletonKind.request => (
        const EdgeInsets.fromLTRB(16, 4, 16, 24),
        <Widget>[
          const Skeleton(width: 250, height: 26),
          const SizedBox(height: 8),
          const Skeleton(width: 170, height: 13),
          const SizedBox(height: 14),
          const UrgentCardSkeleton(title: false),
          const SizedBox(height: 12),
          for (var i = 0; i < 3; i++) ...[if (i > 0) const SizedBox(height: 10), const _CapsuleSkeleton()],
        ],
      ),
      UrgentSkeletonKind.list => (
        const EdgeInsets.fromLTRB(16, 6, 16, 24),
        <Widget>[
          // Filtr kapsulalari (Hammasi / Faol / Yakunlangan) — haqiqiysi bilan bir joyda.
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Skeleton(width: 112, height: 44, radius: 999),
              Skeleton(width: 84, height: 44, radius: 999),
              Skeleton(width: 132, height: 44, radius: 999),
            ],
          ),
          const SizedBox(height: 14),
          const UrgentCardSkeleton(),
          const SizedBox(height: 12),
          const UrgentCardSkeleton(),
          const SizedBox(height: 12),
          const _CompactSkeleton(),
        ],
      ),
    };
    return ListView(physics: const NeverScrollableScrollPhysics(), padding: padding, children: children);
  }
}

/// Ish kartasi skeleti: raqam chapda, advokat o'ngda, xizmat nomi,
/// 4 qadam va ularning nomlari ([title] — nom qatori bilan).
class UrgentCardSkeleton extends StatelessWidget {
  const UrgentCardSkeleton({super.key, this.title = true});

  final bool title;

  @override
  Widget build(BuildContext context) {
    const node = CaseStepTrack.nodeSize;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Skeleton(width: 34, height: 11), SizedBox(height: 6), Skeleton(width: 150, height: 16)],
                ),
              ),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [Skeleton(width: 70, height: 11), SizedBox(height: 6), Skeleton(width: 96, height: 15)],
              ),
              SizedBox(width: 10),
              Skeleton(width: CaseSpecialist.avatarSize, height: CaseSpecialist.avatarSize, radius: 999),
            ],
          ),
          if (title) ...[const SizedBox(height: 14), const Skeleton(width: 220, height: 17)],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 4; i++) const Skeleton(width: node, height: node, radius: 999)],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 4; i++) const Skeleton(width: 48, height: 11)],
          ),
        ],
      ),
    );
  }
}

/// Ixcham karta (yakunlangan so'rov) skeleti: holat doirasi, nom, raqam, holat.
class _CompactSkeleton extends StatelessWidget {
  const _CompactSkeleton();

  @override
  Widget build(BuildContext context) => const AppCard(
    padding: EdgeInsets.fromLTRB(12, 14, 16, 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton(width: 38, height: 38, radius: 999),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 4),
              Skeleton(width: 190, height: 15),
              SizedBox(height: 8),
              Skeleton(width: 170, height: 12),
              SizedBox(height: 8),
              Skeleton(width: 120, height: 12),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Chegarali yumaloq qator (kapsula) — skelet qobig'i (`InfoCapsule` shakli).
class _Outlined extends StatelessWidget {
  const _Outlined({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: child,
    );
  }
}

/// Ochiladigan kapsula qatori: belgi, nom va qiymat, "⌄".
class _CapsuleSkeleton extends StatelessWidget {
  const _CapsuleSkeleton();

  @override
  Widget build(BuildContext context) => const _Outlined(
    child: Padding(
      padding: EdgeInsets.fromLTRB(12, 12, 14, 12),
      child: Row(
        children: [
          Skeleton(width: 36, height: 36, radius: 10),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Skeleton(width: 150, height: 15), SizedBox(height: 8), Skeleton(width: 200, height: 13)],
            ),
          ),
          SizedBox(width: 8),
          Skeleton(width: 18, height: 18, radius: 6),
        ],
      ),
    ),
  );
}
