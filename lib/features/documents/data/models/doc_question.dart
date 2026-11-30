import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Shablon savoli (anketa maydoni). Shablon, so'rov va xizmat maydonlari
/// bir xil shaklda o'qiladi.
///
/// Web: `normQuestion`, `sortFields` (`law/lib/services/backend.ts`).
class DocQuestion {
  const DocQuestion({
    required this.name,
    required this.label,
    this.required = false,
    this.type,
    this.step,
    this.placeholder,
    this.hint,
    this.options = const [],
    this.order,
  });

  /// Javob kaliti (`answers` dagi nom).
  final String name;
  final String label;
  final bool required;

  /// `text`, `textarea`, `date`, `phone`, `email`, `number`, `select`, ...
  final String? type;
  final int? step;
  final String? placeholder;
  final String? hint;
  final List<String> options;
  final num? order;

  factory DocQuestion.fromJson(Map<String, dynamic> j) {
    final name = strOrNull(j['name']) ?? str(j['key']);
    final rawOptions = j['options'] ?? j['choices'];
    final options = <String>[];
    for (final o in listOf(rawOptions)) {
      if (o is Map) {
        final od = dict(o);
        final v = str(od['value'] ?? od['label']).trim();
        if (v.isNotEmpty) options.add(v);
      } else {
        final v = str(o).trim();
        if (v.isNotEmpty) options.add(v);
      }
    }
    final orderRaw = j['order'] ?? j['sort_order'];
    final step = j['step'];
    return DocQuestion(
      name: name,
      label: strOrNull(j['label']) ?? name,
      required: boolOf(j['required']),
      type: strOrNull(j['type'] ?? j['field_type']),
      step: step is num ? step.round() : null,
      placeholder: strOrNull(j['placeholder'] ?? j['example']),
      hint: strOrNull(j['hint'] ?? j['tooltip']),
      options: options,
      order: orderRaw is num ? orderRaw : null,
    );
  }

  /// Maydonlar ro'yxati `order`/`sort_order` bo'yicha (barqaror) tartiblanadi:
  /// tartib raqami yo'qlari oxirida, o'z o'rnida qoladi.
  static List<DocQuestion> sorted(Iterable<DocQuestion> fields) {
    final indexed = fields.toList().asMap().entries.toList();
    indexed.sort((a, b) {
      final ao = a.value.order;
      final bo = b.value.order;
      if (ao != null && bo != null) {
        final c = ao.compareTo(bo);
        return c != 0 ? c : a.key.compareTo(b.key);
      }
      if (ao != null) return -1;
      if (bo != null) return 1;
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }

  /// Ro'yxatni o'qib tartiblaydi (nomsiz maydonlar tashlanadi).
  static List<DocQuestion> listFromJson(Object? v) =>
      sorted(mapList(v, DocQuestion.fromJson).where((q) => q.name.isNotEmpty));
}
