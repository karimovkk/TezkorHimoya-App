import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `/ws/users/me` dagi buyurtmaga oid hodisa: `marketplace.*` yoki buyurtma
/// haqidagi `notification.created` (`marketplace_*`).
///
/// Web: `marketSignalOf` (`law/lib/services/marketplace.ts`).
class OrderRealtimeEvent {
  const OrderRealtimeEvent({required this.name, required this.orderIds, required this.workIds});

  final String name;

  /// Hodisada tilga olingan buyurtma id'lari (bo'sh bo'lishi mumkin).
  final Set<String> orderIds;
  final Set<String> workIds;

  /// Buyurtmaga oid bo'lmasa — null.
  static OrderRealtimeEvent? tryParse(Map<String, dynamic> ev) {
    final name = str(ev['event']);
    var root = ev;
    if (name == 'notification.created') {
      final data = dict(dict(ev['notification'])['data']);
      final inner = str(data['event']);
      if (!inner.startsWith('marketplace')) return null;
      root = data;
    } else if (!name.startsWith('marketplace.')) {
      return null;
    }
    final sources = _sources(root);
    final ids = <String>{};
    final works = <String>{};
    void add(Set<String> into, Object? v) {
      final s = v is String || v is num ? '$v'.trim() : '';
      if (s.isNotEmpty) into.add(s);
    }

    for (final s in sources) {
      add(ids, s['order_id']);
      add(ids, s['marketplace_order_id']);
      add(ids, dict(s['order'])['id']);
      add(works, s['work_id']);
      add(works, dict(s['order'])['work_id']);
    }
    final action = dict(ev['action'] ?? dict(ev['message'])['action']);
    add(ids, action['order_id']);
    add(ids, dict(action['order'])['id']);
    return OrderRealtimeEvent(name: name, orderIds: ids, workIds: works);
  }

  /// Hodisa manbalari: ildiz, `data`, `payload`, `data.payload`, `data.data`
  /// va ichidagi `review` / `cancellation_review` / `negotiation` /
  /// `resolution`.
  static List<Map<String, dynamic>> _sources(Map<String, dynamic> root) {
    final data = dict(root['data']);
    final out = <Map<String, dynamic>>[root];
    void add(Map<String, dynamic> s) {
      if (s.isNotEmpty && !out.contains(s)) out.add(s);
    }

    for (final s in [data, dict(root['payload']), dict(data['payload']), dict(data['data'])]) {
      add(s);
    }
    for (final s in [...out]) {
      for (final k in const ['review', 'cancellation_review', 'negotiation']) {
        add(dict(s[k]));
      }
    }
    for (final s in [...out]) {
      add(dict(s['resolution']));
    }
    return out;
  }

  /// Shu buyurtmaga tegishlimi (id'siz hodisa — ehtimol tegishli).
  bool concerns(String orderId, String workId) {
    if (orderIds.isEmpty && workIds.isEmpty) return true;
    return orderIds.contains(orderId) || (workId.isNotEmpty && workIds.contains(workId));
  }
}
