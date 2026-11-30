import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `POST /telegram/link/start` javobi: bir martalik Telegram havolasi (10
/// daqiqa amal qiladi). Botda «Start» bosilganda backend `telegram_chat_id` ni
/// yozadi — hisob ulanadi; holat keyin `/auth/me` dan o'qiladi (alohida holat
/// yoki uzish endpointi yo'q).
///
/// Javob shakli e'lon qilinmagan — web (`startTelegramLink`, `backend.ts`)
/// kabi ehtimoliy kalitlar o'qiladi, kerak bo'lsa havola bot nomi va
/// tokendan yasaladi. Faqat `https://` yoki `tg://` havola qabul qilinadi
/// (`javascript:` va boshqalar hech qachon ochilmaydi).
class TelegramLinkStart {
  const TelegramLinkStart({required this.url, required this.expiresAt, required this.linked});

  /// Havola muddati (web `TELEGRAM_LINK_TTL_MS`).
  static const ttl = Duration(minutes: 10);

  /// Bir martalik havola; '' — javobda ishlatsa bo'ladigan havola yo'q.
  final String url;

  /// Qurilma soati bo'yicha tugash vaqti — hech qachon [ttl] dan uzoq emas.
  final DateTime expiresAt;

  /// Backend hisob allaqachon ulanganini aytdi (`linked` / `already_linked`).
  final bool linked;

  /// Faqat Telegram ocha oladigan sxema.
  static bool isTelegramUrl(String s) => RegExp(r'^(https:|tg:)//', caseSensitive: false).hasMatch(s.trim());

  /// [now] — qurilma soati (testlarda soxta).
  factory TelegramLinkStart.fromResponse(Object? raw, DateTime now) {
    final top = dict(raw);
    final d = top['data'] is Map ? dict(top['data']) : top;
    List<String> strs(List<Object?> v) => [
      for (final x in v)
        if (x is String || x is num) x.toString().trim(),
    ].where((s) => s.isNotEmpty).toList();
    final tokens = strs([d['token'], d['link_token'], d['start_token'], d['start_param'], d['code']]);
    final token = tokens.isEmpty ? '' : tokens.first;
    final bots = strs([d['bot_username'], d['bot'], d['username']]);
    final bot = (bots.isEmpty ? '' : bots.first).replaceFirst(RegExp(r'^(@|https://t\.me/)', caseSensitive: false), '');
    final candidates = strs([
      raw is String ? raw : null,
      top['data'] is String ? top['data'] : null,
      d['share_url'],
      d['deep_link'],
      d['deeplink'],
      d['url'],
      d['link'],
      d['link_url'],
      d['telegram_url'],
      d['telegram_link'],
      d['telegram_bot_link'],
      d['bot_link'],
    ]);
    var url = candidates.firstWhere(isTelegramUrl, orElse: () => '');
    if (url.isEmpty && RegExp(r'^\w+$').hasMatch(bot) && token.isNotEmpty) {
      url = 'https://t.me/$bot?start=${Uri.encodeQueryComponent(token)}';
    }
    return TelegramLinkStart(
      url: url,
      expiresAt: expiresAtOf({...top, ...d}, now),
      linked: d['linked'] == true || d['already_linked'] == true,
    );
  }

  /// Server muddati → qurilma vaqti. Faqat aqlga sig'adigan qolgan vaqt
  /// (0–60 daqiqa) ishoniladi va [ttl] bilan cheklanadi (soat farqi yoki
  /// zonasiz vaqt uzun taymer ko'rsatmasin); aks holda — [ttl] (web `otpExpiresAt`).
  static DateTime expiresAtOf(Map<String, dynamic> d, DateTime now) {
    var at = dateOf(pickDefined(d, const ['expires_at', 'expiresAt']));
    if (at == null) {
      final s = numOf(pickDefined(d, const ['expires_in', 'expires_in_seconds', 'ttl_seconds']));
      if (s > 0) at = now.add(Duration(milliseconds: (s * 1000).round()));
    }
    final left = at?.difference(now);
    if (left != null && left > Duration.zero && left <= const Duration(hours: 1)) {
      return now.add(left < ttl ? left : ttl);
    }
    return now.add(ttl);
  }
}
