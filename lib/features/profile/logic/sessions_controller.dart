import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/user_session.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

enum RevokeOutcome {
  /// Boshqa qurilmadagi sessiya yopildi, ro'yxat yangilandi.
  removed,

  /// Shu qurilmaning sessiyasi yopildi — hisobdan chiqildi.
  signedOut,
}

/// Faol sessiyalar (`GET /auth/sessions`).
final sessionsProvider = AsyncNotifierProvider.autoDispose<SessionsController, List<UserSession>>(SessionsController.new);

class SessionsController extends AsyncNotifier<List<UserSession>> {
  @override
  Future<List<UserSession>> build() => ref.read(profileRepositoryProvider).sessions();

  /// `DELETE /auth/sessions/{id}`. Shu qurilmaniki bo'lsa — lokal chiqish.
  /// Hech bir qatorda "shu qurilma" belgisi bo'lmasa, `/auth/me` tekshiriladi
  /// va 401 bo'lsa ham chiqiladi (web: profile/page.tsx `revoke`).
  /// Xato bo'lsa [ApiError] tashlanadi.
  Future<RevokeOutcome> revoke(String id) async {
    final list = state.value ?? const <UserSession>[];
    final current = list.any((s) => s.id == id && s.current == true);
    final flagged = list.any((s) => s.current != null);
    final session = ref.read(sessionProvider.notifier);

    await ref.read(profileRepositoryProvider).revokeSession(id);

    if (current) {
      await session.signOut();
      return RevokeOutcome.signedOut;
    }
    if (!flagged) {
      try {
        await session.refreshUser();
      } on ApiError catch (e) {
        if (e.isUnauthorized) {
          await session.signOut();
          return RevokeOutcome.signedOut;
        }
      }
    }
    if (ref.mounted) ref.invalidateSelf();
    return RevokeOutcome.removed;
  }
}
