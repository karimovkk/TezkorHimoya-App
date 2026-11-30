import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_completeness.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_bar.dart';

/// Qism nomi ("Rasm", "Email", "Viloyat" …) — "To'ldirilmagan" kapsulalarida.
String profileItemLabel(AppLocalizations l, ProfileItem item) => switch (item) {
  ProfileItem.photo => l.sellerProfileV3ItemPhoto,
  ProfileItem.email => l.sellerProfileV3ItemEmail,
  ProfileItem.region => l.sellerProfileV3ItemRegion,
  ProfileItem.languages => l.sellerProfileV3ItemLanguages,
  ProfileItem.license => l.sellerProfileV3ItemLicense,
  ProfileItem.areas => l.sellerProfileV3ItemAreas,
  ProfileItem.bio => l.sellerProfileV3ItemBio,
};

/// "Profilni tahrirlash" tepasidagi to'liqlik qatori (StateBar uslubi — och
/// ko'k fon, fonsiz glif; plitka yoki halqa emas): "Profil 75% to'ldirilgan",
/// ostida oddiy chiziq va "To'ldirilmagan" — yetishmayotgan qismlar
/// kapsulalarda (formadagi tartibda). Kapsula bosilsa — o'sha maydonga
/// suriladi ([anchors]; forma maydonlarni shu langarlar bilan belgilaydi) va
/// [onOpen] chaqiriladi; bosish joyi ≥ 48 pt. Hammasi to'ldirilgan bo'lsa —
/// "Profil to'liq to'ldirilgan" va bir qator izoh. Qiymat formadagi hozirgi
/// (saqlanmagan ham) ma'lumotdan — har harfda yangilanadi; tinch turganda
/// kadr yo'q.
class ProfileCompletenessBar extends StatelessWidget {
  const ProfileCompletenessBar({
    super.key,
    required this.report,
    this.anchors,
    this.onOpen,
    this.inline = const {},
    this.compact = false,
  });

  final ProfileCompleteness report;

  /// Ixcham (2026-11-28, "Profilni tahrirlash" boshida, rasm ostida): fonsiz, o'rtada sarlavha va chiziq,
  /// yetishmayotganlar bitta qatorda (sig'masa suriladi; ikkinchi qatorga tushmaydi).
  final bool compact;

  /// Shu sahifada darhol ostida turgan qismlar (2026-11-27, B7: "Profilni tahrirlash"da rasm bloki kartaning
  /// o'zi ostida) — kapsula emas, faqat nomi yoziladi: bir joyga olib boradigan ikki tugma yonma-yon bo'lmasin.
  final Set<ProfileItem> inline;

  /// Forma maydonlari langarlari; null — surilmaydi (faqat [onOpen]).
  final ProfileFieldAnchors? anchors;
  final ValueChanged<ProfileItem>? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final r = report;
    final title = r.complete ? l.sellerProfileV3CompletenessDone : l.sellerProfileV3Completeness('${r.percent}%');
    final titleStyle = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    if (compact) return _compact(context, l, r, title, titleStyle, muted);
    return Container(
      key: const ValueKey('profile-completeness'),
      padding: const EdgeInsetsDirectional.fromSTEB(10, 12, 14, 12),
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerHigh : cs.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: r.complete ? AppIcons.sealCheckFill : AppIcons.checklist, size: 34),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  label: title,
                  value: '${r.percent}%',
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(title, style: titleStyle),
                  ),
                ),
                const SizedBox(height: 8),
                ExcludeSemantics(child: ResultsBar(value: r.percent / 100)),
                if (r.complete) ...[
                  const SizedBox(height: 8),
                  Text(l.sellerProfileV3CompletenessDoneText, style: muted),
                ] else ...[
                  const SizedBox(height: 10),
                  Text(
                    [
                      l.sellerProfileV3CompletenessMissing,
                      for (final item in r.missing)
                        if (inline.contains(item)) profileItemLabel(l, item),
                    ].join(' · '),
                    style: muted,
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final item in r.missing.where((i) => !inline.contains(i)))
                        Builder(
                          builder: (chip) => _MissingChip(
                            key: ValueKey('profile-missing-${item.name}'),
                            label: profileItemLabel(l, item),
                            onTap: () {
                              anchors?.reveal(chip, item);
                              onOpen?.call(item);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _compact(
    BuildContext context,
    AppLocalizations l,
    ProfileCompleteness r,
    String title,
    TextStyle? titleStyle,
    TextStyle? muted,
  ) {
    final named = [
      for (final item in r.missing)
        if (inline.contains(item)) profileItemLabel(l, item),
    ];
    final chips = [
      for (final item in r.missing.where((i) => !inline.contains(i)))
        Builder(
          builder: (chip) => _MissingChip(
            key: ValueKey('profile-missing-${item.name}'),
            label: profileItemLabel(l, item),
            onTap: () {
              anchors?.reveal(chip, item);
              onOpen?.call(item);
            },
          ),
        ),
    ];
    return Column(
      key: const ValueKey('profile-completeness'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: title,
          value: '${r.percent}%',
          excludeSemantics: true,
          child: Text(title, textAlign: TextAlign.center, style: titleStyle),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ExcludeSemantics(child: ResultsBar(value: r.percent / 100)),
        ),
        if (r.complete) ...[
          const SizedBox(height: 6),
          Text(l.sellerProfileV3CompletenessDoneText, textAlign: TextAlign.center, style: muted),
        ] else ...[
          const SizedBox(height: 6),
          Text([l.sellerProfileV3CompletenessMissing, ...named].join(' · '), textAlign: TextAlign.center, style: muted),
          if (chips.isNotEmpty)
            LayoutBuilder(
              // Bitta qator: sig'sa — o'rtada, sig'masa — suriladi.
              builder: (context, c) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: c.maxWidth),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final (i, chip) in chips.indexed) ...[if (i > 0) const SizedBox(width: 8), chip],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// Yetishmayotgan qism kapsulasi: oq (qorong'ida to'q) fon, ko'k matn va "›";
/// ko'rinishi ~34 pt, bosish joyi 48 pt.
class _MissingChip extends StatelessWidget {
  const _MissingChip({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? cs.onPrimaryContainer : cs.primary;
    return Semantics(
      button: true,
      label: l.sellerProfileV3CompletenessGo(label),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Material(
              color: dark ? cs.surfaceContainerHighest : cs.surface,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 8, 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: FitText(
                          label,
                          minScale: 0.6,
                          style: theme.textTheme.labelLarge!.copyWith(color: blue, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(AppIcons.chevronRight, size: 16, color: blue),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Forma maydonlarining "langarlari": to'liqlik kapsulasi bosilganda o'sha
/// maydon ko'rinadigan joyga suriladi. Har qism uchun bitta [GlobalKey] —
/// forma uni maydon atrofidagi `KeyedSubtree` ga beradi (bitta kalit — bitta
/// joy). Surish "Harakatni kamaytirish"da — darhol.
class ProfileFieldAnchors {
  final Map<ProfileItem, GlobalKey> _keys = {
    for (final i in ProfileItem.values) i: GlobalKey(debugLabel: 'profile-field-${i.name}'),
  };

  GlobalKey of(ProfileItem item) => _keys[item]!;

  /// [item] maydonini ekran tepasiga yaqin (yuqoridan 8 %) suradi. [context]
  /// — forma ro'yxati ichidagi joy (masalan, bosilgan kapsula). Ro'yxat
  /// dangasa bo'lsa va maydon hali qurilmagan bo'lsa — avval pastga sakrab
  /// (ekranning 80 % idan) maydon qurilguncha qidiriladi, keyin silliq
  /// suriladi. Topilmasa — hech narsa.
  Future<void> reveal(BuildContext context, ProfileItem item) async {
    var target = _keys[item]!.currentContext;
    // Kapsula gorizontal qatorda turishi mumkin — sahifaning tik ro'yxati suriladi.
    final scrollable = target == null ? Scrollable.maybeOf(context, axis: Axis.vertical) : null;
    if (scrollable != null) {
      final position = scrollable.position;
      for (var i = 0; i < 24 && target == null && position.pixels < position.maxScrollExtent; i++) {
        position.jumpTo(math.min(position.pixels + position.viewportDimension * 0.8, position.maxScrollExtent));
        await WidgetsBinding.instance.endOfFrame;
        target = _keys[item]!.currentContext;
      }
    }
    if (target == null || !target.mounted || !context.mounted) return;
    await Scrollable.ensureVisible(
      target,
      alignment: 0.08,
      duration: motionDurationOf(context, const Duration(milliseconds: 360)),
      curve: Curves.easeOutCubic,
    );
  }
}
