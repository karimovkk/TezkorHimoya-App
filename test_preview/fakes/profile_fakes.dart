// Profil va sozlamalar bo'limi uchun soxta ma'lumot (ko'rinish va simulyator
// sayohati). Tarmoqqa hech narsa ketmaydi: `ApiClient.send` o'rniga xotiradagi
// holat — sessiyani yopish va baholash ham ishlaydi.
//
// Faqat profil repozitoriysi almashtiriladi. Sessiya (kirgan mijoz), Prefs
// (til/tema) va hisoblagichlar (qo'ng'iroqcha) — umumiy holatdan
// (`base_fakes.dart`). Mijoz ismi va telefoni o'sha sessiya bilan bir xil.
import 'dart:convert';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

/// Profil endpointlarining xotiradagi javoblari.
class PreviewProfileApi extends ApiClient {
  PreviewProfileApi() : super(tokens: SecureStore());

  static final _qr = previewQrDataUrl();

  Map<String, dynamic> _account = {
    'name': 'Aziz Karimov',
    'phone': '+998901234567',
    'email': 'aziz.karimov@mail.uz',
    'avatar_url': '',
  };

  final _sessions = <Map<String, dynamic>>[
    {
      'id': 's1',
      'device_label': 'iPhone 15 · Tezkor Himoya',
      'ip': '213.230.64.10',
      'last_used_at': DateTime.now().toUtc().toIso8601String(),
      'current': true,
    },
    {
      'id': 's2',
      'device_label': 'Chrome · macOS',
      'ip': '84.54.70.12',
      'last_used_at': DateTime.now().subtract(const Duration(days: 1, hours: 3)).toUtc().toIso8601String(),
      'current': false,
    },
    {
      'id': 's3',
      'device_label': 'Samsung Galaxy A54 · Android',
      'ip': '95.214.10.7',
      'last_used_at': DateTime.now().subtract(const Duration(days: 6)).toUtc().toIso8601String(),
      'current': false,
    },
  ];

  final _pending = <Map<String, dynamic>>[
    {
      'case_id': 'c1',
      'lawyer_user_id': 'u-lawyer-1',
      'lawyer_name': 'Jasur Rahimov',
      'service': "Mehnat nizosi bo'yicha maslahat",
      'completed_at': DateTime.now().subtract(const Duration(days: 2)).toUtc().toIso8601String(),
    },
  ];

  final _mine = <Map<String, dynamic>>[
    {
      'id': 'r1',
      'lawyer_name': 'Malika Tursunova',
      'rating': 5,
      'comment': 'Juda tez va tushunarli javob berdi. Hujjatlarni ham tekshirib berdi. Rahmat!',
      'created_at': '2026-10-28T09:00:00Z',
    },
    {'id': 'r2', 'lawyer_name': 'Dilnoza Rahimova', 'rating': 4, 'comment': '', 'created_at': '2026-09-15T12:00:00Z'},
  ];

  var _selectedOtp = 'telegram_bot';
  var _pendingOtp = '';

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    final b = body is Map ? Map<String, dynamic>.from(body) : const <String, dynamic>{};
    final id = path.split('/').last;
    switch ((method, path)) {
      case ('GET', '/clients/me'):
        return _account;
      case ('PUT', '/clients/me'):
        _account = {..._account, ...b};
        return _account;
      case ('GET', '/reviews/pending'):
        return _pending;
      case ('GET', '/reviews/me'):
        return _mine;
      case ('POST', '/reviews'):
        final done = _pending.where((p) => p['case_id'] == b['case_id']).toList();
        _pending.removeWhere((p) => p['case_id'] == b['case_id']);
        for (final p in done) {
          _mine.insert(0, {
            'id': 'r${_mine.length + 1}',
            'lawyer_name': p['lawyer_name'],
            'rating': b['rating'],
            'comment': b['comment'] ?? '',
            'created_at': DateTime.now().toUtc().toIso8601String(),
          });
        }
        return const <String, dynamic>{};
      case ('GET', '/auth/otp-delivery'):
        return {
          'selected_method': _selectedOtp,
          'default_method': 'telegram_bot',
          'language': 'uz_latn',
          'phone': '+998901234567',
          'options': [
            {'method': 'telegram_bot', 'available': true},
            {'method': 'sms', 'available': true},
            {'method': 'telegram_gateway', 'available': true},
          ],
        };
      case ('POST', '/auth/otp-delivery/change/start'):
        _pendingOtp = '${b['method'] ?? ''}';
        return {
          'verification_id': 'v-preview',
          'phone': '+998901234567',
          'delivery_method': b['method'],
          'expires_in': 120,
          'resend_after': 45,
        };
      case ('POST', '/auth/otp-delivery/change/verify'):
        if (_pendingOtp.isNotEmpty) _selectedOtp = _pendingOtp;
        return const <String, dynamic>{};
      case ('POST', '/auth/2fa/start'):
        return {'verification_id': 'tfa-preview', 'expires_in': 120, 'resend_after': 45};
      case ('POST', '/auth/2fa/totp/setup'):
        return {
          'setup_id': 'ts-preview',
          'secret': 'JBSWY3DPEHPK3PXP',
          'otpauth_url': 'otpauth://totp/TezkorHimoya:aziz?secret=JBSWY3DPEHPK3PXP&issuer=TezkorHimoya',
          'qr_code': _qr,
        };
      case ('GET', '/auth/sessions'):
        return _sessions;
      case ('GET', '/auth/security-events'):
        return {'items': previewSecurityEvents()};
    }
    if (method == 'DELETE' && path.startsWith('/auth/sessions/')) {
      _sessions.removeWhere((s) => s['id'] == id);
      return const <String, dynamic>{};
    }
    // 2FA tasdiqlash/o'chirish va boshqa amallar — muvaffaqiyat.
    return const <String, dynamic>{};
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async =>
      throw ApiError(404, message: 'Not Found');
}

/// Profil repozitoriysini xotiradagi soxta API bilan almashtiradi.
List<Override> profilePreviewOverrides() => [
  profileRepositoryProvider.overrideWithValue(ProfileRepository(ProfileApi(PreviewProfileApi()))),
];

/// Ko'rinish uchun QR'ga o'xshash SVG (`data:image/svg+xml;base64,...`):
/// uch burchakda topish belgilari va qat'iy (doim bir xil) naqsh. Haqiqiy
/// havola kodlanmagan.
String previewQrDataUrl() {
  const n = 25;
  final cells = StringBuffer();
  bool finder(int x, int y) => (x < 8 && y < 8) || (x >= n - 8 && y < 8) || (x < 8 && y >= n - 8);
  var seed = 20261114;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      if (finder(x, y)) continue;
      if ((seed >> 16) & 1 == 1) cells.write('<rect x="$x" y="$y" width="1" height="1"/>');
    }
  }
  String eye(int x, int y) =>
      '<rect x="$x" y="$y" width="7" height="7"/><rect x="${x + 1}" y="${y + 1}" width="5" height="5" fill="#fff"/>'
      '<rect x="${x + 2}" y="${y + 2}" width="3" height="3"/>';
  final svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-2 -2 ${n + 4} ${n + 4}" shape-rendering="crispEdges">'
      '<rect x="-2" y="-2" width="${n + 4}" height="${n + 4}" fill="#fff"/>'
      '<g fill="#1C1C20">${eye(0, 0)}${eye(n - 7, 0)}${eye(0, n - 7)}$cells</g></svg>';
  return 'data:image/svg+xml;base64,${base64Encode(utf8.encode(svg))}';
}

/// Xavfsizlik hodisalari (ko'rinish uchun): yangi qurilma, noto'g'ri kod, 2FA.
List<Map<String, dynamic>> previewSecurityEvents() {
  final now = DateTime.now().toUtc();
  String at(Duration d) => now.subtract(d).toIso8601String();
  return [
    {
      'id': 'se1',
      'action': 'new_device_login',
      'detail': 'iPhone 15 · Tezkor Himoya iOS',
      'ip': '213.230.64.10',
      'created_at': at(const Duration(hours: 2)),
    },
    {'id': 'se2', 'action': 'otp_failed', 'ip': '213.230.64.10', 'created_at': at(const Duration(days: 1, hours: 4))},
    {'id': 'se3', 'action': 'two_factor_enabled', 'created_at': at(const Duration(days: 3))},
    {
      'id': 'se4',
      'action': 'new_ip_login',
      'detail': 'Chrome · macOS',
      'ip': '84.54.70.12',
      'created_at': at(const Duration(days: 6)),
    },
  ];
}
