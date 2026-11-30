import 'dart:convert';

import 'json_read.dart';

/// Rolga yopilgan sahifaning API'si chaqirilganda (403 `role_page_access_denied`).
class RoleDenied {
  const RoleDenied({
    required this.pageId,
    required this.roleProfile,
    required this.defaultRoute,
    required this.message,
  });

  final String pageId;
  final String roleProfile;

  /// Web yo'li (masalan `/portal/lawyer`) — ilovada to'g'ridan-to'g'ri ishlatilmaydi.
  final String defaultRoute;
  final String message;
}

/// Chat va boshqa matnlarda kontakt ma'lumoti bloklandi (`platform_contact_blocked`).
class ContactBlocked {
  const ContactBlocked({required this.message, required this.filteredPreview});
  final String message;
  final String filteredPreview;
}

/// Mehmon AI limiti tugadi (429 `guest_daily_limit_exceeded` / `guest_total_limit_exceeded`).
class GuestLimit {
  const GuestLimit({
    required this.code,
    required this.message,
    required this.registerOffer,
    required this.remainingToday,
    required this.remainingTotal,
  });

  final String code;
  final String message;
  final bool registerOffer;
  final int remainingToday;
  final int remainingTotal;
}

/// Backend xatosi. Hamma API chaqiruvlari xato bo'lsa shuni tashlaydi.
///
/// Web manbasi: `law/lib/http.ts` (`toApiError`, `errorCode`, `retryHint`).
class ApiError implements Exception {
  ApiError(this.status, {this.message, this.code, this.fieldErrors = const {}, this.retryAfter, this.data = const {}});

  /// Internet yo'q yoki server javob bermadi.
  factory ApiError.network() => ApiError(0, message: networkError);

  /// So'rov foydalanuvchi tomonidan bekor qilindi (hech narsa ko'rsatilmaydi).
  factory ApiError.aborted() => ApiError(0, message: abortedMessage);

  static const networkError = 'network_error';
  static const abortedMessage = 'aborted';

  /// HTTP status. 0 = internet yo'q yoki bekor qilingan.
  final int status;

  /// Server matni: `detail` (matn), `detail.message`, `message` yoki `error`.
  /// Faqat o'zbekcha keladi. Ko'rsatish uchun `errorText()` ishlating.
  final String? message;

  /// Mashina kodi: `detail.code`, kod ko'rinishidagi `detail` matni yoki
  /// javob tepasidagi `code` (2026-11-21 hujjatlaridagi `{"code": …}` shakli).
  final String? code;

  /// 422: maydon → xato matni.
  final Map<String, String> fieldErrors;

  /// Qancha soniyadan keyin qayta urinish mumkin (429, OTP bloki).
  final int? retryAfter;

  /// To'liq javob tanasi.
  final Map<String, dynamic> data;

  bool get isAborted => status == 0 && message == abortedMessage;
  bool get isNetwork => status == 0 && !isAborted;
  bool get isUnauthorized => status == 401;
  bool get isFeatureLocked => status == 402;
  bool get isForbidden => status == 403;
  bool get isNotFound => status == 404;
  bool get isConflict => status == 409;
  bool get isGone => status == 410;
  bool get isValidation => status == 422;
  bool get isTwoFactorRequired => status == 428;
  bool get isRateLimited => status == 429;
  bool get isProviderUnavailable => status == 503;
  bool get isServerError => status >= 500;
  bool get isRoleDenied => status == 403 && code == 'role_page_access_denied';

  /// Yo'l backendda yo'q (eski backend yoki o'chirilgan imkoniyat).
  bool get isRouteMissing =>
      status == 405 || status == 501 || (status == 404 && (message == null || message == 'Not Found'));

  /// OTP muddati o'tgan yoki yangisi bilan almashtirilgan (noto'g'ri emas).
  bool get isOtpExpired {
    if (status == 410) return true;
    final d = message ?? '';
    if (RegExp(r"noto.?g.?ri|xato(?!lik)|wrong|invalid|incorrect|неверн|неправил", caseSensitive: false).hasMatch(d)) {
      return false;
    }
    return RegExp(r'expir|supersed|muddat|eskir|истек|истёк|устарел', caseSensitive: false).hasMatch(d);
  }

  /// 5xx javobidagi so'rov ID (qo'llab-quvvatlash uchun).
  String? get requestId => strOrNull(data['request_id'] ?? data['requestId']);

  Map<String, dynamic> get _detailMap => dict(data['detail']);

  /// Xato kodi ('' — yo'q): `detail.code`, kod ko'rinishidagi `detail` matni,
  /// 422 `detail[]` elementidagi kod yoki javob tepasidagi `code`.
  ///
  /// Tepadagi `code`: 2026-11-21 backend hujjatlarida ba'zi xatolar shunday
  /// (`region_invalid`, `not_participant`,
  /// `feature_limit_exhausted`). Web (`law/lib/http.ts`) faqat `detail.code` ni
  /// o'qiydi — bu faqat kengaytma: `detail` dagi kod doim ustun.
  String get errorCode {
    if (code != null && code!.isNotEmpty) return code!;
    final detail = data['detail'];
    if (detail is String) {
      final c = _codeOfText(detail);
      if (c.isNotEmpty) return c;
    }
    if (detail is List) {
      for (final item in detail) {
        final it = dict(item);
        final c = _codeOfText(dict(it['ctx'])['code']).isNotEmpty
            ? _codeOfText(dict(it['ctx'])['code'])
            : _codeOfText(it['code']).isNotEmpty
            ? _codeOfText(it['code'])
            : _codeOfText(it['msg']);
        if (c.isNotEmpty) return c;
      }
    }
    return _codeOfText(data['code']);
  }

  /// Foydalanuvchiga ko'rsatsa bo'ladigan server matni ('' — yo'q, faqat kod
  /// yoki tarmoq xatosi).
  String get serverText {
    final m = message;
    if (m == null || m.isEmpty || m == networkError || m == abortedMessage) return '';
    if (isCodeLike(m)) return '';
    return m;
  }

  RoleDenied? get roleDenied {
    if (status != 403) return null;
    final d = _detailMap;
    if (d['code'] != 'role_page_access_denied') return null;
    return RoleDenied(
      pageId: str(d['page_id']).trim(),
      roleProfile: str(d['role_profile']).trim(),
      defaultRoute: str(d['default_route']).trim(),
      message: str(d['message']).trim(),
    );
  }

  ContactBlocked? get contactBlocked {
    if (code != 'platform_contact_blocked') return null;
    final d = _detailMap;
    return ContactBlocked(message: str(d['message']), filteredPreview: str(d['filtered_preview']));
  }

  GuestLimit? get guestLimit {
    if (status != 429) return null;
    final d = _detailMap;
    final c = str(d['code']);
    if (c != 'guest_daily_limit_exceeded' && c != 'guest_total_limit_exceeded') return null;
    return GuestLimit(
      code: c,
      message: str(d['message']),
      registerOffer: d['register_offer'] == true,
      remainingToday: intOf(d['remaining_today']),
      remainingTotal: intOf(d['remaining_total']),
    );
  }

  /// Kutish soniyalari: server `Retry-After`/body maydoni, bo'lmasa xabardagi
  /// "N daqiqa"/"N soniya", bo'lmasa [fallback]. 24 soatdan oshmaydi.
  int retryAfterSec(int fallback) {
    var sec = fallback;
    final d = message ?? '';
    final min = RegExp(r'(\d+)\s*(daqiqa|minut|мин|min)', caseSensitive: false).firstMatch(d);
    final s = RegExp(r'(\d+)\s*(soniya|sekund|сек|sec)', caseSensitive: false).firstMatch(d);
    if (retryAfter != null && retryAfter! > 0) {
      sec = retryAfter!;
    } else if (min != null && int.parse(min.group(1)!) > 0) {
      sec = int.parse(min.group(1)!) * 60;
    } else if (s != null && int.parse(s.group(1)!) > 0) {
      sec = int.parse(s.group(1)!);
    }
    return sec.clamp(0, 86400);
  }

  /// Mashina tokeni (`rule_title_exists`, `seller.not_found`, `forbidden`).
  /// Bunday matn foydalanuvchiga hech qachon ko'rsatilmaydi.
  static bool isCodeLike(String s) {
    final t = s.trim();
    if (t.isEmpty || RegExp(r'\s').hasMatch(t)) return false;
    return RegExp(r'^[A-Za-z][A-Za-z0-9]*([_.:-][A-Za-z0-9]+)+$').hasMatch(t) || RegExp(r'^[a-z0-9]+$').hasMatch(t);
  }

  static final _valueErrorPrefix = RegExp(r'^value error,\s*', caseSensitive: false);

  static String _codeOfText(Object? v) {
    if (v is! String) return '';
    final t = v.replaceFirst(_valueErrorPrefix, '').trim();
    return isCodeLike(t) ? t : '';
  }

  /// Javobdan xato yasaydi. [body] — JSON (Map), matn yoki baytlar bo'lishi mumkin.
  factory ApiError.fromResponse(int status, Object? body, {String? retryAfterHeader}) {
    final j = _bodyMap(body);
    final dd = dict(j['detail']);
    String? text(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
    final err = text(j['error']);
    final detail =
        text(j['detail']) ??
        text(dd['message']) ??
        text(j['message']) ??
        (err != null && err != 'backend_unreachable' ? err : null);
    final top = _codeOfText(j['code']);
    final code =
        text(dd['code']) ??
        (j['detail'] is String ? (_codeOfText(j['detail']).isEmpty ? null : _codeOfText(j['detail'])) : null) ??
        (top.isEmpty ? null : top);
    return ApiError(
      status,
      message: detail,
      code: code,
      fieldErrors: _fieldErrors(j),
      retryAfter: _retryHint(retryAfterHeader, [dd, j]),
      data: j,
    );
  }

  static Map<String, dynamic> _bodyMap(Object? body) {
    Object? b = body;
    if (b is List<int>) {
      try {
        b = utf8.decode(b, allowMalformed: true);
      } catch (_) {
        return {};
      }
    }
    if (b is String) {
      if (b.trim().isEmpty) return {};
      try {
        b = jsonDecode(b);
      } catch (_) {
        return {};
      }
    }
    return b is Map ? dict(b) : {};
  }

  static Map<String, String> _fieldErrors(Map<String, dynamic> j) {
    final out = <String, String>{};
    final detail = j['detail'];
    if (detail is List) {
      for (final item in detail) {
        if (item is! Map) continue;
        final it = dict(item);
        final loc = listOf(it['loc']);
        final key = loc.isEmpty ? '' : '${loc.last}';
        final msg = it['msg'] is String ? it['msg'] as String : '';
        if (key.isNotEmpty && msg.isNotEmpty && !out.containsKey(key)) out[key] = msg;
      }
    } else if (detail is Map) {
      final dd = dict(detail);
      if (dd['message'] is! String) {
        for (final e in dd.entries) {
          final v = e.value;
          if (v is String || v is num || v is bool) out[e.key] = '$v';
        }
      }
    }
    return out;
  }

  static const _retrySecKeys = [
    'retry_after',
    'retry_after_seconds',
    'cooldown_seconds',
    'wait_seconds',
    'seconds_left',
    'lock_seconds',
  ];
  static const _retryAtKeys = ['retry_at', 'blocked_until', 'locked_until', 'available_at'];

  static int? _retryHint(String? header, List<Map<String, dynamic>> sources) {
    final now = DateTime.now().toUtc();
    final h = (header ?? '').trim();
    if (RegExp(r'^\d+$').hasMatch(h)) {
      final n = int.parse(h);
      if (n > 0) return n;
    } else if (h.isNotEmpty) {
      final at = _parseHttpDate(h);
      if (at != null && at.isAfter(now)) return _ceilSec(at.difference(now));
    }
    for (final k in _retrySecKeys) {
      for (final src in sources) {
        final n = numOrNull(src[k]);
        if (n != null && n > 0) return n.ceil();
      }
    }
    for (final k in _retryAtKeys) {
      for (final src in sources) {
        final at = dateOf(src[k]);
        if (at != null && at.isAfter(now)) return _ceilSec(at.difference(now));
      }
    }
    return null;
  }

  static int _ceilSec(Duration d) => (d.inMilliseconds / 1000).ceil();

  static DateTime? _parseHttpDate(String s) {
    // "Wed, 21 Oct 2015 07:28:00 GMT"
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final m = RegExp(r'(\d{1,2}) (\w{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2})').firstMatch(s);
    if (m == null) return DateTime.tryParse(s)?.toUtc();
    final mon = months[m.group(2)!.toLowerCase()];
    if (mon == null) return null;
    return DateTime.utc(
      int.parse(m.group(3)!),
      mon,
      int.parse(m.group(1)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
      int.parse(m.group(6)!),
    );
  }

  @override
  String toString() => 'ApiError($status, ${errorCode.isEmpty ? '-' : errorCode})';
}
