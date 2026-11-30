/// PDF yozish sozlamalari (2026-11-24, CamScanner'dagi "PDF sozlamalari"): varaq o'lchami, hoshiya,
/// sifat (fayl hajmi), parol va sahifa raqamlari.
///
/// Standart qiymatlar hozirgi xatti-harakatning o'zi: A4 (yotiq rasmga yotiq A4), hoshiyasiz, JPEG qayta
/// siqilmaydi, parolsiz, raqamsiz. [ScanPdfWriter] shu sozlamalar bilan yozadi.
library;

/// Varaq o'lchami: [auto] — varaq rasmning o'z nisbatida; [a4] / [letter] — rasm varaq ichida o'rtada.
enum ScanPageSize {
  auto,
  a4,
  letter;

  /// Varaqning qisqa va uzun tomoni (pt); [auto] da — uzun tomoni A4 niki.
  (double, double) get sidesPt => switch (this) {
    letter => (612.0, 792.0),
    _ => (595.28, 841.89),
  };
}

/// Sifat (hajm): [high] — JPEG qayta siqilmaydi; [medium] / [small] — kichraytirib qayta siqiladi.
enum ScanQuality {
  small,
  medium,
  high;

  /// Qayta siqishda rasmning uzun tomoni (piksel); [high] — o'zgarmaydi.
  int get maxSide => switch (this) {
    small => 1100,
    medium => 1600,
    high => 0,
  };

  /// Qayta siqishdagi JPEG sifati (1…100); [high] — qayta siqilmaydi.
  int get jpegQuality => switch (this) {
    small => 50,
    medium => 66,
    high => 0,
  };
}

class ScanPdfOptions {
  const ScanPdfOptions({
    this.pageSize = ScanPageSize.a4,
    this.marginPt = 0,
    this.quality = ScanQuality.high,
    this.password = '',
    this.pageNumbers = false,
  });

  final ScanPageSize pageSize;

  /// Varaq chetidan rasmgacha bo'sh joy (pt). [ScanPageSize.auto] da ham qo'llanadi.
  final double marginPt;
  final ScanQuality quality;

  /// Bo'sh emas — PDF parol bilan shifrlanadi (ochish uchun so'raladi).
  final String password;

  /// Har varaq pastida "1 / N".
  final bool pageNumbers;

  bool get encrypted => password.isNotEmpty;

  ScanPdfOptions copyWith({
    ScanPageSize? pageSize,
    double? marginPt,
    ScanQuality? quality,
    String? password,
    bool? pageNumbers,
  }) => ScanPdfOptions(
    pageSize: pageSize ?? this.pageSize,
    marginPt: marginPt ?? this.marginPt,
    quality: quality ?? this.quality,
    password: password ?? this.password,
    pageNumbers: pageNumbers ?? this.pageNumbers,
  );

  @override
  bool operator ==(Object other) =>
      other is ScanPdfOptions &&
      other.pageSize == pageSize &&
      other.marginPt == marginPt &&
      other.quality == quality &&
      other.password == password &&
      other.pageNumbers == pageNumbers;

  @override
  int get hashCode => Object.hash(pageSize, marginPt, quality, password, pageNumbers);

  /// Parol matni hech qachon logga chiqmasin.
  @override
  String toString() =>
      'ScanPdfOptions($pageSize, margin: $marginPt, $quality, encrypted: $encrypted, numbers: $pageNumbers)';
}
