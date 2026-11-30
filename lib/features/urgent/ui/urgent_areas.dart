import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_names.dart';

/// So'rov sohalari: backend slugi (`jinoiy`, `fuqarolik`, ...) → to'liq nom
/// (so'rov tafsilotlaridagi "Soha" qatori uchun).
abstract final class UrgentAreas {
  /// `mamuriy` va `ma'muriy` ikkalasi ham uchraydi.
  static String _key(String slug) => slug.trim().toLowerCase().replaceAll(RegExp("['`‘’ʻʼ]"), '');

  /// To'liq nom; noma'lum slug — backend slugi o'qiladigan ko'rinishda.
  static String label(AppLocalizations l, String slug) => switch (_key(slug)) {
    'jinoiy' => l.urgentAreaCriminal,
    'fuqarolik' => l.urgentAreaCivil,
    'oila' => l.urgentAreaFamily,
    'mehnat' => l.urgentAreaLabor,
    'mamuriy' => l.urgentAreaAdministrative,
    'iqtisodiy' => l.urgentAreaEconomic,
    'soliq' => l.urgentAreaTax,
    _ => UrgentNames.humanize(slug),
  };
}
