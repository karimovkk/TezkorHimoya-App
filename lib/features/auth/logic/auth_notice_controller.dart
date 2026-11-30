import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kirish sahifasida yoki "ariza yuborildi" sahifasida ko'rsatiladigan xabar.
enum AuthNoticeKind {
  /// Hisob yaratildi, roli 2FA talab qiladi — login orqali kiring.
  loginRequired,

  /// Hisob yaratildi, lekin sessiyani ochib bo'lmadi — login orqali kiring.
  accountCreated,

  /// Bu raqam allaqachon ro'yxatdan o'tgan.
  phoneExists,

  /// Eski javob: ariza adminga yuborildi ([AuthNotice.message] — server matni).
  pending,
}

class AuthNotice {
  const AuthNotice(this.kind, {this.message = ''});

  final AuthNoticeKind kind;

  /// Server matni (o'zbekcha).
  final String message;
}

/// Oqimlar orasida bitta xabar (ro'yxatdan o'tish → kirish sahifasi).
final authNoticeProvider = NotifierProvider<AuthNoticeController, AuthNotice?>(AuthNoticeController.new);

class AuthNoticeController extends Notifier<AuthNotice?> {
  @override
  AuthNotice? build() => null;

  void show(AuthNotice notice) => state = notice;

  void clear() {
    if (state != null) state = null;
  }
}
