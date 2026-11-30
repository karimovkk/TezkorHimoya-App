import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Backend tarjimalari bilan keladigan yorliq: `{label, label_i18n}`
/// (web `backendLabel.ts`). Til kalitlari: `uz_latn`, `ru`, `en`.
class Labelled {
  const Labelled({required this.label, required this.i18n});

  const Labelled.empty() : label = '', i18n = const {};

  final String label;
  final Map<String, String> i18n;

  factory Labelled.fromJson(Object? raw) {
    final d = dict(raw);
    return Labelled.of(d['label'], d['label_i18n']);
  }

  factory Labelled.of(Object? label, Object? i18n) {
    final map = <String, String>{};
    dict(i18n).forEach((k, v) {
      if (v is String && v.trim().isNotEmpty) map[k] = v.trim();
    });
    return Labelled(label: str(label).trim(), i18n: map);
  }

  bool get isEmpty => label.isEmpty && i18n.isEmpty;

  /// Ilova tili (`uz`/`ru`/`en`) bo'yicha matn; '' — backend yorliq bermagan.
  String textFor(String lang) => i18n[lang == 'uz' ? 'uz_latn' : lang] ?? label;
}
