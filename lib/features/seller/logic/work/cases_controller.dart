import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/cases_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/case_client.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/cases_state.dart';

/// "Mening ishlarim" (`GET /lawyers/me/cases`) va mijoz ismlari
/// (`GET /lawyers/me/clients`, ixtiyoriy). Tahrirlash: `PATCH /cases/{id}`.
///
/// Web: `components/portal/SellerCases.tsx`, `CaseManageModal.tsx`.
final casesProvider = AsyncNotifierProvider.autoDispose<CasesController, CasesState>(CasesController.new);

class CasesController extends AsyncNotifier<CasesState> {
  CasesRepository get _repo => ref.read(casesRepositoryProvider);

  @override
  Future<CasesState> build() => _load();

  Future<CasesState> _load() async {
    final clients = _repo.clients().catchError((_) => const <CaseClient>[]);
    final cases = await _repo.list();
    final names = {
      for (final c in await clients)
        if (c.id.isNotEmpty && c.name.isNotEmpty) c.id: c.name,
    };
    return CasesState(cases: cases, clientNames: names);
  }

  /// Pastga tortib yangilash. Ro'yxat bor bo'lsa, xato tashlanadi.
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

  /// Ishni saqlash (403 — faqat o'qish uchun, xato tashlanadi).
  Future<void> save(String caseId, {required String status, required String stage, required String nextAction}) async {
    final updated = await _repo.update(caseId, status: status, stage: stage, nextAction: nextAction);
    final s = state.value;
    if (!ref.mounted || s == null) return;
    state = AsyncData(
      s.copyWith(
        cases: [
          for (final c in s.cases)
            c.id == caseId
                ? (updated ??
                      c.copyWith(
                        status: status,
                        stage: stage.trim().isEmpty ? c.stage : stage.trim(),
                        nextAction: nextAction.trim().isEmpty ? c.nextAction : nextAction.trim(),
                      ))
                : c,
        ],
      ),
    );
  }
}
