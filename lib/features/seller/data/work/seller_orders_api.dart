import 'package:dio/dio.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

/// Marketplace buyurtmalari (sotuvchi): ro'yxat, tafsilot va ish jarayoni
/// amallari. Amal yo'llari buyurtma bergan havoladan (`*_url`) olinadi,
/// bo'lmasa standart yo'l.
///
/// Web: `law/lib/services/marketplace.ts`, `marketRuntime.ts`,
/// `uploadSecureMessage` (`backend.ts`).
class SellerOrdersApi {
  const SellerOrdersApi(this._api);

  final ApiClient _api;

  static String _order(String id) => '/marketplace/orders/${enc(id)}';
  static String _mine(String id) => '/marketplace/me/orders/${enc(id)}';

  /// `GET /marketplace/me/orders?role_view=seller&limit&offset`.
  Future<dynamic> list({required int limit, required int offset}) =>
      _api.get('/marketplace/me/orders', query: {'role_view': 'seller', 'limit': limit, 'offset': offset});

  /// `GET /marketplace/me/orders/{id}`.
  Future<dynamic> detail(String id) => _api.get(_mine(id));

  /// `POST {start_url}` (standart `/marketplace/orders/{id}/start`).
  Future<dynamic> start(String id, String url) =>
      _api.post(workActionPath(url, '${_order(id)}/start', allow: WorkActionTail.start));

  /// `POST {path}` — `complete-v2` `{result_text, result_files[{id,name}]}`.
  Future<dynamic> completeV2(String path, Map<String, dynamic> body) => _api.post(path, body: body);

  /// Eski yo'l: `POST /marketplace/me/orders/{id}/complete`
  /// `{result_text, result_files[{file_id,file_name,download_url}]}`.
  Future<dynamic> completeLegacy(String id, Map<String, dynamic> body) =>
      _api.post('${_mine(id)}/complete', body: body);

  /// `POST {cancel_url}` (standart `/marketplace/me/orders/{id}/cancel`) `{reason}`.
  Future<dynamic> cancel(String id, String url, String reason) =>
      _api.post(workActionPath(url, '${_mine(id)}/cancel', allow: WorkActionTail.cancel), body: {'reason': reason});

  /// `GET {checklist_url}` (standart `/marketplace/orders/{id}/checklist`).
  Future<dynamic> checklist(String id, String url) =>
      _api.get(workActionPath(url, '${_order(id)}/checklist', allow: WorkActionTail.checklist));

  /// `PATCH /marketplace/orders/{id}/checklist/{itemId}`.
  Future<dynamic> updateChecklistItem(String id, String itemRef, Map<String, dynamic> body) =>
      _api.patch('${_order(id)}/checklist/${enc(itemRef)}', body: body);

  /// Nazorat ro'yxati dalil fayli: server bergan yo'lga multipart (`POST`
  /// yoki `PUT`). Forma har urinishda qayta yasaladi (401 dan keyin ham).
  Future<dynamic> uploadEvidence(String path, String method, FormData Function() form, Map<String, String> fields) =>
      _api.upload(path, form, method: method, fields: fields);

  /// Buyurtma chatiga fayl: `POST /secure-chats/{room}/messages/upload`.
  Future<dynamic> uploadToChat(String roomId, FormData Function() form, Map<String, String> fields) =>
      _api.upload('/secure-chats/${enc(roomId)}/messages/upload', form, fields: fields);

  /// `POST {cancellation_review_url}` (standart `…/cancellation-review`) `{reason}`.
  Future<dynamic> requestCancellationReview(String id, String url, String reason) => _api.post(
    workActionPath(url, '${_order(id)}/cancellation-review', allow: WorkActionTail.cancellationReview),
    body: {'reason': reason},
  );

  /// Natija fayli (Bearer bilan).
  Future<DownloadedFile> download(String path) => _api.download(path);

  /// `GET /marketplace/services/{id}/runtime-configuration?placement=…`.
  Future<dynamic> runtimeConfiguration(String serviceId, String placement) =>
      _api.get('/marketplace/services/${enc(serviceId)}/runtime-configuration', query: {'placement': placement});

  /// `GET /secure-chats/{room}` — xona (buyurtma hujjati yozuvlari id'lari).
  Future<dynamic> secureRoom(String roomId) => _api.get('/secure-chats/${enc(roomId)}');

  /// TH AI "Mijozga savollar" (MD 2026-11-26 §5): faqat qoralama, hech narsa yubormaydi. Javob ~20 s.
  Future<dynamic> clientQuestions(String orderId, String locale) => _api.post(
    '/api/ai/client-questions',
    body: {'order_id': orderId, 'locale': locale},
    receiveTimeout: ApiClient.longReceiveTimeout,
  );
}
