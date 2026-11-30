import 'dart:convert';

import '../data/models/notification_category.dart';
import '../data/models/notification_delivery.dart';
import '../data/models/notification_item.dart';

/// Bir hodisaning kanal nusxalarini bitta elementga yig'ish oynasi.
const notificationFoldWindow = Duration(minutes: 1);

/// Backend bitta hodisa uchun har kanalga alohida qator yozadi (bir xil
/// sarlavha/matn/payload, deyarli bir xil vaqt). Ular bitta elementga
/// yig'iladi (report chat_notif-6, web `foldNotifications`):
///
/// - kalit: hodisa + payload (`event` siz), hodisa bo'lmasa sarlavha + matn;
/// - yig'ma birinchi qatoridan 60 soniya ichida;
/// - bir yig'mada bitta kanal bir marta (ikkinchisi — hodisaning yana bir marta sodir bo'lishi);
/// - vakil — `in_app` qatori (id, sarlavha, matn); `ids` — hamma qatorlar;
///   `read` — hammasi o'qilgan bo'lsa; `createdAt` — eng ertasi.
///
/// Tartib saqlanadi (backend yangisini birinchi beradi).
List<NotificationItem> foldNotifications(List<NotificationItem> rows) {
  final folds = <_Fold>[];
  final byKey = <String, List<_Fold>>{};
  for (final n in rows) {
    final key = n.event.isNotEmpty ? 'e:${n.event}|${_dataKey(n.data)}' : 't:${n.title}|${n.body}';
    final t = n.createdAt?.millisecondsSinceEpoch;
    _Fold? target;
    if (t != null) {
      int? best;
      for (final f in byKey[key] ?? const <_Fold>[]) {
        if (n.channel.isNotEmpty && f.seen.contains(n.channel)) continue;
        final gap = (t - f.anchor).abs();
        if (gap <= notificationFoldWindow.inMilliseconds && (best == null || gap < best)) {
          best = gap;
          target = f;
        }
      }
    }
    if (target != null) {
      target.members.add(n);
      if (n.channel.isNotEmpty) target.seen.add(n.channel);
      continue;
    }
    final f = _Fold(n, t ?? 0);
    folds.add(f);
    (byKey[key] ??= []).add(f);
  }
  return [for (final f in folds) f.toItem()];
}

/// Hodisa nimaga tegishli ekanining barqaror kaliti: payload (`event` siz).
String _dataKey(Map<String, dynamic> data) {
  final keys = data.keys.where((k) => k != 'event').toList()..sort();
  try {
    return jsonEncode([
      for (final k in keys) [k, data[k]],
    ]);
  } catch (_) {
    return keys.map((k) => '$k=${data[k]}').join('&');
  }
}

class _Fold {
  _Fold(NotificationItem first, this.anchor)
      : members = [first],
        seen = {if (first.channel.isNotEmpty) first.channel};

  final List<NotificationItem> members;
  final int anchor;
  final Set<String> seen;

  NotificationItem toItem() {
    final rep = members.firstWhere((m) => m.channel == 'in_app', orElse: () => members.first);
    final channels = <String>[];
    for (final m in members) {
      for (final c in m.channels) {
        if (c.isNotEmpty && !channels.contains(c)) channels.add(c);
      }
    }
    final byChannel = <String, NotificationDelivery>{};
    for (final m in members) {
      for (final x in m.deliveries) {
        byChannel[x.channel] = x;
      }
    }
    var createdAt = rep.createdAt;
    for (final m in members) {
      final at = m.createdAt;
      if (at != null && (createdAt == null || at.isBefore(createdAt))) createdAt = at;
    }
    final data = <String, dynamic>{};
    for (final m in members) {
      data.addAll(m.data);
    }
    return rep.copyWith(
      ids: [for (final m in members) ...m.ids],
      channels: channels,
      data: data,
      category: categoryOf(rep.event, channels, rep.title, data),
      read: members.every((m) => m.read),
      createdAt: createdAt,
      deliveries: byChannel.values.toList(),
    );
  }
}
