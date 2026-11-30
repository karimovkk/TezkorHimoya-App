import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `GET /lawyers/{sellerUserId}/private-chat` javobidagi mavjud xona.
///
/// Web: `backend.ts` → `getLawyerPrivateChat` (`normSecureRoom(...).id`).
class PrivateChatRoom {
  const PrivateChatRoom({required this.id, required this.status});

  final String id;
  final String status;

  /// `id` bo'lmasa null (xona yo'q).
  static PrivateChatRoom? fromJsonOrNull(Object? body) {
    final j = dict(body);
    final id = str(j['id']);
    if (id.isEmpty) return null;
    return PrivateChatRoom(id: id, status: str(j['status']));
  }
}
