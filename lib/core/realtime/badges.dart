import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_error.dart';
import '../network/json_read.dart';
import '../providers.dart';
import '../session/session_controller.dart';
import 'user_socket.dart';

/// Qo'ng'iroqcha, "Xabarlar" tugmasi (mijoz — sarlavhada, advokat — pastki
/// menyuda) belgilari uchun hisoblagichlar.
class BadgeCounts {
  const BadgeCounts({this.notifications = 0, this.chats = 0});
  final int notifications;
  final int chats;

  BadgeCounts copyWith({int? notifications, int? chats}) =>
      BadgeCounts(notifications: notifications ?? this.notifications, chats: chats ?? this.chats);
}

/// O'qilmagan bildirishnomalar (REST + `/ws/users/me`) va chatlar soni.
///
/// - Bildirishnomalar: `GET /notifications/unread-count` (`count` | `unread` |
///   `unread_count`) — birinchi yuklashda, qayta ulanganda va lokal o'qishdan keyin;
///   socketdagi `unread_count` qiymatlari darhol qo'llanadi. Soni yo'q
///   `notification.created` (+1) va `notification.read` (−1) takrorlansa (bir
///   hodisa ikki marta kelishi mumkin) — bildirishnoma id'si bo'yicha bir marta
///   (oxirgi [BadgesController.dedupWindow] ta id).
/// - Chatlar: chat bo'limi [BadgesController.setChats] orqali yangilaydi —
///   xonalar ombori (`chatRoomsProvider`) kirgandan boshlab ilova bo'yi tirik
///   (`app.dart`) va `/ws/users/me` hodisalari bilan yangilanadi, shuning uchun
///   son chatlar ro'yxati ochilmasa ham to'g'ri (2026-11-18 dan mijozda
///   "Xabarlar" pastki menyuda emas).
final badgesProvider = NotifierProvider<BadgesController, BadgeCounts>(BadgesController.new);

class BadgesController extends Notifier<BadgeCounts> {
  StreamSubscription<Map<String, dynamic>>? _sub;
  StreamSubscription<void>? _reconnect;

  /// Shuncha oxirgi bildirishnoma id'si eslab qolinadi (takror kadrlar uchun).
  static const dedupWindow = 50;

  /// Ko'rilgan `notification.created` / `notification.read` id'lari (qo'shilish
  /// tartibida — eng eskisi birinchi).
  final _created = <String>{};
  final _read = <String>{};

  @override
  BadgeCounts build() {
    final signedIn = ref.watch(sessionProvider.select((s) => s.isSignedIn));
    _sub?.cancel();
    _reconnect?.cancel();
    _created.clear();
    _read.clear();
    if (!signedIn) return const BadgeCounts();
    final socket = ref.watch(userSocketProvider);
    _sub = socket.events.listen(_onEvent);
    _reconnect = socket.reconnected.listen((_) => refreshNotifications());
    ref.onDispose(() {
      _sub?.cancel();
      _reconnect?.cancel();
    });
    Future.microtask(refreshNotifications);
    return const BadgeCounts();
  }

  /// `GET /notifications/unread-count`.
  Future<void> refreshNotifications() async {
    try {
      final j = dict(await ref.read(apiClientProvider).get('/notifications/unread-count'));
      final n = intOrNull(pick(j, const ['count', 'unread', 'unread_count']));
      if (n != null && ref.mounted) state = state.copyWith(notifications: n);
    } on ApiError {
      // Hisoblagich muhim emas — keyingi safar yangilanadi.
    }
  }

  void setNotifications(int n) => state = state.copyWith(notifications: n < 0 ? 0 : n);
  void setChats(int n) => state = state.copyWith(chats: n < 0 ? 0 : n);

  void _onEvent(Map<String, dynamic> m) {
    final event = str(m['event']);
    if (!event.startsWith('notification')) return; // notification.* va notifications.read_all
    final payload = dict(m['data']).isNotEmpty ? dict(m['data']) : m;
    final n = intOrNull(pick(payload, const ['unread_count', 'unread', 'count']));
    // Id har holda eslab qolinadi: keyingi takror (soni bilan kelmasa) tashlanadi.
    final fresh = switch (event) {
      'notification.created' => _remember(_created, createdIdOf(m)),
      'notification.read' => _remember(_read, readIdOf(m)),
      _ => true,
    };
    if (n != null) {
      // Server soni — haqiqat (takror kadrda ham o'sha son).
      setNotifications(n);
    } else if (!fresh) {
      return;
    } else if (event == 'notification.created') {
      setNotifications(state.notifications + 1);
    } else if (event == 'notification.read') {
      setNotifications(state.notifications - 1);
    } else if (event == 'notifications.read_all' || event == 'notification.read_all') {
      setNotifications(0);
    }
  }

  /// [id] birinchi marta ko'rildimi (bo'sh id — har doim "yangi", tashlanmaydi).
  /// To'plam [dedupWindow] dan oshsa, eng eskisi unutiladi.
  static bool _remember(Set<String> seen, String id) {
    if (id.isEmpty) return true;
    if (!seen.add(id)) return false;
    if (seen.length > dedupWindow) seen.remove(seen.first);
    return true;
  }

  /// `notification.created` dagi bildirishnoma id'si: `notification.id`
  /// (kadrda yoki `data` ichida), qator kadrning o'zida bo'lsa — `id`.
  static String createdIdOf(Map<String, dynamic> m) {
    final data = dict(m['data']);
    for (final row in [m['notification'], data['notification']]) {
      if (row is Map) {
        final id = str(dict(row)['id']).trim();
        if (id.isNotEmpty) return id;
      }
    }
    return str(pick(m, const ['notification_id', 'id']) ?? pick(data, const ['notification_id', 'id'])).trim();
  }

  /// `notification.read` dagi id: `notification_id` (kadrda yoki `data` ichida).
  static String readIdOf(Map<String, dynamic> m) =>
      str(pick(m, const ['notification_id']) ?? pick(dict(m['data']), const ['notification_id'])).trim();
}
