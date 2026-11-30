import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/client_profile.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

/// Hisob ma'lumotlari (`GET /clients/me`) — barcha rollar uchun.
final accountProvider = AsyncNotifierProvider.autoDispose<AccountController, ClientProfile>(AccountController.new);

class AccountController extends AsyncNotifier<ClientProfile> {
  @override
  Future<ClientProfile> build() {
    // Boshqa foydalanuvchi kirsa, eski ma'lumot ko'rsatilmasin.
    final uid = ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null));
    // Chiqish paytida (ekran yopilguncha) tokensiz so'rov yuborilmaydi.
    if (uid == null) return Completer<ClientProfile>().future;
    return ref.read(profileRepositoryProvider).account();
  }

  /// `PUT /clients/me`: ism, email va (o'zgargan bo'lsa) rasm. Keyin sessiyadagi
  /// foydalanuvchi (`/auth/me`) va shu ma'lumot qayta o'qiladi.
  /// Xato bo'lsa [ApiError] tashlanadi (422 — maydon xatolari).
  Future<void> save({required String name, required String email, String? avatarUrl}) async {
    final session = ref.read(sessionProvider.notifier);
    await ref.read(profileRepositoryProvider).updateAccount(name: name, email: email, avatarUrl: avatarUrl);
    try {
      await session.refreshUser();
    } catch (_) {
      // Sessiya keyinroq yangilanadi — saqlash baribir muvaffaqiyatli.
    }
    if (ref.mounted) ref.invalidateSelf();
  }
}
