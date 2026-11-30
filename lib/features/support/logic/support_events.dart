import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `/ws/users/me` kadri yordam hodisasimi: murojaat id si, aks holda null.
///
/// Hodisa `support.*` (`support.ticket_message`, `support.ticket_closed`,
/// `support.ticket_reopened`, ...) to'g'ridan-to'g'ri yoki
/// `notification.created` ichida (`notification.data.event`) keladi. Id
/// `ticket_id`, `ticket.id` yoki `message.ticket_id` da (web `supportEventOf`).
/// Id siz hodisa e'tiborsiz qoldiriladi.
String? supportEventTicketId(Map<String, dynamic> e) {
  var name = str(e['event']);
  var src = e;
  if (name == 'notification.created') {
    // Qator `notification` ichida yoki kadrning o'zida.
    final n = e['notification'] is Map ? dict(e['notification']) : e;
    final nd = dict(pickDefined(n, const ['data', 'meta']));
    name = str(pickDefined(nd, const ['event']) ?? n['kind']);
    src = nd;
  }
  if (!name.startsWith('support.')) return null;
  final ticket = dict(src['ticket']);
  final message = dict(src['message']);
  final id = [
    str(src['ticket_id']),
    str(pickDefined(ticket, const ['id', 'ticket_id'])),
    str(message['ticket_id']),
    str(dict(message['payload'])['ticket_id']),
  ].firstWhere((s) => s.isNotEmpty, orElse: () => '');
  return id.isEmpty ? null : id;
}
