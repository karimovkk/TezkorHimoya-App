import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_tile.dart';

/// "Xizmatni tanlang" — navbatchi advokat xizmatlari kartalari to'ri
/// (2026-11-21, egasi tanlagan v3: 2 ustun, har xizmat alohida karta —
/// [UrgentServiceTile]). Tartibni sahifa beradi.
///
/// Hamma kartada bir xil shrift va balandlik: nom joyi eng ko'p
/// qatorlisiga teng, 2 ustunda karta deyarli kvadrat (1,06). Hech narsa "…"
/// bilan kesilmaydi va so'z o'rtasidan bo'linmaydi:
/// - chiziqchali uzun so'z joyga sig'masa — chiziqchadan keyin bo'linadi
///   ("Экспресс-" / "видеоконсультация", [HyphenWrapText.breakHyphens]);
/// - 4+ so'zli nomda oxirgi ikki so'z birga turadi ("Ikkinchi fikr —" /
///   "yakka advokat" — qatorda yolg'iz "advokat" qolmaydi), juftlik sig'sa;
/// - eng uzun so'z sig'guncha hamma nom bir xil kichrayadi; 2 ustunda
///   [twoColumnScale] dan ko'proq kichrayishi kerak bo'lsa (320 pt va katta
///   matn) — 1 ustun (SOS vaziyat kartalaridagi qoida kabi), karta yotiq qator
///   ([UrgentServiceTile.row]: chapda glif, o'ngda nom) — sahifa
///   cho'zilib ketmaydi, matn katta qoladi.
///
/// Kartalar ketma-ket yumshoq chiqadi ("Harakatni kamaytirish"da darhol).
class UrgentServiceGrid extends StatelessWidget {
  const UrgentServiceGrid({super.key, required this.services, required this.onOpen});

  final List<UrgentService> services;
  final ValueChanged<UrgentService> onOpen;

  static const gap = 12.0;

  /// 2 ustunda nom shu ulushgacha kichraysa ham mayli; ko'proq kerak bo'lsa — 1 ustun.
  static const twoColumnScale = 0.85;

  /// Kartaning eni / bo'yi (2 ustunda): Xizmatlar kartalaridagi kabi deyarli kvadrat.
  static const aspect = 1.06;

  /// Testlar uchun: kartaning kaliti (xizmat turi bo'yicha).
  static Key tileKey(String kind) => ValueKey('urgent-service-$kind');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final names = [for (final s in services) UrgentLabels.kind(l, s.key, s.title)];
    return LayoutBuilder(
      builder: (context, c) {
        final measure = _Measure(context);
        var plan = measure.plan(names, c.maxWidth, 2);
        if (plan.nameScale < twoColumnScale && services.length > 1) {
          plan = measure.plan(names, c.maxWidth, 1);
        }
        final columns = plan.columns;
        Widget tile(int i) {
          final s = services[i];
          return FadeSlideIn(
            key: ValueKey('urgent-service-in-${s.key}'),
            // Faqat birinchi ekrandagilar ketma-ket (30 ms oraliq, ko'pi bilan 6 qadam).
            delay: Duration(milliseconds: 30 * math.min(i, 6)),
            child: UrgentServiceTile(
              key: tileKey(s.key),
              name: names[i],
              shownName: plan.shown[i],
              glyph: UrgentGlyphs.kind(s.key),
              nameScale: plan.nameScale,
              textHeight: plan.textHeight,
              minHeight: plan.minHeight,
              row: columns == 1,
              onTap: () => onOpen(s),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < services.length; i += columns) ...[
              if (i > 0) const SizedBox(height: gap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0) const SizedBox(width: gap),
                    Expanded(child: i + col < services.length ? tile(i + col) : const SizedBox.shrink()),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// To'r o'lchami: ustunlar, ekrandagi nomlar, shrift ulushlari va balandliklar.
class _Plan {
  const _Plan({
    required this.columns,
    required this.shown,
    required this.nameScale,
    required this.textHeight,
    required this.minHeight,
  });

  final int columns;
  final List<String> shown;
  final double nameScale;
  final double textHeight;
  final double minHeight;
}

/// Matn o'lchovlari (ilova shrifti, tizim matni kattaligi va yo'nalishi bilan).
class _Measure {
  _Measure(BuildContext context)
    : _theme = Theme.of(context),
      _base = DefaultTextStyle.of(context).style,
      _scaler = MediaQuery.textScalerOf(context),
      _direction = Directionality.of(context);

  final ThemeData _theme;
  final TextStyle _base;
  final TextScaler _scaler;
  final TextDirection _direction;

  /// Juda tor holatda ham shrift shundan kichraymaydi.
  static const _minScale = 0.5;

  /// Kartadagi matn bilan bir xil o'lchansin (`Text` uslubni shu bilan birlashtiradi).
  TextStyle get _name => _base.merge(UrgentServiceTile.nameStyle(_theme));

  double _width(String text, TextStyle style) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _direction,
      textScaler: _scaler,
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }

  double _height(String text, TextStyle style, double maxWidth) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _direction,
      textScaler: _scaler,
    )..layout(maxWidth: maxWidth);
    final h = p.height;
    p.dispose();
    return h;
  }

  double _fit(String text, TextStyle style, double maxWidth) =>
      FitText.fit(text, style, scaler: _scaler, direction: _direction, maxWidth: maxWidth, minScale: _minScale).scale;

  /// Bo'linmas bo'shliq.
  static const _nbsp = '\u00A0';

  /// Bir-ikki harfli so'z va undan keyingi oddiy bo'shliq ("с ", "по ", "an ").
  static final _shortWord = RegExp(r'(?<=^|\s)(\p{L}{1,2}) ', unicode: true);

  /// Ekrandagi nom: chiziqchali uzun so'z chiziqchadan bo'linadi; bir-ikki
  /// harfli so'z ("с", "по", "в") keyingisiga yopishadi — qator oxirida yolg'iz
  /// qolmaydi; 4+ so'zli nomning oxirgi ikki so'zi (juftlik [inner] ga sig'sa)
  /// birga turadi ("Ikkinchi fikr —" / "yakka advokat").
  String _prepare(String name, double inner) {
    var s = HyphenWrapText.breakHyphens(name, _name, scaler: _scaler, direction: _direction, maxWidth: inner);
    s = s.replaceAllMapped(_shortWord, (m) => '${m[1]}$_nbsp');
    if (s.contains('\n') || s.trim().split(' ').length < 4) return s;
    final last = s.lastIndexOf(' ');
    final pair = s.substring(s.lastIndexOf(' ', last - 1) + 1);
    if (_width(pair, _name) > inner) return s;
    return '${s.substring(0, last)}$_nbsp${s.substring(last + 1)}';
  }

  _Plan plan(List<String> names, double width, int columns) {
    final tileWidth = math.max(0.0, (width - UrgentServiceGrid.gap * (columns - 1)) / columns);
    // Bitta ustunda — yotiq qator: matn glif yonida.
    final row = columns == 1;
    final inner = math.max(
      1.0,
      row ? UrgentServiceTile.rowTextWidth(tileWidth) : tileWidth - UrgentServiceTile.padding.horizontal,
    );
    final shown = [for (final n in names) _prepare(n, inner)];
    var k = 1.0;
    for (final s in shown) {
      k = math.min(k, _fit(s, _name, inner));
    }
    final name = FitText.scaled(_name, k);
    var text = 0.0;
    for (final s in shown) {
      text = math.max(text, _height(s, name, inner));
    }
    return _Plan(
      columns: columns,
      shown: shown,
      nameScale: k,
      // O'lchov yaxlitlashidan zaxira: matn joyidan hech qachon oshmaydi.
      textHeight: text + 2,
      minHeight: row
          ? UrgentServiceTile.rowGlyphHeight
          : math.max(0.0, tileWidth / UrgentServiceGrid.aspect - UrgentServiceTile.padding.vertical),
    );
  }
}

/// Xizmatlar yuklanayotganda: 2 ustunda 6 ta karta shakli (glif, nom) —
/// ma'lumot kelganda joylar sakramaydi. "Harakatni kamaytirish"da to'lqinsiz.
class UrgentServiceGridSkeleton extends StatelessWidget {
  const UrgentServiceGridSkeleton({super.key});

  static const count = 6;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      const gap = UrgentServiceGrid.gap;
      final tileWidth = math.max(0.0, (c.maxWidth - gap) / 2);
      final height = math.max(0.0, tileWidth / UrgentServiceGrid.aspect - UrgentServiceTile.padding.vertical);
      final inner = math.max(0.0, tileWidth - UrgentServiceTile.padding.horizontal);
      Widget tile() => AppCard(
        padding: UrgentServiceTile.padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Skeleton(width: UrgentServiceTile.glyphWidth, height: UrgentServiceTile.glyphHeight, radius: 14),
              const SizedBox(height: 12),
              Skeleton(width: math.min(104, inner), height: 12),
              const SizedBox(height: 6),
              Skeleton(width: math.min(72, inner), height: 12),
            ],
          ),
        ),
      );
      return Column(
        children: [
          for (var i = 0; i < count; i += 2) ...[
            if (i > 0) const SizedBox(height: gap),
            Row(
              children: [
                Expanded(child: tile()),
                const SizedBox(width: gap),
                Expanded(child: tile()),
              ],
            ),
          ],
        ],
      );
    },
  );
}
