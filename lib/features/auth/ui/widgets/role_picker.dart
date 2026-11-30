import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/smooth_size.dart';

/// Kasb kartalari — ro'yxatdan o'tishdagi kasb oynasida ("Kim bo'lib
/// ishlaysiz?", `ProRoleSheet`): yonma-yon ikkita rasmli karta, chapda
/// Advokat, o'ngda Yurist (2026-11-20: "Rolingizni tanlang" qadami olib
/// tashlangan — mijoz standart, advokat va yurist alohida kirish orqali).
///
/// - Tanlangan karta ko'k ramka, och fon va soya oladi, rasm biroz
///   kattalashadi, nom oldida "✓" sakrab chiqadi; boshqasi xiralashadi.
/// - [value] null — hali tanlanmagan: ikkala karta teng (betaraf).
/// - Katta matnda (×1,6 dan) rasm o'rnida bir rangli belgi — nomga joy qoladi;
///   nom "…" bilan kesilmaydi.
///
/// Rasmlar — foydalanuvchi bergan illyustratsiyalar (2026-11-14,
/// `assets/images/roles/*.png`): shaffof fon, 4:3, kontent chegarasigacha
/// kesilgan.
class RolePicker extends StatelessWidget {
  const RolePicker({super.key, required this.value, required this.onChanged, this.enabled = true});

  final RegisterRole? value;
  final ValueChanged<RegisterRole> onChanged;
  final bool enabled;

  /// Kartalar tartibi (chapdan o'ngga).
  static const roles = [RegisterRole.advocate, RegisterRole.lawyer];

  static String asset(RegisterRole r) => switch (r) {
    RegisterRole.client => 'assets/images/roles/client.png',
    RegisterRole.lawyer => 'assets/images/roles/lawyer.png',
    RegisterRole.advocate => 'assets/images/roles/advocate.png',
  };

  /// Rasmlarni oldindan yuklaydi: kasb oynasi va rol joyi ochilganda ular
  /// darhol ko'rinsin.
  static void precache(BuildContext context) {
    for (final r in roles) {
      precacheImage(AssetImage(asset(r)), context);
    }
  }

  static String label(AppLocalizations l, RegisterRole r) => switch (r) {
    RegisterRole.client => l.authRoleClient,
    RegisterRole.lawyer => l.authRoleLawyer,
    RegisterRole.advocate => l.authRoleAdvocate,
  };

  /// Portfel — kasb belgisi (`assets/images/glyphs/briefcase.png`).
  ///
  /// `AppIcons.work` va `AppIcons.roleLawyer` emas: ikkalasi bitta kod
  /// nuqtada (0xe0ee) va `AppGlyphs` da "Tezkor navbatchi advokat" xizmati
  /// rasmi (`lawyer.png`) bo'lib chiqadi — ro'yxatdan o'tishda u "tezkor
  /// advokat chaqirish" deb o'qiladi. `AppIcons.scales` ham `roleAdvocate`
  /// bilan bir kod nuqtada (bolg'acha bo'lib chiqadi).
  static const briefcase = AppIcons.experience;

  /// Bir rangli kasb belgisi: advokat — bolg'acha, yurist — portfel.
  static IconData icon(RegisterRole r) => switch (r) {
    RegisterRole.client => AppIcons.roleClient,
    RegisterRole.lawyer => briefcase,
    RegisterRole.advocate => AppIcons.gavel,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final big = MediaQuery.textScalerOf(context).scale(14) / 14 >= 1.6;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final r in roles) ...[
          if (r != roles.first) const SizedBox(width: 10),
          Expanded(
            child: _RoleCard(
              asset: asset(r),
              icon: icon(r),
              label: label(l, r),
              compact: big,
              selected: r == value,
              neutral: value == null,
              onTap: enabled ? () => onChanged(r) : null,
            ),
          ),
        ],
      ],
    );
  }
}

/// Bitta kasb kartasi: rasm (katta matnda — belgi) va nomi.
class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.asset,
    required this.icon,
    required this.label,
    required this.compact,
    required this.selected,
    required this.neutral,
    required this.onTap,
  });

  final String asset;
  final IconData icon;
  final String label;

  /// Rasm o'rnida belgi (katta matn).
  final bool compact;
  final bool selected;

  /// Hech biri tanlanmagan: karta xiralashmaydi.
  final bool neutral;
  final VoidCallback? onTap;

  static const _d = Duration(milliseconds: 260);
  static const _radius = BorderRadius.all(Radius.circular(20));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final d = reduce ? Duration.zero : _d;
    // Boshqasi tanlangan: biroz kichrayadi va xiralashadi.
    final dim = !selected && !neutral;
    // Oyna foni bilan bir xil (qorong'i temada karta "chuqur" bo'lib qolmasin).
    final base = dark ? cs.surfaceContainerLow : cs.surface;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        enabled: onTap != null,
        child: AnimatedContainer(
          duration: d,
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            // To'liq rang (shaffof emas): soya fon orqali ko'rinib qolmasin.
            color: selected ? Color.alphaBlend(cs.primary.withValues(alpha: dark ? 0.16 : 0.06), base) : base,
            borderRadius: _radius,
            border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 2 : 1.2),
            boxShadow: selected && !dark
                ? [BoxShadow(color: cs.primary.withValues(alpha: 0.16), blurRadius: 20, offset: const Offset(0, 8))]
                : const [],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: _radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
                child: Column(
                  children: [
                    AnimatedScale(
                      scale: dim ? 0.94 : 1,
                      duration: d,
                      curve: Curves.easeOutBack,
                      child: AnimatedOpacity(
                        opacity: dim ? 0.88 : 1,
                        duration: d,
                        child: compact
                            ? IconTile(icon: icon, size: 44, selected: neutral ? null : selected)
                            : AspectRatio(
                                aspectRatio: 4 / 3,
                                child: Image.asset(
                                  asset,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.medium,
                                  excludeFromSemantics: true,
                                  // Yuklanguncha joy band, keyin yumshoq paydo bo'ladi.
                                  frameBuilder: (context, child, frame, sync) => sync
                                      ? child
                                      : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: d, child: child),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Tanlanganda nom oldida "✓" sakrab chiqadi (rasm ustini yopmaydi).
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SmoothSize(
                          duration: _d,
                          alignment: Alignment.center,
                          child: selected
                              ? Padding(
                                  padding: const EdgeInsetsDirectional.only(end: 5),
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: reduce ? 1 : 0, end: 1),
                                    duration: d,
                                    curve: Curves.easeOutBack,
                                    builder: (context, v, child) => Transform.scale(scale: v, child: child),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                                      child: Padding(
                                        padding: const EdgeInsets.all(2.5),
                                        child: Icon(AppIcons.check, size: 11, color: cs.onPrimary),
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        Flexible(
                          child: AnimatedDefaultTextStyle(
                            duration: d,
                            style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
                              fontWeight: FontWeight.w700,
                              color: selected ? cs.primary : cs.onSurface,
                            ),
                            child: FitText(label, style: const TextStyle(), textAlign: TextAlign.center, minScale: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
