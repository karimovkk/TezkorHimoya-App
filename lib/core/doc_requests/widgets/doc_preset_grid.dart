import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

import '../doc_request_presets.dart';
import 'doc_preset_tile.dart';

/// To'r rejasi: ustunlar soni, hamma karta uchun bitta shrift ulushi va nom
/// qatorlari.
typedef DocPresetPlan = ({int columns, double scale, int lines});

/// Advokat oynasidagi "Qaysi hujjat kerak?" — tayyor nomlar ([DocPreset]) va
/// "Boshqa hujjat" kartalari ([DocPresetTile]); bittasi tanlanadi. Qiymat —
/// preset nomi (`DocPreset.name`) yoki [other].
///
/// Tezkor advokat formasidagi tasdiqlangan soha to'ri kabi (2026-11-21; kapsula
/// chiplar rad etilgan): odatda 3 ustun (3 + 2, oxirgi to'lmagan qator
/// o'rtada); tor ekran yoki katta matnda — 2 ustun; juda katta matnda —
/// 1 ustun, karta yotiq qator ([DocPresetTile.row]).
///
/// Shrift hamma kartada BITTA ([planOf]: eng uzun so'z sig'adigan eng kichik
/// ulush) — bitta karta qo'shnilaridan kichik ko'rinmaydi; 3 ustunda
/// [threeColumnScale], 2 ustunda [twoColumnScale] dan ko'proq kichrayishi kerak
/// bo'lsa — ustunlar kamayadi. Nom qatorlari ham hamma kartada bir xil (eng ko'p
/// qatorlisiga teng) — kartalar bir xil balandlikda, hech narsa kesilmaydi.
class DocPresetGrid extends StatelessWidget {
  const DocPresetGrid({super.key, required this.selected, required this.onSelected, this.enabled = true});

  /// "Boshqa hujjat" qiymati.
  static const other = 'other';

  /// Hamma qiymatlar tartibda.
  static List<String> get values => [for (final p in DocPreset.values) p.name, other];

  final String? selected;
  final ValueChanged<String> onSelected;
  final bool enabled;

  static const gap = 10.0;

  /// Uch ustunda nomlar shu ulushgacha kichraysa ham mayli.
  static const threeColumnScale = 0.85;

  /// Ikki ustunda — shu ulushgacha; ko'proq kerak bo'lsa — bitta ustun.
  static const twoColumnScale = 0.8;

  static const _glyphs = 'assets/images/glyphs';
  static const _services = 'assets/images/services';

  /// Hamma glif (testlar: hammasi mavjud).
  static List<String> get glyphs => [for (final v in values) glyphOf(v)];

  /// Kartadagi nom (ilova tilida).
  static String labelOf(AppLocalizations l, String value) {
    for (final p in DocPreset.values) {
      if (p.name == value) return DocRequestPresets.label(l, p);
    }
    return l.docRequestsPresetOther;
  }

  /// Bir rangli glif ("Xizmatlar" uslubidagi rasmlar): pasport — odam,
  /// ijara — uy va kalit, mehnat — guvohnoma va kaska, sud — bolg'a,
  /// boshqa — hujjat.
  static String glyphOf(String value) => switch (DocPreset.values.where((p) => p.name == value).firstOrNull) {
    DocPreset.passport => '$_glyphs/person.png',
    DocPreset.lease => '$_services/property.png',
    DocPreset.employment => '$_services/labor.png',
    DocPreset.court => '$_glyphs/gavel.png',
    null => '$_glyphs/document.png',
  };

  /// Ustunlar va umumiy shrift: [labels] — kartalar nomlari, [width] — to'r eni.
  static DocPresetPlan planOf(
    List<String> labels,
    TextStyle style,
    double width,
    TextScaler scaler,
    TextDirection direction,
  ) {
    DocPresetPlan at(int columns) {
      final row = columns == 1;
      final inner = DocPresetTile.innerWidth((width - gap * (columns - 1)) / columns, row: row);
      var k = 1.0;
      for (final label in labels) {
        k = math.min(k, DocPresetTile.scaleFor(label, style, inner, scaler, direction));
      }
      // Kartada nom kamida ikki qator joy oladi (qisqa nomli karta ham bir xil
      // balandlikda); yotiq qatorda — kamida bitta.
      var lines = row ? 1 : 2;
      for (final label in labels) {
        lines = math.max(
          lines,
          DocPresetTile.linesAt(
            label,
            style,
            k,
            inner,
            scaler,
            direction,
            align: row ? TextAlign.start : TextAlign.center,
          ),
        );
      }
      return (columns: columns, scale: k, lines: lines);
    }

    final three = at(3);
    if (three.scale >= threeColumnScale) return three;
    final two = at(2);
    if (two.scale >= twoColumnScale) return two;
    return at(1);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final style = DocPresetTile.labelStyle(Theme.of(context));
    final items = [for (final v in values) (v, labelOf(l, v))];
    return LayoutBuilder(
      builder: (context, c) {
        final plan = planOf(
          [for (final (_, label) in items) label],
          style,
          c.maxWidth,
          MediaQuery.textScalerOf(context),
          Directionality.of(context),
        );
        final columns = plan.columns;
        final cell = (c.maxWidth - gap * (columns - 1)) / columns;
        Widget tile(int i) {
          final (value, label) = items[i];
          return DocPresetTile(
            key: ValueKey('doc-preset-$value'),
            label: label,
            glyph: glyphOf(value),
            selected: value == selected,
            scale: plan.scale,
            lines: plan.lines,
            row: columns == 1,
            onTap: enabled
                ? () {
                    HapticFeedback.selectionClick();
                    onSelected(value);
                  }
                : null,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i += columns) ...[
              if (i > 0) const SizedBox(height: gap),
              if (i + columns <= items.length)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var col = 0; col < columns; col++) ...[
                      if (col > 0) const SizedBox(width: gap),
                      Expanded(child: tile(i + col)),
                    ],
                  ],
                )
              else
                // To'lmagan oxirgi qator — o'rtada, kartalar eni o'sha (3 + 2: ikkalasi o'rtada).
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var j = i; j < items.length; j++) ...[
                      if (j > i) const SizedBox(width: gap),
                      SizedBox(width: cell, child: tile(j)),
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
