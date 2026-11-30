import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

/// Sozlamalar sahifasi tarmoqqa chiqadimi (widget testlarida — yo'q, o'z testida almashtiriladi).
final presenceSettingsEnabledProvider = Provider<bool>((ref) => !Platform.environment.containsKey('FLUTTER_TEST'));

/// «Onlayn holatim» (MD 2026-11-26 §9): `GET /secure-chat-presence/settings` — har qurilmada server
/// qiymati; o'zgarish darhol ko'rinadi, `PATCH` rad etilsa qaytadi. null — o'qilmadi yoki backendda
/// yo'q (404/405) — qator ko'rsatilmaydi.
final presenceSettingsProvider = AsyncNotifierProvider.autoDispose<PresenceSettingsController, bool?>(
  PresenceSettingsController.new,
);

class PresenceSettingsController extends AsyncNotifier<bool?> {
  bool _busy = false;

  @override
  Future<bool?> build() async {
    final signedIn = ref.watch(sessionProvider.select((s) => s.isSignedIn));
    if (!signedIn || !ref.watch(presenceSettingsEnabledProvider)) return null;
    try {
      return await ref.read(profileRepositoryProvider).presenceVisible();
    } on ApiError {
      return null;
    }
  }

  /// true — saqlandi; false — rad etildi (holat qaytdi).
  Future<bool> setVisible(bool visible) async {
    final before = state.value;
    if (before == null || _busy || before == visible) return true;
    _busy = true;
    state = AsyncData(visible);
    try {
      final saved = await ref.read(profileRepositoryProvider).setPresenceVisible(visible);
      if (ref.mounted) state = AsyncData(saved);
      return true;
    } catch (_) {
      if (ref.mounted) state = AsyncData(before);
      return false;
    } finally {
      _busy = false;
    }
  }
}
