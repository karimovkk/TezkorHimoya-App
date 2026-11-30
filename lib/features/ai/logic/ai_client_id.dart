import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';

/// AI so'rovlaridagi `{clientId}`:
/// - kirgan foydalanuvchi — `/auth/me` dagi `id` (lexgo_id ham, mijoz profili
///   id si ham emas);
/// - mehmon — qurilmada saqlangan tasodifiy UUID.
Future<String> resolveAiClientId(Ref ref, {required bool guest}) async {
  if (guest) return ref.read(aiRepositoryProvider).guestClientId();
  final id = ref.read(sessionProvider).user?.id.trim() ?? '';
  if (id.isEmpty) throw ApiError(401);
  return id;
}
