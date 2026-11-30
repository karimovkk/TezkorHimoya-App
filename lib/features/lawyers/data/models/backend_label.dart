import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Backend tarjimalari bilan keladigan yorliq: `label` + `label_i18n`
/// (`uz_latn`, `ru`, `en`). Ilova tili `uz` → `uz_latn`.
///
/// Web: `law/lib/backendLabel.ts` → `labelledOf`, `labelIn`.
class BackendLabel {
  const BackendLabel({required this.label, required this.i18n});

  final String label;
  final Map<String, String> i18n;

  bool get isEmpty => label.isEmpty && i18n.isEmpty;

  /// Ilova tilidagi matn, bo'lmasa `label`.
  String text(String lang) {
    final key = lang == 'uz' ? 'uz_latn' : lang;
    final v = i18n[key];
    return v != null && v.isNotEmpty ? v : label;
  }

  factory BackendLabel.of(Object? label, Object? labelI18n) {
    final i18n = <String, String>{};
    dict(labelI18n).forEach((k, v) {
      if (v is String && v.trim().isNotEmpty) i18n[k] = v.trim();
    });
    return BackendLabel(label: str(label).trim(), i18n: i18n);
  }

  /// `<field>_label` va `<field>_label_i18n` dan; ikkalasi ham bo'sh bo'lsa null.
  static BackendLabel? ofField(Map<String, dynamic> j, String field) {
    final l = BackendLabel.of(j['${field}_label'], j['${field}_label_i18n']);
    return l.isEmpty ? null : l;
  }
}
