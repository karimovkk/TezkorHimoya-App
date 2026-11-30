import 'package:material_ui/material_ui.dart';

/// Tezkor Himoya logotipi (foydalanuvchi bergan `design/logo/logo-icon.png` va to'liq
/// logodan yasalgan, fon shaffof).
///
/// - `AppLogo()` — qalqon belgisi ("TH").
/// - `AppLogo.full()` — qalqon + "Tezkor Himoya" yozuvi (yonma-yon).
/// - `AppLogo.wordmark()` — faqat "Tezkor Himoya" yozuvi.
///
/// Qorong'i temada qora qismlar oq bo'lgan variant ko'rsatiladi.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 48}) : _asset = 'logo/mark', _aspect = 460 / 512;

  const AppLogo.full({super.key, this.height = 40}) : _asset = 'logo/full', _aspect = 1200 / 343;

  const AppLogo.wordmark({super.key, this.height = 20}) : _asset = 'logo/intro/wordmark', _aspect = 849 / 133;

  final double height;
  final String _asset;
  final double _aspect;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      'assets/images/$_asset${dark ? '_dark' : ''}.png',
      height: height,
      width: height * _aspect,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Tezkor Himoya',
    );
  }
}

/// Logo uchun Hero teglari: kirish animatsiyasi tugagach logo va yozuv
/// splash'dan kirish sahifasiga "uchib" o'tadi.
abstract final class BrandHero {
  static const mark = 'brand-mark';
  static const wordmark = 'brand-wordmark';
}
