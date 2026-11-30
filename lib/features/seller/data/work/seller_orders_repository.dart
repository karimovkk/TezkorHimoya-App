import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/paged.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_completion.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_start_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_cancellation_review.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_file_ref.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_form.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

final sellerOrdersRepositoryProvider = Provider<SellerOrdersRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return SellerOrdersRepository(SellerOrdersApi(client), OffersApi(client), calls: ref.read(callStarterProvider));
});

/// Sotuvchining marketplace buyurtmalari: JSON → modellar, ish jarayoni
/// amallari (boshlash, nazorat ro'yxati, yakunlash, bekor qilishni so'rash).
///
/// Web: `law/lib/services/marketplace.ts`, `marketRuntime.ts`.
class SellerOrdersRepository {
  SellerOrdersRepository(this._api, this._offers, {this._calls});

  final SellerOrdersApi _api;
  final OffersApi _offers;

  /// Qo'ng'iroq boshlovchi (mijoz tomoni va chat bilan bitta yo'l).
  final CallStarter? _calls;

  static const pageSize = 20;

  /// Sotuvchiga yuborilgan, javob kutayotgan holatlar (`GET /orders` da).
  static const sellerWaiting = {'sent_to_seller', 'awaiting_seller', 'assigned', 'seller_assigned'};

  /// Sahifa. `count` umumiy son bo'lmasligi mumkin: to'liq sahifa kelsa
  /// "yana bor" deb hisoblanadi.
  Future<Page<SellerOrder>> page({int offset = 0, int limit = pageSize}) async {
    final body = await _api.list(limit: limit, offset: offset);
    final items = mapList(listFrom(body, const ['items']), SellerOrder.fromJson).where((o) => o.id.isNotEmpty).toList();
    final count = intOf(dict(body)['count'], items.length);
    final shown = offset + items.length;
    final total = count > shown ? count : (items.length >= limit ? shown + 1 : shown);
    return Page(items: items, total: total, offset: offset);
  }

  /// Ro'yxat boshi: kamida [count] qator, sahifa-sahifa ([pageSize] tadan).
  /// Yangilashda allaqachon ochilgan sahifalar ham qayta o'qiladi — ro'yxat
  /// qisqarmaydi va keyingi `offset` to'g'ri qoladi.
  Future<Page<SellerOrder>> head(int count) async {
    var all = await page();
    while (all.hasMore && all.items.length < count) {
      final next = await page(offset: all.items.length);
      if (next.items.isEmpty) break;
      all = all.append(next);
    }
    return all;
  }

  /// Sotuvchi ro'yxatida hali yo'q, javob kutayotgan marketplace buyurtmalari
  /// (`GET /orders` dan, 20 tagacha, tafsilotlar parallel o'qiladi — web
  /// `Promise.allSettled`). Xato bo'lgan tafsilot tashlanadi.
  Future<List<SellerOrder>> assignments(Set<String> known) async {
    final rows = listFrom(await _offers.list(), const ['orders', 'items']).map(dict).toList();
    final ids = rows
        .where(
          (r) =>
              str(r['source']).toLowerCase() == 'marketplace' &&
              sellerWaiting.contains(str(r['status']).toLowerCase()) &&
              !known.contains(str(r['id'])),
        )
        .map((r) => str(r['id']))
        .where((id) => id.isNotEmpty)
        .take(20)
        .toList();
    final got = await Future.wait(
      ids.map((id) async {
        try {
          final body = dict(await _api.detail(id));
          final raw = body['order'] is Map ? dict(body['order']) : body;
          final o = SellerOrder.fromJson(raw);
          return o.id.isNotEmpty ? o : null;
        } on ApiError {
          // Bittasi ochilmasa, qolganlari ko'rinaveradi.
          return null;
        }
      }),
    );
    return got.whereType<SellerOrder>().toList();
  }

  /// Tafsilot. Kodli 404 — null. Yo'l yo'q (405 yoki kodsiz 404) bo'lsa
  /// ro'yxat sahifalab qidiriladi (50 tadan, 10 sahifagacha).
  Future<SellerOrder?> detail(String orderId) async {
    try {
      final raw = SellerOrder.pick(await _api.detail(orderId), orderId);
      if (raw != null) return SellerOrder.fromJson(raw);
    } on ApiError catch (e) {
      if (!_routeMissing(e)) {
        if (e.status == 404) return null;
        rethrow;
      }
    }
    return _find(orderId);
  }

  static bool _routeMissing(ApiError e) {
    if (e.errorCode.isNotEmpty) return false;
    if (e.status == 405) return true;
    final m = (e.message ?? '').trim();
    return e.status == 404 && (m.isEmpty || m.toLowerCase() == 'not found');
  }

  Future<SellerOrder?> _find(String orderId) async {
    const size = 50;
    final seen = <String>{};
    var offset = 0;
    for (var page = 0; page < 10; page++) {
      final body = await _api.list(limit: size, offset: offset);
      final items = mapList(
        listFrom(body, const ['items']),
        SellerOrder.fromJson,
      ).where((o) => o.id.isNotEmpty).toList();
      for (final o in items) {
        if (o.id == orderId) return o;
      }
      final repeated = items.any((o) => seen.contains(o.id));
      seen.addAll(items.map((o) => o.id));
      offset += size;
      final count = intOf(dict(body)['count'], items.length);
      if (repeated || items.length < size || (count > items.length && offset >= count)) break;
    }
    return null;
  }

  Future<OrderStartResult> start(SellerOrder o) async =>
      OrderStartResult.fromJson(dict(await _api.start(o.id, o.urls.start)), orderId: o.id);

  /// Natija bilan yakunlash: avval `complete-v2` (server havolasi, keyin
  /// standart yo'l), yo'l yo'q bo'lsa eski `…/complete`.
  Future<OrderCompletion> complete(SellerOrder o, {required String text, required List<WorkFileRef> files}) async {
    final built = '/marketplace/orders/${enc(o.id)}/complete-v2';
    final served = workActionPath(o.urls.complete, built, allow: WorkActionTail.complete);
    final paths = served == built ? [built] : [served, built];
    final v2 = {
      'result_text': text.trim(),
      'result_files': [
        for (final f in files)
          if (f.id.isNotEmpty) {'id': f.id, 'name': f.name},
      ],
    };
    for (final path in paths) {
      try {
        return OrderCompletion.fromJson(dict(await _api.completeV2(path, v2)));
      } on ApiError catch (e) {
        if (!_routeMissing(e)) rethrow;
      }
    }
    final legacy = await _api.completeLegacy(o.id, {
      'result_text': text.trim(),
      'result_files': [
        for (final f in files) {'file_id': f.id, 'file_name': f.name, 'download_url': f.url},
      ],
    });
    return OrderCompletion.legacyJson(dict(legacy));
  }

  /// Bekor qilish (`cancel_url`, sabab bilan).
  Future<void> cancel(SellerOrder o, String reason) => _api.cancel(o.id, o.urls.cancel, reason.trim());

  Future<OrderChecklist> checklist(SellerOrder o) async =>
      OrderChecklist.fromJson(await _api.checklist(o.id, o.urls.checklist), orderId: o.id);

  /// Bandni saqlash. Javobda to'liq ro'yxat bo'lsa — u, aks holda null
  /// (chaqiruvchi ro'yxatni qayta o'qiydi).
  Future<OrderChecklist?> updateChecklistItem(
    String orderId,
    ChecklistItem item, {
    required ChecklistStatus status,
    required String comment,
    required List<WorkFileRef> files,
    List<WorkFileRef>? images,
  }) async {
    List<Map<String, String>> refs(List<WorkFileRef> list) => [
      for (final f in list)
        if (f.id.isNotEmpty) {'id': f.id, 'name': f.name},
    ];
    final body = <String, dynamic>{
      'status': status.wire,
      'comment': comment.trim(),
      'files': refs(files),
      if (images != null) 'images': refs(images),
    };
    final res = await _api.updateChecklistItem(orderId, item.ref, body);
    final d = dict(res);
    final hasList = res is List || d['items'] is List || d['checklist'] is List || dict(d['checklist']).isNotEmpty;
    return hasList ? OrderChecklist.fromJson(res, orderId: orderId) : null;
  }

  /// Dalil faylini yuklaydi: nazorat ro'yxati bergan yo'lga, bo'lmasa
  /// buyurtma chatiga. Javobda id bo'lmasa — xato.
  Future<WorkFileRef> uploadEvidence(SellerOrder o, ChecklistUpload? upload, WorkUpload file, String caption) async {
    if (upload == null) return uploadToChat(o.roomId, file, caption);
    final fields = <String, String>{...upload.fields};
    if (upload.isSecureChatUpload) {
      fields.putIfAbsent('message_type', () => 'file');
      if (caption.isNotEmpty) fields.putIfAbsent('content', () => caption);
    }
    final res = dict(
      await _api.uploadEvidence(
        upload.url,
        upload.method,
        () => workForm(file, field: upload.field, fields: fields),
        fields,
      ),
    );
    final ref = WorkFileRef.uploaded(res, file.name);
    if (ref.id.isEmpty) throw ApiError(502, message: 'upload_without_id');
    return ref;
  }

  /// Buyurtma chatiga fayl (natija yoki dalil).
  Future<WorkFileRef> uploadToChat(String roomId, WorkUpload file, String caption) async {
    final fields = {'message_type': 'file', if (caption.isNotEmpty) 'content': caption};
    final res = dict(await _api.uploadToChat(roomId, () => workForm(file, fields: fields), fields));
    return WorkFileRef.secureMessage(res, roomId: roomId, fallbackName: file.name);
  }

  Future<SellerCancellationReview> requestCancellationReview(SellerOrder o, String reason) async =>
      SellerCancellationReview.fromJson(
        dict(await _api.requestCancellationReview(o.id, o.urls.cancellationReview, reason.trim())),
      );

  /// Faylni Bearer bilan yuklaydi; havola backendga tegishli bo'lmasa null.
  Future<DownloadedFile?> download(String url) async {
    final path = workBackendPath(url);
    return path == null ? null : _api.download(path);
  }

  /// Xizmatning ish vaqtidagi sozlamasi ([placement] — backend joy kaliti,
  /// [ServiceRuntime.readyPlacement] yoki `in_progress`).
  Future<ServiceRuntime> runtime(String serviceId, String placement) async =>
      ServiceRuntime.fromJson(dict(await _api.runtimeConfiguration(serviceId, placement)), placement: placement);

  /// Buyurtma chatiga bog'langan hujjat yozuvi (oxirgisi): `GET
  /// /secure-chats/{room}` → `document_lawyer_request_ids`. Xato yoki yo'q
  /// bo'lsa '' (hujjat chatda almashinadi — web `roomDocumentRecordId`).
  Future<String> roomDocumentRecordId(String roomId) async {
    if (roomId.isEmpty) return '';
    try {
      final d = dict(await _api.secureRoom(roomId));
      final ids = listOf(d['document_lawyer_request_ids'] ?? dict(d['room'])['document_lawyer_request_ids'])
          .map((x) => (x is String ? x : str(dict(x)['id'])).trim())
          .where((x) => x.isNotEmpty)
          .toList();
      return ids.isEmpty ? '' : ids.last;
    } on ApiError {
      return '';
    }
  }

  /// Buyurtma chatida qo'ng'iroq — yadrodagi [CallStarter] orqali (mijoz
  /// tomoni va chat bilan bitta qoida): xonada jonli qo'ng'iroq bo'lsa
  /// (masalan, mijoz boshlagan) — yangisi yaratilmaydi, unga qo'shiladi
  /// (chaqiruvchi emas); o'zim boshlagan "osilib qolgan" qo'ng'iroq avval
  /// tugatiladi; yangisida mijoz taklif qilinadi (`participant_user_ids`;
  /// rad etilsa — ro'yxatsiz), nomi — xizmat, ish raqami yoki "Tezkor
  /// Himoya" (web `OrderActions`). [title] — qo'ng'iroq ekranidagi nom
  /// (mijoz), [me] — mening ID'm.
  Future<CallSession> startCall(SellerOrder o, {required bool video, required String title, String me = ''}) {
    final calls = _calls;
    if (calls == null) throw StateError('CallStarter berilmagan');
    return calls.start(
      roomId: o.roomId,
      video: video,
      title: CallStarter.orderCallTitle(serviceTitle: o.serviceTitle, workId: o.workId),
      peerName: title,
      invite: [o.clientUserId],
      me: me,
    );
  }

  /// TH AI tayyorlagan savollar (savol va nega kerakligi; bo'sh savol tashlanadi).
  Future<List<({String text, String why})>> clientQuestions(String orderId, String locale) async {
    final body = dict(await _api.clientQuestions(orderId, locale));
    return [
      for (final it in listOf(body['questions']))
        if (str(dict(it)['text']).trim().isNotEmpty)
          (text: str(dict(it)['text']).trim(), why: str(dict(it)['why']).trim()),
    ];
  }
}
