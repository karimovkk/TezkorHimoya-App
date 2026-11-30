/// Advokatlar ro'yxatining mijoz tomonidagi filtrlari (server faqat
/// `sort` ni oladi, qolgani yuklangan qatorlar ustida qo'llanadi).
///
/// Bo'sh matn — filtr o'chiq.
class LawyersFilter {
  const LawyersFilter({
    this.query = '',
    this.region = '',
    this.sellerType = '',
    this.area = '',
    this.category = '',
    this.service = '',
    this.language = '',
    this.minRating = '',
    this.minExp = '',
  });

  /// Qidiruv matni (AI qidiruv ham shu matn bo'yicha).
  final String query;

  /// Hudud kaliti (`tashkent`) yoki kalitga mos kelmagan hududning kichik harfli nomi.
  final String region;

  /// `advokat` | `yurist`.
  final String sellerType;

  /// Huquqiy yo'nalish kaliti (`labor`, `family`, ...).
  final String area;

  /// Kategoriya ID (avlodlari bilan birga).
  final String category;

  /// Xizmat ID.
  final String service;

  /// Til (kichik harfda).
  final String language;

  /// `4` | `4.5`.
  final String minRating;

  /// Tajriba yillari: `3` | `5` | `10`.
  final String minExp;

  static const experienceSteps = [3, 5, 10];
  static const ratingSteps = ['4', '4.5'];

  /// Matndan tashqari faol filtrlar soni.
  int get activeCount =>
      [region, sellerType, area, category, service, language, minRating, minExp].where((v) => v.isNotEmpty).length;

  bool get isFiltering => query.trim().isNotEmpty || activeCount > 0;

  /// Filtrlar oynasidagi tanlovlar soni (tugmadagi belgi): mutaxassis
  /// belgilari (tur, hudud, reyting, tajriba, til) va [withCategory]
  /// bo'lsa — yo'nalish. Kategoriya sahifasida yo'nalish sahifaning o'zida
  /// ko'rinadi — oynada takrorlanmaydi va sanalmaydi.
  int sheetCount({bool withCategory = true}) => [
    region,
    sellerType,
    language,
    minRating,
    minExp,
    if (withCategory) category.isNotEmpty ? category : area,
  ].where((v) => v.isNotEmpty).length;

  /// Oynadagi tanlovlar tozalangan holat: matn va tanlangan xizmat qoladi,
  /// [keepCategory] bo'lsa — yo'nalish ham (kategoriya sahifasi).
  LawyersFilter clearedSheet({bool keepCategory = false}) => LawyersFilter(
    query: query,
    service: service,
    category: keepCategory ? category : '',
    area: keepCategory ? area : '',
  );

  LawyersFilter copyWith({
    String? query,
    String? region,
    String? sellerType,
    String? area,
    String? category,
    String? service,
    String? language,
    String? minRating,
    String? minExp,
  }) => LawyersFilter(
    query: query ?? this.query,
    region: region ?? this.region,
    sellerType: sellerType ?? this.sellerType,
    area: area ?? this.area,
    category: category ?? this.category,
    service: service ?? this.service,
    language: language ?? this.language,
    minRating: minRating ?? this.minRating,
    minExp: minExp ?? this.minExp,
  );

  /// Matn qolib, boshqa filtrlar tozalanadi.
  LawyersFilter clearedFilters() => LawyersFilter(query: query);

  @override
  bool operator ==(Object other) =>
      other is LawyersFilter &&
      other.query == query &&
      other.region == region &&
      other.sellerType == sellerType &&
      other.area == area &&
      other.category == category &&
      other.service == service &&
      other.language == language &&
      other.minRating == minRating &&
      other.minExp == minExp;

  @override
  int get hashCode => Object.hash(query, region, sellerType, area, category, service, language, minRating, minExp);
}
