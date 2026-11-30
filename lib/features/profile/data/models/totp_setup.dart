import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Authenticator ilovasini ulash: `POST /auth/2fa/totp/setup` javobi.
/// Keyin `POST /auth/2fa/totp/enable {setup_id, code}`.
///
/// Web: `setupTotp`, `qrSrc` (`law/lib/services/backend.ts`).
/// XAVFSIZLIK: [secret] faqat ekranda ko'rsatiladi, saqlanmaydi va log qilinmaydi.
class TotpSetup {
  const TotpSetup({
    required this.setupId,
    required this.secret,
    required this.otpauthUrl,
    required this.qrCode,
    required this.expiresAt,
  });

  final String setupId;

  /// Base32 kalit ('' — yo'q).
  final String secret;

  /// Faqat `otpauth://` havola, bo'lmasa ''.
  final String otpauthUrl;

  /// QR rasm manbai: `data:image/...`, `https://...` yoki backendning nisbiy
  /// yo'li (`/...`); '' — ko'rsatib bo'lmaydi.
  final String qrCode;
  final DateTime? expiresAt;

  /// Skanerlash yoki kiritish uchun hech narsa yo'q — sozlashni tugatib bo'lmaydi.
  bool get usable => setupId.isNotEmpty && (qrCode.isNotEmpty || secret.isNotEmpty || otpauthUrl.isNotEmpty);

  static final _otpauth = RegExp(r'^otpauth://', caseSensitive: false);
  static final _secretParam = RegExp(r'[?&]secret=([^&#]+)', caseSensitive: false);

  factory TotpSetup.fromJson(Map<String, dynamic> j) {
    final uri = str(pick(j, const ['otpauth_url', 'otpauth_uri', 'provisioning_uri', 'authenticator_uri', 'uri'])).trim();
    final otpauthUrl = _otpauth.hasMatch(uri) ? uri : '';
    var secret = str(j['secret']).trim();
    if (secret.isEmpty && otpauthUrl.isNotEmpty) {
      final m = _secretParam.firstMatch(otpauthUrl);
      if (m != null) {
        try {
          secret = Uri.decodeComponent(m.group(1)!);
        } catch (_) {
          secret = m.group(1)!;
        }
      }
    }
    return TotpSetup(
      setupId: str(pick(j, const ['setup_id', 'id', 'verification_id'])).trim(),
      secret: secret,
      otpauthUrl: otpauthUrl,
      qrCode: qrSource(pick(j, const ['qr_code', 'qr_code_url', 'qr', 'qr_image', 'qr_code_base64'])),
      expiresAt: dateOf(j['expires_at']),
    );
  }

  /// QR qiymati → rasm manbai (web `qrSrc`): `data:image` va `https` o'zgarmaydi,
  /// SVG matni va yalang'och base64 PNG `data:` ga aylanadi, nisbiy yo'l
  /// saqlanadi; boshqasi ''.
  static String qrSource(Object? v) {
    final s = str(v).trim();
    if (s.isEmpty) return '';
    if (RegExp(r'^data:image/', caseSensitive: false).hasMatch(s) ||
        RegExp(r'^https://', caseSensitive: false).hasMatch(s)) {
      return s;
    }
    if (RegExp(r'^(<svg|<\?xml)', caseSensitive: false).hasMatch(s)) {
      return 'data:image/svg+xml;charset=utf-8,${Uri.encodeComponent(s)}';
    }
    if (s.length > 64 && RegExp(r'^[A-Za-z0-9+/=\s]+$').hasMatch(s)) {
      return 'data:image/png;base64,${s.replaceAll(RegExp(r'\s+'), '')}';
    }
    if (s.startsWith('/')) return s;
    return '';
  }
}
