import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text_parser.dart';

/// Tayyor varaq rasmlari (PDF): har varaq so'ralganda rasm qilib chiziladi.
/// Ko'ruvchi faqat ko'rinib turgan varaqlarni so'raydi, rasmlarni o'zi
/// bo'shatadi (`ui.Image.dispose`) va yopilganda [dispose] ni chaqiradi —
/// manba ko'ruvchiga topshiriladi.
abstract class DocPageImages {
  int get pageCount;

  /// [index]-varaq o'lchami (pt) — nisbati varaq ko'rinishi uchun.
  ui.Size pageSizePt(int index);

  /// [index]-varaqni [widthPx] piksel enida chizadi (balandligi — nisbatda).
  Future<ui.Image> render(int index, double widthPx);

  void dispose();
}

/// Ko'ruvchi nimani ko'rsatadi.
///
/// - [DocSource.text] — backend'ning oddiy matni (`render`/`preview`,
///   platforma hujjati) → `parseDocText` → A4 varaqlar va "O'qish";
/// - [DocSource.blocks] — tayyor bloklar (DOCX o'quvchisi) va varaq o'lchami;
/// - [DocSource.pages] — varaq rasmlari (PDF): faqat varaqlar, "O'qish" yo'q;
/// - [DocSource.load] — yuklanadigan manba: yuklanguncha skelet, xatoda
///   "Qayta urinish" (yuklovchi qayta chaqiriladi).
@immutable
sealed class DocSource {
  const DocSource();

  /// [placeholders] — `{Yorliq}`/`{{field}}` to'ldiriladigan joymi (standart —
  /// ha); [labels] — `{{field}}` kalitlarining yorliqlari.
  const factory DocSource.text(String text, {bool placeholders, Map<String, String> labels}) = DocTextSource;

  const factory DocSource.blocks(List<DocBlock> blocks, [DocPageSpec spec]) = DocBlocksSource;

  const factory DocSource.pages(DocPageImages images) = DocPagesSource;

  const factory DocSource.load(Future<DocSource> Function() loader) = DocLoadSource;
}

/// Oddiy matn manbai.
final class DocTextSource extends DocSource {
  const DocTextSource(this.text, {this.placeholders = true, this.labels = const {}});

  final String text;
  final bool placeholders;
  final Map<String, String> labels;

  /// Matn → bloklar (A4).
  List<DocBlock> parse() => parseDocText(text, placeholders: placeholders, labels: labels);

  @override
  bool operator ==(Object other) =>
      other is DocTextSource &&
      other.text == text &&
      other.placeholders == placeholders &&
      mapEquals(other.labels, labels);

  @override
  int get hashCode =>
      Object.hash(text, placeholders, Object.hashAllUnordered(labels.entries.map((e) => (e.key, e.value))));
}

/// Tayyor bloklar manbai (DOCX).
final class DocBlocksSource extends DocSource {
  const DocBlocksSource(this.blocks, [this.spec = DocPageSpec.a4]);

  final List<DocBlock> blocks;
  final DocPageSpec spec;

  @override
  bool operator ==(Object other) => other is DocBlocksSource && listEquals(other.blocks, blocks) && other.spec == spec;

  @override
  int get hashCode => Object.hash(Object.hashAll(blocks), spec);
}

/// Varaq rasmlari manbai (PDF).
final class DocPagesSource extends DocSource {
  const DocPagesSource(this.images);

  final DocPageImages images;

  @override
  bool operator ==(Object other) => other is DocPagesSource && identical(other.images, images);

  @override
  int get hashCode => identityHashCode(images);
}

/// Yuklanadigan manba.
final class DocLoadSource extends DocSource {
  const DocLoadSource(this.loader);

  final Future<DocSource> Function() loader;

  @override
  bool operator ==(Object other) => other is DocLoadSource && identical(other.loader, loader);

  @override
  int get hashCode => identityHashCode(loader);
}
