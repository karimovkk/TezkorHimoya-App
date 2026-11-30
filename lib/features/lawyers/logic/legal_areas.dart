/// 8 ta huquqiy yo'nalish (bosh sahifa yorliqlari va ro'yxat filtri).
///
/// Backendda yo'nalishlar taksonomiyasi yo'q: yo'nalish sotuvchining
/// mutaxassisliklari, xizmat nomlari va kategoriyalaridagi so'zlar bo'yicha
/// (har xil yozuvda) aniqlanadi.
///
/// Web: `law/lib/legalAreas.ts`.
class LegalArea {
  const LegalArea(this.key, this.terms);

  /// `labor` | `family` | `property` | `traffic` | `business` | `inheritance` | `criminal` | `consumer`.
  final String key;
  final List<String> terms;

  static const all = [
    LegalArea('labor', ['mehnat', 'labor', 'labour', 'employment', 'трудов', 'меҳнат', 'ishdan', 'maosh']),
    LegalArea('family', ['oila', 'family', 'nikoh', 'aliment', 'ajrash', 'vasiylik', 'семь', 'оила', 'никоҳ', 'алимент', 'развод']),
    LegalArea('property', ['realestate', 'real-estate', "ko'chmas", 'kochmas', 'ko‘chmas', 'mulk', 'ijara', 'uy-joy', 'lease', 'недвиж', 'кўчмас', 'ижара', 'аренд']),
    LegalArea('traffic', ['avto', 'ytx', 'yth', 'traffic', 'accident', "sug'urta", 'sugurta', 'дтп', 'йтҳ', 'авто', 'страхов']),
    LegalArea('business', ['biznes', 'business', 'soliq', 'tax', 'korxona', 'korporativ', 'corporate', 'iqtisod', 'economic', 'налог', 'бизнес', 'корпоратив', 'солиқ', 'иқтисод']),
    LegalArea('inheritance', ['meros', 'inherit', 'vasiyat', 'will', 'наслед', 'мерос', 'васият', 'inherited']),
    LegalArea('criminal', ['jinoy', 'criminal', 'уголов', 'жиноя', 'himoya', 'tergov', 'defense']),
    LegalArea('consumer', ["iste'molchi", 'istemolchi', 'iste‘molchi', 'consumer', 'потребит', 'истеъмолчи', 'tovar']),
  ];

  static LegalArea? byKey(String key) {
    for (final a in all) {
      if (a.key == key) return a;
    }
    return null;
  }

  static String _fold(String s) => s.toLowerCase().replaceAll(RegExp("[ʻʼ'‘’`]"), "'");

  /// Matnlardan (mutaxassisliklar, xizmatlar, kategoriyalar) birortasi shu
  /// yo'nalishga tegishlimi.
  bool matches(List<String> texts) {
    final hay = texts.map(_fold).join(' | ');
    return terms.any((t) => hay.contains(_fold(t)));
  }
}
