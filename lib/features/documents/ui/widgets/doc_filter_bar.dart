import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_button.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_pills.dart';

/// Hujjatlar filtrining ko'rinishi (C2, 2026-11-23 — Saidbek aka: ikki
/// qatorga tushgan kapsulalar "xunuk"). Ikkala variant ham bir qatorda.
enum DocFilterStyle {
  /// A (tavsiya, amalda): bitta qator kapsula, sig'masa — suriladi
  /// ([DocFilterPills]; egasi tasdiqlagan Buyurtmalar filtri uslubi).
  row,

  /// B: ixcham filtr tugmasi, tanlov pastki oynada ([DocFilterButton]).
  button,
}

/// Amaldagi ko'rinish. Egasi B ni tanlasa — shu yerda [DocFilterStyle.button]
/// (bitta qator); ikkala variantning rasmlari:
/// `flutter test test_preview/doc_filters_preview_test.dart`.
final docFilterStyleProvider = Provider<DocFilterStyle>((ref) => DocFilterStyle.row);

/// Katalog ("Huquqiy hujjatlar") va "Yuridik hujjatlarim" filtri — tanlangan
/// ko'rinishda ([docFilterStyleProvider]).
class DocFilterBar<T> extends ConsumerWidget {
  const DocFilterBar({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.title,
    required this.name,
    this.subtitles = const {},
    this.padding = EdgeInsets.zero,
  });

  /// Qiymat va yozuv, tartibda (birinchisi — "Hammasi").
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// Guruh nomi (ekran o'quvchi; B da — oyna sarlavhasi).
  final String title;

  /// B tugmasidagi nom ("Yo'nalish").
  final String name;

  /// B oynasidagi izohlar (masalan, shablonlar soni).
  final Map<T, String> subtitles;

  /// Chetlardagi joy (ekran chetidan).
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(docFilterStyleProvider)) {
    DocFilterStyle.row => DocFilterPills<T>(
      items: items,
      value: value,
      onChanged: onChanged,
      semanticLabel: title,
      padding: padding,
    ),
    DocFilterStyle.button => DocFilterButton<T>(
      items: items,
      value: value,
      onChanged: onChanged,
      title: title,
      name: name,
      subtitles: subtitles,
      padding: padding,
    ),
  };
}
