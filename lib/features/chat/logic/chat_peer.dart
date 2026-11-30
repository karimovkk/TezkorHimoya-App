import 'dart:math';

import '../data/models/secure_participant.dart';
import '../data/models/secure_room.dart';

/// Xonaning narigi tomoni. Oddiy xona — ikki kishi; Tezkor advokat paneli
/// (mijoz, navbatchi advokat va bir nechta advokat) — guruh, nomi
/// ishtirokchilar ismlaridan yasaladi. Web: `peerOf` (messenger/format.ts).
class ChatPeer {
  const ChatPeer({
    required this.name,
    required this.role,
    required this.group,
    required this.count,
    required this.others,
  });

  /// '' — nomi noma'lum (chaqiruvchi o'z zaxira nomini qo'yadi).
  final String name;

  /// Guruh bo'lmasa — narigi odamning backend roli.
  final String role;
  final bool group;
  final int count;
  final List<SecureParticipant> others;

  factory ChatPeer.of(SecureRoom? room, String me) {
    final all = room?.participants ?? const <SecureParticipant>[];
    final others = all.where((p) => p.userId != me).toList();
    final count = max(room?.participantCount ?? 0, all.length);
    final group = others.length > 1 || count > 2;
    final names = others.map((p) => p.name.trim()).where((n) => n.isNotEmpty).toList();
    var name = '';
    if (!group) {
      name = names.isEmpty ? '' : names.first;
    } else if (names.isNotEmpty) {
      name = names.length > 2 ? '${names.take(2).join(', ')} +${names.length - 2}' : names.join(', ');
    }
    final last = room?.lastMessage;
    if (name.isEmpty && last != null && !last.isMine && last.senderId != me) name = last.senderName;
    return ChatPeer(
      name: name,
      role: group || others.isEmpty ? '' : others.first.role,
      group: group,
      count: count,
      others: others,
    );
  }
}

/// Xonada qo'ng'iroq boshlanganda kimga jiringlaydi (`participant_user_ids`):
/// mendan boshqa ishtirokchilar, ular bo'lmasa (ba'zi muhitlarda
/// `participants` kelmaydi) xona qatoridagi mijoz va advokat — bir martadan.
List<String> chatCallees(SecureRoom? room, String me) {
  if (room == null) return const [];
  final ids = <String>[];
  void add(String? raw) {
    final id = (raw ?? '').trim();
    if (id.isNotEmpty && id != me && !ids.contains(id)) ids.add(id);
  }

  for (final p in room.participants) {
    add(p.userId);
  }
  add(room.clientUserId);
  add(room.sellerUserId);
  return ids;
}

/// Buyurtma xonasining mijozi (advokat undan hujjat so'raydi): buyurtma
/// bo'lmasa, mijoz noma'lum yoki mijoz — men bo'lsam null. Id — xona
/// qatoridagi `client_user_id`, bo'lmasa `client` rolidagi ishtirokchi;
/// ismi — ishtirokchilardan ('' — noma'lum, oyna "Mijoz" deydi).
({String id, String name})? chatOrderClient(SecureRoom? room, String me) {
  if (room == null || (room.orderId ?? '').trim().isEmpty) return null;
  var id = (room.clientUserId ?? '').trim();
  if (id.isEmpty) {
    for (final p in room.participants) {
      if (p.role.trim().toLowerCase() == 'client' && p.userId.isNotEmpty) {
        id = p.userId;
        break;
      }
    }
  }
  if (id.isEmpty || id == me) return null;
  var name = '';
  for (final p in room.participants) {
    if (p.userId == id) {
      name = p.name.trim();
      break;
    }
  }
  return (id: id, name: name);
}
