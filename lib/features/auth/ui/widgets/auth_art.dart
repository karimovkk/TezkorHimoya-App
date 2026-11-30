import 'package:material_ui/material_ui.dart';

/// Kirish oqimlari sarlavhasidagi rangli illyustratsiya (foydalanuvchi bergan
/// PNG, tema rangiga bo'yalmaydi). Paydo bo'lganda bir marta yumshoq
/// kattalashib chiqadi; "Harakatni kamaytirish"da — darhol.
class AuthArt extends StatelessWidget {
  const AuthArt(this.asset, {super.key, this.size = defaultSize});

  /// Parolni tiklash: noutbukda parol maydoni, qulf va qalqon.
  static const resetPassword = 'assets/images/auth/reset_password.png';

  /// Rasmlar 600×480 (5:4), shaffof chetlari kesilgan.
  static const defaultSize = Size(150, 120);

  final String asset;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      asset,
      width: size.width,
      height: size.height,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    if (MediaQuery.disableAnimationsOf(context)) return image;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(scale: 0.86 + 0.14 * t, child: child),
      ),
      child: image,
    );
  }
}
