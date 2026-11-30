import 'package:tezkor_himoya_app/core/network/api_error.dart';

/// Imkoniyat hisobga ochiq emas (backend 402 qaytardi): ilova bu haqda
/// sokin bitta qator aytadi, hech qayerga yo'naltirmaydi.
bool isDocFeatureOff(Object? e) => e is ApiError && e.status == 402;
