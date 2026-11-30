import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';

/// Saqlangan AI qoralamalari ("Qoralamalar"): ish kaliti bo'yicha
/// ([LawyerAiEntity.key]; `none` — hamma qoralamalar). Sahifa yopilsa so'rov
/// bekor qilinadi; pastga tortib yangilanadi.
///
/// Web manbasi: `law/components/copilot/CopilotDrafts.tsx`.
final lawyerAiDraftsProvider = AsyncNotifierProvider.autoDispose
    .family<LawyerAiDraftsController, List<LawyerAiArtifact>, String>(LawyerAiDraftsController.new);

class LawyerAiDraftsController extends AsyncNotifier<List<LawyerAiArtifact>> {
  LawyerAiDraftsController(this.entityKey);

  /// [LawyerAiEntity.key] yoki `none`.
  final String entityKey;

  CancelToken? _cancel;

  @override
  Future<List<LawyerAiArtifact>> build() {
    ref.onDispose(() => _cancel?.cancel());
    return _load();
  }

  Future<List<LawyerAiArtifact>> _load() {
    _cancel?.cancel();
    final cancel = _cancel = CancelToken();
    return ref.read(lawyerAiRepositoryProvider).drafts(LawyerAiEntity.fromKey(entityKey), cancelToken: cancel);
  }

  /// Qayta o'qish. Ro'yxat ko'rinib turgan bo'lsa, xato tashlanadi.
  Future<void> refresh() async {
    try {
      final next = await _load();
      if (ref.mounted) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }
}
