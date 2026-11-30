import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// [error] — 422 `region_invalid`: yuborilgan `region` 14 kalitdan biri emas
/// (ro'yxatdan o'tish, advokat profili, xarid). Javob shakli hujjatlarda
/// `{"code": "region_invalid", "allowed": [...]}` (tepada); FastAPI odatidagi
/// `{"detail": {"code": …}}` ham tekshiriladi (backend savoli 18).
bool isRegionInvalid(Object? error) => apiErrorHasCode(error, 'region_invalid');

/// [error] — [code] kodli backend xatosi: `detail.code`, kod ko'rinishidagi
/// `detail`, 422 elementidagi kod yoki tepadagi `code`.
bool apiErrorHasCode(Object? error, String code) {
  if (error is! ApiError) return false;
  if (error.errorCode == code) return true;
  final top = error.data['code'];
  if (top is String && top.trim() == code) return true;
  return str(dict(error.data['detail'])['code']).trim() == code;
}
