import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Yakunlashni to'sayotgan nazorat ro'yxati bandi
/// (409/422 `required_checklist_incomplete`).
///
/// Web: `normBlocking`, `marketErrorInfo`, `checklistBlockOf` (`marketRuntime.ts`).
class BlockingItem {
  const BlockingItem({required this.id, required this.title});

  final String id;
  final String title;

  static final _uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$', caseSensitive: false);
  static const _listKeys = [
    'blocking_items',
    'items',
    'blocking',
    'missing_items',
    'pending_items',
    'required_items',
    'incomplete_items',
    'checklist_items',
  ];
  static const _idKeys = [
    'blocking_item_ids',
    'missing_item_ids',
    'pending_item_ids',
    'incomplete_item_ids',
    'item_ids',
  ];

  factory BlockingItem.fromJson(Object? v, {bool idsOnly = false}) {
    if (v is String || v is num) {
      final s = '$v'.trim();
      return idsOnly || _uuid.hasMatch(s) ? BlockingItem(id: s, title: '') : BlockingItem(id: '', title: s);
    }
    final d = dict(v);
    final inner = dict(d['item'] ?? d['checklist_item']);
    return BlockingItem(
      id: trimmed(d['id'] ?? d['item_id'] ?? d['checklist_item_id'] ?? inner['id']),
      title: trimmed(
        d['title'] ?? d['name'] ?? d['label'] ?? d['text'] ?? inner['title'] ?? inner['name'] ?? inner['label'],
      ),
    );
  }

  /// Xato `required_checklist_incomplete` bo'lsa — to'sayotgan bandlar
  /// (bo'sh bo'lishi mumkin), aks holda null.
  static List<BlockingItem>? fromError(Object? e) {
    if (e is! ApiError) return null;
    final detail = dict(e.data['detail']);
    final code = e.errorCode.isNotEmpty ? e.errorCode : firstText([detail['code'], e.data['code']]);
    if (code != 'required_checklist_incomplete') return null;
    for (final k in [..._listKeys, ..._idKeys]) {
      final v = detail[k] ?? e.data[k];
      if (v is List) {
        final idsOnly = _idKeys.contains(k);
        return v
            .map((x) => BlockingItem.fromJson(x, idsOnly: idsOnly))
            .where((x) => x.id.isNotEmpty || x.title.isNotEmpty)
            .toList();
      }
    }
    return const [];
  }
}
