import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Murojaat ichidagi operator qo'ng'irog'i (web `SupportChat` `ring`):
/// `support.call_created` hodisasidan — qo'ng'iroq va secure-chat xonasi,
/// turi (audio/video) va holati.
class SupportCallRing {
  const SupportCallRing({
    required this.ticketId,
    required this.callId,
    required this.roomId,
    this.callType = 'audio',
    this.title = '',
    this.status = '',
  });

  final String ticketId;
  final String callId;
  final String roomId;

  /// `audio` | `video`.
  final String callType;
  final String title;
  final String status;

  bool get isVideo => callType == 'video';

  /// Tugagan qo'ng'iroq holatlari (web `CALL_OVER`).
  static const over = {'ended', 'cancelled', 'expired', 'missed', 'rejected', 'failed'};

  bool get isOver => over.contains(status.toLowerCase());

  /// `/ws/users/me` kadri `support.call_created` bo'lsa — qo'ng'iroq (to'g'ridan-
  /// to'g'ri yoki `notification.created` ichida, web `supportEventOf`/`callOf`).
  /// Qo'ng'iroq yoki xona id si yo'q bo'lsa — null.
  static SupportCallRing? fromEvent(Map<String, dynamic> e) {
    var name = str(e['event']);
    var src = e;
    if (name == 'notification.created') {
      final n = e['notification'] is Map ? dict(e['notification']) : e;
      final nd = dict(pickDefined(n, const ['data', 'meta']));
      name = str(pickDefined(nd, const ['event']) ?? n['kind']);
      src = nd;
    }
    if (name != 'support.call_created') return null;
    final m = dict(src['message']);
    final c = dict(m['call'] ?? src['call']);
    final ticket = dict(src['ticket']);
    final ticketId = [
      str(src['ticket_id']),
      str(pickDefined(ticket, const ['id', 'ticket_id'])),
      str(m['ticket_id']),
      str(dict(m['payload'])['ticket_id']),
    ].firstWhere((s) => s.isNotEmpty, orElse: () => '');
    final callId = str(m['call_id'] ?? src['call_id'] ?? c['id']);
    final roomId = str(m['room_id'] ?? src['room_id'] ?? c['room_id']);
    if (callId.isEmpty || roomId.isEmpty) return null;
    return SupportCallRing(
      ticketId: ticketId,
      callId: callId,
      roomId: roomId,
      callType: str(c['call_type'] ?? src['call_type']).toLowerCase() == 'video' ? 'video' : 'audio',
      title: str(c['title']),
      status: str(c['status']),
    );
  }

  /// `call.*` hodisasi shu qo'ng'iroqni yopadimi: `call.ended`,
  /// `call.participant_joined` yoki tugagan holat (web `subscribeUserEvents`).
  bool closedBy(Map<String, dynamic> e) {
    final name = str(e['event']);
    if (!name.startsWith('call.')) return false;
    final c = dict(e['call']);
    if (str(e['call_id'] ?? c['id']) != callId) return false;
    final status = str(c['status'] ?? e['status']).toLowerCase();
    return name == 'call.ended' || name == 'call.participant_joined' || over.contains(status);
  }
}

/// `GET /secure-chats/{room}/calls/{call}` qisqa javobi: qo'ng'iroq holati
/// va mening qatnashchi holatim (`invited`, `joined`, `declined`, ...).
class SupportCallCheck {
  const SupportCallCheck({required this.status, required this.myStatus});

  final String status;

  /// '' — men qatnashchilar ro'yxatida yo'qman (yoki holat aytilmagan).
  final String myStatus;

  /// Karta yopiladimi: qo'ng'iroq tugagan yoki men endi "taklif qilingan" emasman.
  bool get closesRing =>
      SupportCallRing.over.contains(status.toLowerCase()) || (myStatus.isNotEmpty && myStatus != 'invited');

  factory SupportCallCheck.fromJson(Object? raw, String meId) {
    final d = dict(raw);
    final call = d['call'] is Map ? dict(d['call']) : d;
    var mine = '';
    for (final p in mapList(call['participants'], (j) => j)) {
      final id = str(p['user_id'] ?? dict(p['user'])['id'] ?? p['id']);
      if (id.isNotEmpty && id == meId) {
        mine = str(p['status']).toLowerCase();
        break;
      }
    }
    return SupportCallCheck(status: str(call['status']), myStatus: mine);
  }
}
