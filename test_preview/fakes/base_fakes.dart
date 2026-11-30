// Ko'rinish va simulyator sayohati uchun umumiy soxta holat: kirgan mijoz,
// rozilik darvozasi o'tilgan, socket ulanmaydi, hisoblagichlar sobit.
// Tarmoqqa hech narsa ketmaydi.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';

import 'app_lock_fakes.dart' show appLockTestOverrides;
import 'seller_cabinet_fakes.dart' show previewSellerCabinetJson;

/// Kirgan mijoz: Aziz Karimov.
class PreviewClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-client',
      'role': 'client',
      'name': 'Aziz Karimov',
      'first_name': 'Aziz',
      'last_name': 'Karimov',
      'phone': '+998901234567',
      'email': 'aziz.karimov@mail.uz',
      'lexgo_id': 'TH-100245',
      // Chatda qo'ng'iroq tugmalari ko'rinsin.
      'permissions': ['meetings.manage'],
      'region': 'tashkent',
    }),
  );
}

/// Kirgan sotuvchi: advokat Dilnoza Rahimova (tasdiqlangan, cheklovsiz).
class PreviewSellerSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-seller',
      'role': 'advokat',
      'name': 'Dilnoza Rahimova',
      'first_name': 'Dilnoza',
      'last_name': 'Rahimova',
      'phone': '+998935551122',
      'email': 'dilnoza.rahimova@advokat.uz',
      'lexgo_id': 'TH-200118',
      'region': 'tashkent',
      'account_status': 'active',
      'permissions': ['meetings.manage'],
    }),
    // Tasdiqlangan kabinet (statistika, reyting, yangi buyurtmalar bilan).
    seller: SellerAccess.fromJson(previewSellerCabinetJson()),
  );

  /// Kabinet ochilganda qayta o'qish tarmoqqa chiqmasin.
  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

/// Majburiy roziliklar qabul qilingan.
class PreviewConsentGate extends ConsentGateController {
  @override
  ConsentGateStatus build() => ConsentGateStatus.satisfied;
}

/// Hisoblagichlar: 2 ta bildirishnoma, 3 ta o'qilmagan xabar.
class PreviewBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts(notifications: 2, chats: 3);
}

/// Hech qachon ulanmaydigan socket.
class PreviewUserSocket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  @override
  Stream<Map<String, dynamic>> get events => const Stream.empty();

  @override
  Stream<Map<String, dynamic>> on(String prefix) => const Stream.empty();

  @override
  Stream<void> get reconnected => const Stream.empty();

  @override
  Stream<WsStatus> get statusChanges => const Stream.empty();

  @override
  bool get isOpen => false;

  @override
  void start() {}

  @override
  void stop() {}

  @override
  Future<void> reconnectNow() async {}

  @override
  Future<void> dispose() async {}
}

/// Kirgan mijozning asosiy holati (sessiya, darvoza, socket, hisoblagichlar).
/// [appLock] — ilova qulfi soxta
/// bog'liqliklari (qulf o'rnatilmagan; Keychain/`local_auth` ga tegilmaydi);
/// false — qulfni bo'lim ko'rinishi o'zi beradi.
List<Override> basePreviewOverrides({bool appLock = true}) => [
  sessionProvider.overrideWith(PreviewClientSession.new),
  consentGateProvider.overrideWith(PreviewConsentGate.new),
  badgesProvider.overrideWith(PreviewBadges.new),
  userSocketProvider.overrideWithValue(PreviewUserSocket()),
  if (appLock) ...appLockTestOverrides(),
];

/// Kirgan sotuvchining asosiy holati (sessiya, darvoza, socket, hisoblagichlar).
List<Override> sellerBasePreviewOverrides() => [
  sessionProvider.overrideWith(PreviewSellerSession.new),
  for (final o in basePreviewOverrides().skip(1)) o,
];
