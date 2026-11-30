/// Shoshilinch murojaatdagi vaziyat turi (`GET /sos/me` qatorining `category`).
///
/// Web: `law/components/portal/desk/apps/client/SosApp.tsx` (`CATS`).
abstract final class SosCategory {
  static const arrest = 'arrest';
  static const police = 'police';
  static const court = 'court';
  static const search = 'search';
  static const contract = 'contract';
  static const other = 'other';
}
