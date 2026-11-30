import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_head.dart';

/// "Tezkor navbatchi advokat" bosh sahifasining ingichka banneri (2026-11-21,
/// egasi tasdiqlagan v3 — `build/previews/urgent_v3/landing_2col.png`).
///
/// Xizmatlar tabidagi ajratilgan "Tezkor navbatchi advokat" kartasi va SOS
/// qulf kartasi uslubi: brend ko'k gradient (yon menyu paneli bilan bir xil —
/// oq matn ikkala temada o'qiladi), ortida xira TH qalqoni (profil boshi, yon
/// menyu), "24/7" kapsulasi, sarlavha ("Advokat istalgan vaqtda yordam
/// beradi"), izoh ("Video, qo'ng'iroq yoki chat orqali bog'lanasiz." — GM
/// 2026-11-23: tabiiy, to'liq gaplar) va o'ngda oq "Tezkor navbatchi advokat"
/// glifi. Sarlavhada chiziqchali so'z ishlatilmaydi: Onest'da bo'linmas
/// chiziqcha yo'q, katta matnda so'z chiziqchadan bo'linib qolardi. Bosilmaydi —
/// faqat va'da (eski gradient "hero", "24/7 onlayn" nuqtasi va shart
/// katakchalari o'rnida; qaytarilmaydi).
///
/// Matn kesilmaydi va so'z bo'linmaydi: eng uzun so'z sig'guncha shrift
/// kichrayadi ([FitText]). Katta matnda yoki tor ekranda sarlavha glif yonida
/// 3 qatordan oshsa — glif ko'rsatilmaydi (matnga joy).
class UrgentBanner extends StatelessWidget {
  const UrgentBanner({super.key});

  static const radius = 20.0;
  static const padding = EdgeInsetsDirectional.fromSTEB(18, 16, 16, 16);

  /// O'ngdagi glif (5:4 — Xizmatlar tabidagi belgilar nisbati).
  static const glyphWidth = 84.0;
  static const glyphHeight = 67.0;
  static const _glyphGap = 10.0;

  /// Glif yonida sarlavha ko'pi bilan shuncha qator bo'lsin.
  static const _maxTitleLines = 3;

  static TextStyle titleStyle(ThemeData theme) =>
      theme.textTheme.titleMedium!.copyWith(color: AppColors.light.onPrimary, fontWeight: FontWeight.w700, height: 1.2);

  static TextStyle textStyle(ThemeData theme) =>
      theme.textTheme.bodySmall!.copyWith(color: AppColors.light.onPrimary.withValues(alpha: 0.88), height: 1.3);

  /// Glif matn yonida sig'adimi ([width] — banner ichidagi en): sarlavha glif
  /// yonida [_maxTitleLines] qatordan oshmaydi va eng uzun so'z (sarlavha ham,
  /// izoh ham) qolgan joyga kichraymay sig'adi.
  static bool glyphFits(BuildContext context, String title, String text, double width) {
    final theme = Theme.of(context);
    final room = width - _glyphGap - glyphWidth;
    if (room <= 0) return false;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    painter
      ..text = TextSpan(text: title, style: titleStyle(theme))
      ..layout();
    final titleWord = painter.minIntrinsicWidth;
    painter.layout(maxWidth: room);
    final lines = painter.computeLineMetrics().length;
    painter
      ..text = TextSpan(text: text, style: textStyle(theme))
      ..layout();
    final textWord = painter.minIntrinsicWidth;
    painter.dispose();
    return lines <= _maxTitleLines && titleWord <= room && textWord <= room;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = AppColors.light.onPrimary;
    final shape = BorderRadius.circular(radius);
    final title = l.urgentLandingBannerTitle;
    // Izoh ikki qatorga tushsa, oxirgi so'z yolg'iz qolmaydi ("… chat" / "orqali bog'lanasiz.").
    final text = UrgentServiceHead.keepTail(l.urgentLandingBannerText);
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.menuGradient(cs),
          ),
          boxShadow: theme.brightness == Brightness.dark
              ? null
              : [BoxShadow(color: cs.primary.withValues(alpha: 0.24), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: ClipRRect(
          borderRadius: shape,
          child: Stack(
            children: [
              // Xira TH qalqoni (bezak): ekran o'quvchi o'qimaydi.
              PositionedDirectional(
                end: -34,
                top: -30,
                child: ExcludeSemantics(
                  child: Image.asset(
                    'assets/images/logo/mark_dark.png',
                    width: 160,
                    color: on.withValues(alpha: 0.08),
                    colorBlendMode: BlendMode.srcIn,
                  ),
                ),
              ),
              Padding(
                padding: padding,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final glyph = glyphFits(context, title, text, c.maxWidth);
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _Pill(text: l.urgentLandingBadge),
                              const SizedBox(height: 8),
                              FitText(title, style: titleStyle(theme), minScale: 0.6),
                              const SizedBox(height: 3),
                              FitText(text, style: textStyle(theme), minScale: 0.6),
                            ],
                          ),
                        ),
                        if (glyph) ...[
                          const SizedBox(width: _glyphGap),
                          UrgentGlyph(UrgentGlyphs.express, width: glyphWidth, height: glyphHeight, color: on),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "24/7" — oq-shaffof kapsula (Xizmatlar tabidagi ajratilgan karta yorlig'i kabi).
class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final on = AppColors.light.onPrimary;
    return DecoratedBox(
      decoration: BoxDecoration(color: on.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(999)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          text,
          maxLines: 1,
          // Qisqa yorliq: juda katta matnda ham banner boshida ixcham qoladi.
          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: on, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
