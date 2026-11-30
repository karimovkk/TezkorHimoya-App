/// Sahifa filtri (CamScanner'dagidek, 2026-11-24): rasmning o'zi o'zgarmaydi —
/// filtr har safar asl skandan qayta hisoblanadi, shuning uchun istalgan
/// paytda boshqasiga yoki «Asl» ga qaytish mumkin.
///
/// - [original] — skaner bergan rasm, hech narsa qilinmaydi;
/// - [auto] — yangi skanlarda standart: oq nuqta va kontrast, ranglar biroz
///   jonlanadi (qog'oz sarg'ishligi ketadi);
/// - [bright] — "sehrli rang": qog'oz bir tekis oq (soya va notekis yorug'lik
///   ketadi), yozuv to'q va ranglar yorqin;
/// - [gray] — kulrang, kontrasti tekislangan;
/// - [bw] — hujjat uchun oq-qora: har joyning o'z foniga qarab (moslashuvchan
///   chegara) — soya tushgan joyda ham yozuv toza.
enum ScanFilter {
  original,
  auto,
  bright,
  gray,
  bw;

  /// Yangi skan sahifalari uchun.
  static const standard = ScanFilter.auto;
}
