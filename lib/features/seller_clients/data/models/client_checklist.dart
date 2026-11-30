import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Band holati.
enum ClientCheckStatus {
  pending('pending'),
  done('done'),
  skipped('skipped_with_reason');

  const ClientCheckStatus(this.wire);

  /// Backendga yuboriladigan qiymat.
  final String wire;

  /// Web `checklistStatusOf`.
  static ClientCheckStatus of(Object? v) {
    final s = str(v).trim().toLowerCase();
    if (RegExp(r'^(done|completed?|finished)$').hasMatch(s)) return ClientCheckStatus.done;
    if (s.startsWith('skip')) return ClientCheckStatus.skipped;
    return ClientCheckStatus.pending;
  }
}

/// Biriktirilgan dalil (fayl yoki rasm) — saqlashda o'zgarishsiz qaytariladi.
typedef ClientCheckFile = ({String id, String name});

/// Nazorat ro'yxati bandi (mijoz kartasida kerakli maydonlar).
///
/// Web: `normChecklistItem`, `checklistItemRef` (`marketRuntime.ts`).
@immutable
class ClientCheckItem {
  const ClientCheckItem({
    required this.id,
    required this.ref,
    required this.title,
    this.description = '',
    this.status = ClientCheckStatus.pending,
    this.required = false,
    this.commentRequired = false,
    this.fileRequired = false,
    this.imageRequired = false,
    this.comment = '',
    this.files = const [],
    this.images = const [],
    this.sortOrder = 0,
  });

  final String id;

  /// `PATCH …/checklist/{ref}` dagi identifikator.
  final String ref;
  final String title;
  final String description;
  final ClientCheckStatus status;
  final bool required;
  final bool commentRequired;
  final bool fileRequired;
  final bool imageRequired;

  /// Izoh yoki o'tkazish sababi.
  final String comment;
  final List<ClientCheckFile> files;
  final List<ClientCheckFile> images;
  final num sortOrder;

  bool get done => status != ClientCheckStatus.pending;

  /// Fayl yoki rasm dalili kerak — buyurtma sahifasida biriktiriladi.
  bool get needsUpload => fileRequired || imageRequired;

  /// Dalil biriktirilgan (belgini olib tashlash ularni o'chirmasin — buyurtma sahifasida).
  bool get hasEvidence => files.isNotEmpty || images.isNotEmpty;

  /// Kartadan bir bosishda belgilash/olib tashlash mumkinmi (izohli band —
  /// oyna orqali; dalil kerak yoki biriktirilgan, o'tkazilgan — buyurtma sahifasida).
  bool get quickToggle =>
      !needsUpload && !hasEvidence && status != ClientCheckStatus.skipped && (done || !commentRequired);

  ClientCheckItem withStatus(ClientCheckStatus next, {String? comment}) => ClientCheckItem(
    id: id,
    ref: ref,
    title: title,
    description: description,
    status: next,
    required: required,
    commentRequired: commentRequired,
    fileRequired: fileRequired,
    imageRequired: imageRequired,
    comment: comment ?? this.comment,
    files: files,
    images: images,
    sortOrder: sortOrder,
  );

  factory ClientCheckItem.fromJson(Map<String, dynamic> d) {
    String text(Object? v) => str(v).trim();
    final key = text(d['key'] ?? d['item_key']);
    final ownId = text(d['id'] ?? d['item_id'] ?? d['checklist_item_id']);
    final id = ownId.isNotEmpty ? ownId : key;
    final ownTitle = text(d['title'] ?? d['name'] ?? d['label'] ?? d['text']);
    final executor = text(d['executor_title']);
    final client = text(d['client_title']);
    final comment = [
      d['comment'],
      d['skip_reason'],
      d['skipped_reason'],
      d['reason'],
      d['note'],
    ].map(str).firstWhere((x) => x.trim().isNotEmpty, orElse: () => '');
    List<ClientCheckFile> refs(Object? v) => [
      for (final x in listOf(v))
        if (x is String && x.trim().isNotEmpty)
          (id: x.trim(), name: '')
        else if (x is Map && text(x['id'] ?? x['file_id']).isNotEmpty)
          (id: text(x['id'] ?? x['file_id']), name: text(x['name'] ?? x['file_name'] ?? x['filename'])),
    ];
    return ClientCheckItem(
      id: id,
      ref: ownId.isNotEmpty ? ownId : key,
      title: ownTitle.isNotEmpty ? ownTitle : (executor.isNotEmpty ? executor : client),
      description: text(d['description'] ?? d['hint']),
      status: ClientCheckStatus.of(d['status']),
      required: d['required'] == true || d['is_required'] == true,
      commentRequired: d['comment_required'] == true,
      fileRequired: d['file_required'] == true,
      imageRequired: d['image_required'] == true,
      comment: comment.trim(),
      files: refs(d['files'] ?? d['attachments']),
      images: refs(d['images'] ?? d['image_files'] ?? d['photos']),
      sortOrder: numOf(d['sort_order'] ?? d['position']),
    );
  }
}

/// Buyurtmaning nazorat ro'yxati (`GET {checklist_url}`).
///
/// Web: `normOrderChecklist` (`marketRuntime.ts`).
@immutable
class ClientChecklist {
  const ClientChecklist({required this.orderId, required this.items});

  final String orderId;

  /// `sort_order` bo'yicha.
  final List<ClientCheckItem> items;

  int get total => items.length;

  /// Bajarilgan yoki sabab bilan o'tkazilgan.
  int get done => items.where((i) => i.done).length;
  int get requiredTotal => items.where((i) => i.required).length;
  int get requiredDone => items.where((i) => i.required && i.done).length;
  double get fraction => total == 0 ? 0 : done / total;

  /// Bitta band almashtiriladi (yoki qo'shiladi).
  ClientChecklist withItem(ClientCheckItem item) {
    final at = items.indexWhere((x) => x.id == item.id);
    return ClientChecklist(
      orderId: orderId,
      items: _sorted(at >= 0 ? [for (var i = 0; i < items.length; i++) i == at ? item : items[i]] : [...items, item]),
    );
  }

  factory ClientChecklist.fromJson(Object? v, {String orderId = ''}) {
    final d = dict(v);
    final nested = dict(d['checklist']);
    final src = nested.isNotEmpty ? nested : d;
    final raw = v is List
        ? v
        : [src['items'], d['checklist'], src['checklist_items']].firstWhere((x) => x is List, orElse: () => const []);
    final items = [
      for (final m in listOf(raw).whereType<Map>())
        if (ClientCheckItem.fromJson(dict(m)) case final i when i.id.isNotEmpty || i.title.isNotEmpty) i,
    ];
    final own = str(src['order_id'] ?? d['order_id']).trim();
    return ClientChecklist(orderId: own.isNotEmpty ? own : orderId, items: _sorted(items));
  }

  /// Javobda to'liq ro'yxat bormi (`PATCH` javobi bandning o'zi bo'lishi mumkin).
  static bool hasList(Object? v) {
    final d = dict(v);
    return v is List || d['items'] is List || d['checklist'] is List || dict(d['checklist']).isNotEmpty;
  }

  static List<ClientCheckItem> _sorted(List<ClientCheckItem> items) {
    final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
    indexed.sort((a, b) {
      final c = a.$2.sortOrder.compareTo(b.$2.sortOrder);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return [for (final x in indexed) x.$2];
  }
}
