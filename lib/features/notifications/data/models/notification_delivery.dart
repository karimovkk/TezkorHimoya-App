import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'json_helpers.dart';

enum DeliveryTone { delivered, pending, failed, unknown }

/// Bitta kanal bo'yicha yetkazish holati ("Telegram · Yetkazildi").
/// Web: `normDeliveries`, `normChannel`, `deliveryTone` (backend.ts).
class NotificationDelivery {
  const NotificationDelivery({required this.channel, required this.status, required this.tone});

  final String channel;
  final String status;
  final DeliveryTone tone;

  /// Kanal nomini bitta ko'rinishga keltiradi (`fcm` → `push`, `tg` → `telegram`).
  static String normChannel(Object? v) {
    final c = str(v).trim().toLowerCase();
    if (RegExp(r'^(in_app|inapp|in-app|app|web|site)$').hasMatch(c)) return 'in_app';
    if (RegExp(r'^(push|fcm|apns|firebase)$').hasMatch(c)) return 'push';
    if (RegExp(r'^(telegram|tg|telegram_bot)$').hasMatch(c)) return 'telegram';
    if (RegExp(r'^(email|mail|e-mail)$').hasMatch(c)) return 'email';
    return c;
  }

  /// Sozlanmagan provayder "kutilmoqda" hisoblanadi, xato emas.
  static DeliveryTone toneOf(String status) {
    final s = status.trim().toLowerCase();
    if (RegExp(r'^(sent|delivered|success|succeeded|ok|done|completed|read|opened)$').hasMatch(s)) {
      return DeliveryTone.delivered;
    }
    if (RegExp(
      r'^(queued|pending|scheduled|processing|sending|retry|retrying|waiting|created|new|deferred|standby|not_configured|unconfigured|provider_not_configured)$',
    ).hasMatch(s)) {
      return DeliveryTone.pending;
    }
    if (RegExp(r'^(failed|error|bounced|rejected|undelivered|undeliverable|expired)$').hasMatch(s)) {
      return DeliveryTone.failed;
    }
    return DeliveryTone.unknown;
  }

  static const _recordKeys = ['channel', 'channel_type', 'status', 'state', 'delivery_status'];

  /// Har xil ko'rinishdagi yetkazish yozuvlari: kanal yozuvlari ro'yxati,
  /// `deliveries`/`channels`/`cascade` ro'yxati yoki kanal → holat xaritasi
  /// (`meta`/`payload` ichida ham, JSON matn bo'lsa ham), bo'lmasa qatorning
  /// o'z kanali va holati. Faqat holati borlar qaytadi; bir kanal uchun
  /// oxirgi yozuv yutadi.
  static List<NotificationDelivery> listFrom(Object? v, {String fallbackChannel = ''}) {
    final found = <(String, String)>[];
    if (v is List) {
      for (final x in v) {
        for (final y in listFrom(x, fallbackChannel: fallbackChannel)) {
          found.add((y.channel, y.status));
        }
      }
    } else {
      final d = dict(v);
      final meta = parseJsonDict(pickDefined(d, const ['metadata', 'meta']));
      final payload = parseJsonDict(d['payload']);

      List<(String, String)> fromSource(Object? src) {
        final out = <(String, String)>[];
        void add(Object? channel, Object? status) {
          final c = normChannel(firstText([channel]));
          final s = firstText([status]).toLowerCase();
          if (c.isNotEmpty && s.isNotEmpty) out.add((c, s));
        }

        void fromRecord(Object? x) {
          final r = dict(x);
          add(
            firstText([r['channel'], r['channel_type'], r['name'], r['type'], r['provider']]),
            firstText([r['status'], r['state'], r['delivery_status']]),
          );
        }

        if (src is List) {
          src.forEach(fromRecord);
        } else if (src is Map) {
          final r = dict(src);
          if (_recordKeys.any(r.containsKey)) {
            fromRecord(r);
          } else {
            r.forEach((channel, st) {
              // Bayroq va sonlar — yoqilgan kanallar, holat emas: add() ularni tashlaydi.
              add(channel, st is Map ? firstText([dict(st)['status'], dict(st)['state']]) : st);
            });
          }
        }
        return out;
      }

      final sources = [
        d['deliveries'],
        d['delivery'],
        d['channels'],
        d['cascade'],
        meta['deliveries'],
        meta['channels'],
        meta['cascade'],
        payload['deliveries'],
        payload['channels'],
      ];
      for (final src in sources) {
        final got = fromSource(src);
        if (got.isNotEmpty) {
          found.addAll(got);
          break;
        }
      }
      if (found.isEmpty) {
        final own = normChannel(firstText([d['channel'], d['channel_type'], meta['channel'], fallbackChannel]));
        final ownStatus = firstText([d['status'], d['delivery_status'], meta['status']]).toLowerCase();
        if (own.isNotEmpty && ownStatus.isNotEmpty) found.add((own, ownStatus));
      }
    }
    final byChannel = <String, NotificationDelivery>{};
    for (final (channel, status) in found) {
      byChannel.remove(channel);
      byChannel[channel] = NotificationDelivery(channel: channel, status: status, tone: toneOf(status));
    }
    return byChannel.values.toList();
  }
}
