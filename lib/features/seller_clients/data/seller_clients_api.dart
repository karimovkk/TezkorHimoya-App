import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// Advokat/yuristning mijozlar bazasi (web `ClientsPanel`, `ClientDetailModal`):
///
/// - `GET /lawyers/me/clients` — ro'yxat;
/// - `GET /lawyers/me/clients/{id}` — mijoz kartasi (404 — bu mijoz bilan ish yo'q);
/// - `POST /lawyers/me/clients` — qo'lda mijoz qo'shish;
/// - `POST /conflicts/check` — manfaatlar to'qnashuvi tekshiruvi.
///
/// Mijoz kartasidagi buyurtmalar va nazorat ro'yxati — sotuvchi buyurtma
/// sahifasi bilan bir xil yo'llar (web `marketplace.ts`, `marketRuntime.ts`):
///
/// - `GET /marketplace/me/orders?role_view=seller&limit&offset` — ro'yxat;
/// - `GET /marketplace/me/orders/{id}` — tafsilot;
/// - `GET {checklist_url}` (standart `/marketplace/orders/{id}/checklist`);
/// - `PATCH /marketplace/orders/{id}/checklist/{itemRef}` `{status, comment, files, images?}`.
///
/// Mijozlar yo'llari kontakt filtriga kirmaydi: ma'lumot faqat advokatning
/// o'zida (mijozga yuborilmaydi); nazorat ro'yxati izohi esa filtrdan o'tadi.
class SellerClientsApi {
  SellerClientsApi(this._api);

  final ApiClient _api;

  static const clientsPath = '/lawyers/me/clients';
  static const conflictPath = '/conflicts/check';
  static const ordersPath = '/marketplace/me/orders';

  static String clientPath(String id) => '$clientsPath/${Uri.encodeComponent(id)}';

  static String orderPath(String id) => '$ordersPath/${Uri.encodeComponent(id)}';

  /// Standart nazorat ro'yxati yo'li.
  static String checklistPath(String orderId) => '/marketplace/orders/${Uri.encodeComponent(orderId)}/checklist';

  Future<dynamic> clients() => _api.get(clientsPath);

  Future<dynamic> client(String id) => _api.get(clientPath(id));

  Future<dynamic> create(Map<String, dynamic> body) => _api.post(clientsPath, body: body);

  Future<dynamic> checkConflict(Map<String, dynamic> body) => _api.post(conflictPath, body: body);

  /// Sotuvchining buyurtmalari (sahifa).
  Future<dynamic> orders({required int limit, required int offset}) =>
      _api.get(ordersPath, query: {'role_view': 'seller', 'limit': limit, 'offset': offset});

  Future<dynamic> order(String id) => _api.get(orderPath(id));

  /// [path] — xavfsiz yo'l ([clientChecklistPath]).
  Future<dynamic> checklist(String path) => _api.get(path);

  Future<dynamic> updateChecklistItem(String orderId, String itemRef, Map<String, dynamic> body) =>
      _api.patch('${checklistPath(orderId)}/${Uri.encodeComponent(itemRef)}', body: body);
}

final _unsafe = RegExp(r'[\\\s]|%2e|%2f|%5c', caseSensitive: false);

/// Buyurtma bergan nazorat ro'yxati havolasi ([url]) faqat
/// `/marketplace/…/checklist` yo'li bo'lsa ishlatiladi (domen va so'rov
/// qismi tashlanadi — Bearer token faqat o'z backendimizga), aks holda
/// standart yo'l (web `marketActionPath`).
String clientChecklistPath(String orderId, String url) {
  final fallback = SellerClientsApi.checklistPath(orderId);
  final raw = url
      .trim()
      .replaceFirst(RegExp(r'^https?://[^/]+', caseSensitive: false), '')
      .replaceFirst(RegExp(r'^/api/backend(?=/)'), '');
  if (raw.isEmpty) return fallback;
  final path = raw.split(RegExp('[?#]')).first;
  if (!RegExp(r'^/marketplace/[^/]').hasMatch(path) || !path.endsWith('/checklist')) return fallback;
  if (path.contains('..') || path.contains('//') || _unsafe.hasMatch(path)) return fallback;
  return path;
}

final sellerClientsApiProvider = Provider<SellerClientsApi>((ref) => SellerClientsApi(ref.watch(apiClientProvider)));
