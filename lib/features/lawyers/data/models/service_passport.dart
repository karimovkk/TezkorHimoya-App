import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Xizmat pasporti (`GET /services/{id}/passport`) — katalogdagi xizmat
/// haqida mijozga ko'rsatiladigan ma'lumot: tavsif, muddatlar (kunlarda,
/// "3-5" kabi oraliq yoki "3 kun" ham), format, kim bajarishi va kerakli
/// hujjatlar.
///
/// Javob `{service: {...}, passport: {...}}`; `passport` bo'lmasa maydonlar
/// yuqori darajadan o'qiladi. Ichki maydonlar o'qilmaydi.
///
/// Web: `law/lib/services/backend.ts` → `getServicePassport`, `normPassport`,
/// `executorTypesOf`.
class ServicePassport {
  const ServicePassport({
    required this.description,
    required this.requiredDocuments,
    required this.documentsListed,
    required this.standardDuration,
    required this.urgentDuration,
    required this.format,
    required this.executorTypes,
    required this.advokatRequired,
  });

  /// Xizmat tavsifi (`service.description`) — backend matni.
  final String description;

  /// Kerakli hujjatlar (har biri backend matni).
  final List<String> requiredDocuments;

  /// `required_documents` javobda ro'yxat bo'lib kelgan: bo'sh ro'yxat —
  /// "talab qilinmaydi"; maydon umuman yo'q bo'lsa — noma'lum (ko'rsatilmaydi).
  final bool documentsListed;

  /// Odatiy va shoshilinch muddat (kunlar, matn: "10", "3-5", "3 kun"); '' — yo'q.
  final String standardDuration;
  final String urgentDuration;

  /// `online` | `offline` | `hybrid` yoki katalog matni ("Онлайн").
  final String format;

  /// Kim bajaradi: `executor_types` ro'yxati (pasportda, bo'lmasa `service`
  /// ichida), ro'yxat yo'q bo'lsa — bitta `executor_type` (eski yozuvda
  /// vergul bilan bir nechta: "advokat,yurist"). Takrorlarsiz, bo'sh va
  /// "none" siz. Xom qiymatlar — nomini `passportExecutorsLabel` beradi.
  final List<String> executorTypes;

  /// Faqat advokat bajaradi.
  final bool advokatRequired;

  /// Ko'rsatadigan hech narsa yo'q.
  bool get isEmpty =>
      description.isEmpty &&
      !documentsListed &&
      standardDuration.isEmpty &&
      urgentDuration.isEmpty &&
      format.isEmpty &&
      executorTypes.isEmpty &&
      !advokatRequired;

  factory ServicePassport.fromJson(Object? body) {
    final root = dict(body);
    final service = dict(root['service']);
    final p = root['passport'] is Map ? dict(root['passport']) : root;
    final docs = p['required_documents'];
    return ServicePassport(
      description: (strOrNull(service['description']) ?? strOrNull(p['description']) ?? '').trim(),
      requiredDocuments: strList(docs),
      documentsListed: docs is List,
      standardDuration: _days(p['standard_duration']),
      urgentDuration: _days(p['urgent_duration']),
      format: str(p['format']).trim(),
      executorTypes: _executors(p, service),
      advokatRequired: boolOf(p['advokat_required']) || boolOf(service['advokat_required']),
    );
  }

  /// Muddat matni: son bo'lsa kasrsiz ("10"), "0" — yo'q.
  static String _days(Object? v) {
    final s = v is num ? (v == v.roundToDouble() ? '${v.round()}' : '$v') : str(v).trim();
    return s == '0' ? '' : s;
  }

  /// Web `executorTypesOf`: avval ro'yxat, u bo'lmasa bitta qiymat. Pasport
  /// hech narsa demasa yoki faqat `multi` desa ("bir nechta"), xizmat
  /// yozuvidagi turlar olinadi (`service.executor_types`, web `normService`) —
  /// aniq turlar ko'rinsin; ular ham bo'lmasa `multi` qoladi.
  static List<String> _executors(Map<String, dynamic> p, Map<String, dynamic> service) {
    final candidates = [
      for (final source in [p, service]) ...[
        _clean(strList(source['executor_types'])),
        _clean(str(source['executor_type']).split(',')),
      ],
    ].where((c) => c.isNotEmpty).toList();
    bool multiOnly(List<String> c) => c.length == 1 && c.first.toLowerCase() == 'multi';
    return candidates.firstWhere((c) => !multiOnly(c), orElse: () => candidates.firstOrNull ?? const []);
  }

  /// Bo'sh, "none"/"null" va takrorlar tashlanadi (Studio `NO_EXECUTOR`).
  static List<String> _clean(Iterable<String> values) => <String>{
    for (final v in values.map((e) => e.trim()))
      if (v.isNotEmpty && !const {'none', 'null', 'undefined'}.contains(v.toLowerCase())) v,
  }.toList();
}
