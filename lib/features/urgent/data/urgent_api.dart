import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';

/// Tezkor advokat HTTP so'rovlari (faqat [ApiClient] orqali).
///
/// Web manbasi: `lib/services/backend.ts` (getUrgentCatalog,
/// listMyUrgentRequests, getUrgentRequest, cancelUrgentRequest,
/// rateUrgentRequest, getCallJoinToken). Ilova yangi so'rov yaratmaydi.
class UrgentApi {
  const UrgentApi(this._api);

  final ApiClient _api;

  static String _e(String s) => Uri.encodeComponent(s);

  Future<dynamic> catalog() => _api.get('/urgent-advokat/catalog');

  /// Mijozning so'rovlari (sahifalanmagan, to'liq yozuvlar).
  Future<dynamic> mine() => _api.get('/urgent-advokat/requests/me');

  /// Bitta yozuv. Mijoz uchun ishonchsiz (404 bo'lishi mumkin, report urgent-9).
  Future<dynamic> request(String id) => _api.get('/urgent-advokat/requests/${_e(id)}');

  /// Mijoz o'z so'rovini bekor qiladi (2026-11-23): `POST
  /// /urgent-advokat/requests/{id}/cancel {reason?}` — faqat egasi; faol
  /// qo'ng'iroq ham tugaydi. Xatolar: 404 `urgent_request_not_found`, 403
  /// `urgent_request_forbidden`, 409 `urgent_request_not_cancellable {status}`.
  /// Yangi yo'l backendda bo'lmasa (404 "Not Found", 405) — eski yo'l
  /// (call-center ostida, egasiga ochiq).
  Future<dynamic> cancel(String id, String reason) async {
    try {
      return await _api.post(
        '/urgent-advokat/requests/${_e(id)}/cancel',
        body: {if (reason.trim().isNotEmpty) 'reason': reason},
      );
    } on ApiError catch (e) {
      if (!e.isRouteMissing) rethrow;
      return _api.post('/call-center/urgent-advokat/requests/${_e(id)}/cancel', body: {'reason': reason});
    }
  }

  Future<dynamic> rate(String id, Map<String, dynamic> body) =>
      _api.post('/urgent-advokat/requests/${_e(id)}/rating', body: body);

  /// Uchrashuvga qo'shilish uchun LiveKit ma'lumoti.
  Future<dynamic> joinToken(String roomId, String callId) =>
      _api.get('/secure-chats/${_e(roomId)}/calls/${_e(callId)}/join-token');

  /// Biriktirilgan fayl (faqat Bearer bilan).
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query}) => _api.download(path, query: query);
}
