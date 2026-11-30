import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';

/// Sotuvchi avatari: ommaviy javobda rasm yo'q — ismning bosh harflari ko'k
/// gradientli doirada. [verified] — pastki o'ngda tasdiq muhri,
/// [online] — yuqori o'ngda yashil nuqta.
class SellerAvatar extends StatelessWidget {
  const SellerAvatar({super.key, required this.name, this.size = 48, this.verified = false, this.online = false});

  final String name;
  final double size;
  final bool verified;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final ring = dark ? cs.surfaceContainerLow : cs.surface;
    final text = initials(personName(name));
    final seal = (size * 0.36).clamp(16.0, 28.0);
    final dot = (size * 0.24).clamp(11.0, 18.0);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: AppColors.avatarGradient(cs),
                  ),
                ),
                child: Center(
                  child: Text(
                    text.isEmpty ? 'TH' : text,
                    // Harflar o'lchami doira o'lchamiga bog'liq: katta matnda
                    // doiradan chiqib ketmasin (bezak — ekran o'quvchidan yashirin).
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: size * 0.36,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: cs.onPrimary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ),
            if (online)
              Positioned(
                right: size * 0.03,
                top: size * 0.03,
                child: Container(
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    // "Onlayn" — bitta brend ko'ki (foydalanuvchi talabi: statuslar rang-barang emas).
                    color: cs.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: ring, width: 2),
                  ),
                ),
              ),
            if (verified)
              Positioned(
                right: -2,
                bottom: -2,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
                  child: Padding(
                    padding: const EdgeInsets.all(1.5),
                    child: Icon(AppIcons.sealCheckFill, size: seal, color: cs.primary),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
