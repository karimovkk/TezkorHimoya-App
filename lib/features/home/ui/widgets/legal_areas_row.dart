import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_labels.dart';

/// Huquqiy yo'nalishlar: gorizontal aylantiriladigan kartalar. Bosilsa — Xizmatlar
/// tabida shu yo'nalishga mos kategoriyaning xizmatlari (`?category=&area=`).
///
/// - Kartaning tepasida yo'nalish illyustratsiyasi — foydalanuvchi bergan
///   rangli rasm (2026-11-16): `design/yonalishlar/` → `assets/images/areas/`
///   (kalit nomi bilan). Rasm o'z ranglarida, och ko'k panel ustida
///   ([AppColors.artPanelGradient]): oq qismlari oq karta bilan qo'shilmaydi.
/// - Ostida nomi va qisqa izohi.
/// - Karta eni ekranga qarab: ikki karta va uchinchisining chekkasi ko'rinadi
///   (surish mumkinligi bilinadi). 390 pt dan keng ekranda o'zbekcha eng uzun
///   nom ("Iste'molchi huquqlari") ham bir qatorga sig'adi.
/// - Kartalar bir xil balandlikda — eng ko'p matnlisiga tenglashadi. Katta
///   matnda karta kengayadi: eng uzun so'z ham sig'adi (o'rtasidan bo'linmaydi).
class LegalAreasRow extends StatelessWidget {
  const LegalAreasRow({super.key});

  /// Ekranda shuncha karta ko'rinadi: 2 tasi to'liq, uchinchisining chekkasi.
  static const visibleCards = 2.15;
  static const minCardWidth = 128.0;
  static const maxCardWidth = 200.0;
  static const gap = 12.0;
  static const _sidePadding = 16.0;

  /// Illyustratsiya joyi (5:4). Rasmlar shu nisbatda, 3x: 375×300 px —
  /// shaffof chetlari kesilgan, hammasi bir xil balandlikda. Juda tor
  /// kartada (kichik ekran) mutanosib kichrayadi.
  static const artSize = Size(125, 100);

  static String image(String key) => 'assets/images/areas/$key.png';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final styles = (
      title: theme.textTheme.titleSmall?.copyWith(height: 1.25),
      sub: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
    final minWidth = _minWidth(context, l, styles.title, styles.sub);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SectionHeader(
            // "Muammo va masalalaringiz sohasini tanlang" (2026-11-18, foydalanuvchi
            // matni) — uzun: ikki teng qatorda.
            title: l.homeAreasTitle,
            balanced: true,
            actionLabel: l.homeSeeAll,
            // "Barchasi" — Xizmatlar tabidagi barcha yo'nalish kartalari (tab avval
            // boshqa kategoriyada qolgan bo'lsa ham).
            onAction: () => context.go(Routes.lawyersFiltered(view: 'areas')),
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final fit = ((c.maxWidth - _sidePadding - gap * 2) / visibleCards).clamp(minCardWidth, maxCardWidth);
            final width = math.max(fit, minWidth);
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              // Pastdan-tepadan 2 pt: kartalar soyasi kesilmasin.
              padding: const EdgeInsets.symmetric(horizontal: _sidePadding, vertical: 2),
              clipBehavior: Clip.none,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, key) in homeLegalAreas.indexed) ...[
                      if (i > 0) const SizedBox(width: gap),
                      SizedBox(
                        width: width,
                        child: _AreaCard(areaKey: key, width: width, titleStyle: styles.title, subStyle: styles.sub),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// Eng uzun so'z (nom yoki izohda) sig'adigan karta eni — katta matnda
  /// karta shungacha kengayadi.
  static double _minWidth(BuildContext context, AppLocalizations l, TextStyle? title, TextStyle? sub) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    var longest = 0.0;
    for (final key in homeLegalAreas) {
      for (final (text, style) in [(homeAreaTitle(l, key), title), (homeAreaSub(l, key), sub)]) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: direction,
          textScaler: scaler,
        )..layout();
        longest = math.max(longest, painter.minIntrinsicWidth);
        painter.dispose();
      }
    }
    return (longest + _AreaCard.textPadding.horizontal).ceilToDouble() + 1;
  }
}

/// Yo'nalish → Xizmatlar tabidagi backend kategoriyasi kaliti (`GET /service-categories`).
const _categoryKeys = {
  'labor': 'mehnat_va_ish_haqi',
  'family': 'oila_nikoh_va_ajrashish',
  'property': 'uy_joy_va_kochmas_mulk',
  'traffic': 'avtomobil_va_avariya',
  'business': 'biznes_yoki_tashkilot_ochish_va_yopish',
  'inheritance': 'meros',
  'criminal': 'jinoyat_ishlari',
  'consumer': 'xaridor_va_istemolchi_huquqlari',
};

class _AreaCard extends StatelessWidget {
  const _AreaCard({required this.areaKey, required this.width, required this.titleStyle, required this.subStyle});

  final String areaKey;
  final double width;
  final TextStyle? titleStyle;
  final TextStyle? subStyle;

  /// Panel karta chetidan shuncha ichkarida, burchagi kartanikiga mos (20 − 6).
  static const _inset = 6.0;
  static const _panelRadius = 14.0;
  static const textPadding = EdgeInsets.fromLTRB(12, 10, 12, 12);

  /// Rasm o'lchami: tor kartada panel chetlaridan kamida 8 pt joy qoladi
  /// (`LayoutBuilder` emas — qator balandligi `IntrinsicHeight` bilan o'lchanadi).
  Size get _artSize {
    final w = math.min(LegalAreasRow.artSize.width, width - _inset * 2 - 16);
    return Size(w, w * LegalAreasRow.artSize.height / LegalAreasRow.artSize.width);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Ekran o'quvchida har karta alohida tugma: nomi va izohi.
    return Semantics(
      container: true,
      button: true,
      child: AppCard(
        padding: EdgeInsets.zero,
        // Xizmatlar tabidagi o'sha kategoriyaning xizmatlari (2026-11-18): kategoriya
        // slug kaliti bilan (xesh muhim emas); topilmasa — yo'nalish so'zlari bo'yicha.
        onTap: () => context.go(Routes.lawyersFiltered(category: _categoryKeys[areaKey] ?? '', area: areaKey)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(_inset, _inset, _inset, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_panelRadius),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: AppColors.artPanelGradient(Theme.of(context).colorScheme),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Center(
                    child: _AreaArt(areaKey: areaKey, size: _artSize),
                  ),
                ),
              ),
            ),
            Padding(
              padding: textPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(homeAreaTitle(l, areaKey), maxLines: 2, overflow: TextOverflow.ellipsis, style: titleStyle),
                  const SizedBox(height: 3),
                  // Ruscha izohlar uzunroq ("Завещание, оформление наследства").
                  Text(homeAreaSub(l, areaKey), maxLines: 3, overflow: TextOverflow.ellipsis, style: subStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yo'nalish illyustratsiyasi: birinchi yuklanishda yumshoq paydo bo'ladi
/// (keshdan bo'lsa — darhol).
class _AreaArt extends StatelessWidget {
  const _AreaArt({required this.areaKey, required this.size});

  final String areaKey;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      LegalAreasRow.image(areaKey),
      width: size.width,
      height: size.height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, sync) => sync
          ? child
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              child: child,
            ),
    );
  }
}
