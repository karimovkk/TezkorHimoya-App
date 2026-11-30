import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Chat qulfiga ta'sir qiladigan buyurtma hodisasi.
enum ChatOrderSignalKind {
  /// Buyurtma yakunlandi: chat darhol faqat o'qish uchun, qo'ng'iroqsiz.
  completed,

  /// Buyurtma qabul qilindi yoki yangilandi: qulf qayta o'qiladi.
  update,
}

/// `/ws/users/me` dagi buyurtma hodisasidan chat qulfi uchun signal:
/// `marketplace.*` yoki `notification.created` (`data.event`:
/// `marketplace_*`). Boshqa hodisalar — null.
///
/// Web: `marketSignalOf` (lib/services/marketplace.ts) va buyurtma qulfi
/// (components/marketplace/order/lock.ts).
class ChatOrderSignal {
  const ChatOrderSignal(this.kind, {this.orderId = '', this.roomId = ''});

  final ChatOrderSignalKind kind;
  final String orderId;

  /// Faqat yangilanish signali uchun: buyurtma id'si bo'lmasa xona bo'yicha moslanadi.
  final String roomId;

  bool get completed => kind == ChatOrderSignalKind.completed;

  /// Shu buyurtma xonasiga tegishlimi. Yakun — faqat buyurtma id'si bo'yicha;
  /// yangilanish — id bo'lsa u bo'yicha, bo'lmasa xona bo'yicha.
  bool concerns(String orderId, String roomId) {
    if (this.orderId.isNotEmpty) return this.orderId == orderId;
    return !completed && roomId.isNotEmpty && this.roomId == roomId;
  }

  static ChatOrderSignal? tryParse(Map<String, dynamic> ev) {
    final name = str(ev['event']);
    if (name.startsWith('marketplace.')) return _market(name, ev);
    if (name == 'notification.created') return _notice(dict(dict(ev['notification'])['data']));
    return null;
  }

  static ChatOrderSignal? _market(String name, Map<String, dynamic> ev) {
    final srcs = _sources(ev);
    final runtime = _runtime(name.substring('marketplace.'.length));
    if (runtime != null) {
      return runtime ? ChatOrderSignal(ChatOrderSignalKind.completed, orderId: _orderId(srcs, payload: true)) : null;
    }
    final kind = _special(name) ?? (_updateName.hasMatch(name) ? _Kind.update : _Kind.other);
    return switch (kind) {
      _Kind.completed => ChatOrderSignal(ChatOrderSignalKind.completed, orderId: _orderId(srcs)),
      _Kind.update => _update(_orderId(srcs), _roomId(srcs)),
      _Kind.other => null,
    };
  }

  static ChatOrderSignal? _notice(Map<String, dynamic> data) {
    final inner = str(data['event']).trim();
    final orderId = str(data['order_id']).trim();
    if (!inner.startsWith('marketplace_')) return null;
    final runtime = _runtime(inner.substring('marketplace_'.length));
    if (runtime != null) {
      return runtime
          ? ChatOrderSignal(ChatOrderSignalKind.completed, orderId: _orderId(_sources(data), payload: true))
          : null;
    }
    final kind = _special(inner) ?? (_updateName.hasMatch(inner) ? _Kind.update : _Kind.other);
    return switch (kind) {
      _Kind.completed => ChatOrderSignal(ChatOrderSignalKind.completed, orderId: orderId),
      _Kind.update => _update(orderId, str(data['room_id']).trim()),
      _Kind.other => null,
    };
  }

  static ChatOrderSignal? _update(String orderId, String roomId) => orderId.isEmpty && roomId.isEmpty
      ? null
      : ChatOrderSignal(ChatOrderSignalKind.update, orderId: orderId, roomId: roomId);

  /// Qulfni qayta o'qitadigan hodisa nomlari (backend so'zlari: buyurtma rasmiylashtirildi yoki tasdiqlandi).
  static final _updateName = RegExp('paid|approved');

  /// Web `runtimeKind`: true — `order_completed`; false — boshqa "runtime"
  /// hodisa (shartlar, ish boshlandi, nazorat ro'yxati, kelishuv, bekor qilish
  /// ko'rigi); null — runtime hodisa emas.
  static bool? _runtime(String tail) {
    if (tail == 'order_completed') return true;
    if (const {'rule_accepted', 'order_started', 'checklist_updated'}.contains(tail)) return false;
    if (const ['cancellation_review', 'cancellation_chat', 'negotiation'].any(tail.contains)) return false;
    return null;
  }

  /// Web `specialKind`. Tartib muhim: operator yopishi va qo'shimcha
  /// kelishuvning "yakunlandi"si buyurtma yakuni emas.
  static _Kind? _special(String name) {
    if (name.endsWith('order_accepted')) return _Kind.update;
    if (_otherSpecial.hasMatch(name) || name.contains('additional_') || name.contains('refund')) {
      return _Kind.other;
    }
    if (_completedName.hasMatch(name)) return _Kind.completed;
    return null;
  }

  static final _otherSpecial = RegExp(
    r'(assignment_received|complaint_resolved|complaint_created|'
    r'assignment_deadline_soon|contact_(started|sla_breached)|reassignment_(started|accepted|declined|expired))$',
  );
  static final _completedName = RegExp(r'order_completed|order_complete$|_completed$');
  static final _roomInUrl = RegExp(r'/secure-chats/([^/?#]+)');

  /// Hodisa manbalari (web `signalSources`): ildiz, `data`, `payload`,
  /// `data.payload`, `data.data` va ichidagi `review` /
  /// `cancellation_review` / `negotiation` / `resolution`.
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

  /// `order_id` / `marketplace_order_id`, keyin `order.id`. Yakun hodisasida
  /// yukning o'zi buyurtma bo'lishi mumkin ([payload]).
  static String _orderId(List<Map<String, dynamic>> srcs, {bool payload = false}) {
    final id = _pickStr(srcs, const ['order_id', 'marketplace_order_id']);
    if (id.isNotEmpty) return id;
    final nested = _pickIn(srcs, const ['order'], const ['id']);
    if (nested.isNotEmpty || !payload) return nested;
    return _pickStr(srcs.skip(1).where(_orderShaped).toList(), const ['id']);
  }

  static bool _orderShaped(Map<String, dynamic> d) =>
      !d.containsKey('order_id') &&
      d.containsKey('status') &&
      const ['work_id', 'service_id', 'lawyer_user_id', 'client_user_id'].any(d.containsKey);

  static String _roomId(List<Map<String, dynamic>> srcs) {
    final id = _pickStr(srcs, const ['room_id', 'secure_chat_room_id', 'chat_room_id']);
    if (id.isNotEmpty) return id;
    final nested = _pickIn(srcs, const ['chat', 'order'], const ['room_id', 'secure_chat_room_id']);
    if (nested.isNotEmpty) return nested;
    final own = _pickStr(srcs, const ['chat_url']);
    final url = own.isNotEmpty ? own : _pickIn(srcs, const ['order'], const ['chat_url']);
    return _roomInUrl.firstMatch(url)?.group(1) ?? '';
  }

  /// Birinchi bo'sh bo'lmagan matn yoki son (web `pickStr`).
  static String _pickStr(List<Map<String, dynamic>> srcs, List<String> keys) {
    for (final s in srcs) {
      for (final k in keys) {
        final v = s[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
        if (v is num && v.isFinite) return '$v';
      }
    }
    return '';
  }

  /// Ichki obyektdagi maydon (web `pickIn`).
  static String _pickIn(List<Map<String, dynamic>> srcs, List<String> objKeys, List<String> keys) {
    for (final s in srcs) {
      for (final o in objKeys) {
        final v = _pickStr([dict(s[o])], keys);
        if (v.isNotEmpty) return v;
      }
    }
    return '';
  }
}

enum _Kind { completed, update, other }
