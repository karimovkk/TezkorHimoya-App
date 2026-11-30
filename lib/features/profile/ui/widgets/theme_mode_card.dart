import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/motion.dart';

/// Mavzu tanlovi kartasi: kichik "telefon ekrani" namunasi (yorug',
/// qorong'i yoki ikkalasi yarmidan) va nomi. Tanlanganda ko'k chegara va
/// burchakda belgi.
class ThemeModeCard extends StatelessWidget {
  const ThemeModeCard({super.key, required this.mode, required this.label, required this.selected, required this.onTap});

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(18));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final d = motionOf(context, const Duration(milliseconds: 200));
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: d,
        curve: Curves.ease,
        decoration: BoxDecoration(
          color: selected ? cs.primary.withValues(alpha: dark ? 0.14 : 0.06) : (dark ? cs.surfaceContainerLow : cs.surface),
          borderRadius: _radius,
          border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 1.6 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: _radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _Preview(mode: mode),
                      Positioned(
                        right: -4,
                        top: -4,
                        child: AnimatedScale(
                          scale: selected ? 1 : 0,
                          duration: d,
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: cs.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: dark ? cs.surfaceContainerLow : cs.surface, width: 2),
                            ),
                            child: Icon(AppIcons.check, size: 12, color: cs.onPrimary),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Qolgan joy o'rtasida (qo'shni kartalar bilan bir chiziqda).
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge?.copyWith(color: selected ? cs.primary : cs.onSurface),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kichik ekran namunasi. Ranglar ilovaning o'z palitrasidan (yorug' va
/// qorong'i sxemalar) — joriy temadan qat'i nazar. "Tizim" — ikkalasi,
/// qiya chiziq bo'yicha bo'lingan.
class _Preview extends StatelessWidget {
  const _Preview({required this.mode});

  final ThemeMode mode;

  @override
  Widget build(BuildContext context) {
    const light = _Screen(scheme: AppColors.light, background: AppColors.lightBackground);
    const dark = _Screen(scheme: AppColors.dark, background: AppColors.darkBackground);
    final Widget body = switch (mode) {
      ThemeMode.light => light,
      ThemeMode.dark => dark,
      ThemeMode.system => Stack(
          fit: StackFit.expand,
          children: [light, ClipPath(clipper: _DiagonalClipper(), child: dark)],
        ),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: SizedBox(height: 92, width: double.infinity, child: body),
      ),
    );
  }
}

/// O'ng tomon (qiya chiziqdan keyingi qism).
class _DiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * 0.62, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(size.width * 0.38, size.height)
    ..close();

  @override
  bool shouldReclip(_DiagonalClipper oldClipper) => false;
}

/// Ekran: sarlavha chizig'i, ikkita karta va ko'k tugma.
class _Screen extends StatelessWidget {
  const _Screen({required this.scheme, required this.background});

  final ColorScheme scheme;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final card = scheme.brightness == Brightness.dark ? scheme.surfaceContainerHigh : scheme.surface;
    Widget line(double w, Color c, [double h = 5]) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
        );
    return ColoredBox(
      color: background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 9, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(34, scheme.onSurface.withValues(alpha: 0.75), 6),
            const SizedBox(height: 7),
            Container(
              height: 24,
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(6)),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(width: 5),
                  Expanded(child: Align(alignment: Alignment.centerLeft, child: line(30, scheme.onSurfaceVariant.withValues(alpha: 0.5), 4))),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Container(height: 14, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(5))),
            const Spacer(),
            Container(height: 10, decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(5))),
          ],
        ),
      ),
    );
  }
}
