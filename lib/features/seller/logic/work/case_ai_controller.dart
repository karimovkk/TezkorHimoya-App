import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/case_ai_api.dart';

/// Ish AI vositalari xatosi turi (kapsula ichida ko'rsatiladi).
enum CaseAiFailure {
  /// 402 — imkoniyat hisobda yoqilmagan.
  quota,

  /// 403 — bu ish uchun ruxsat yo'q (vositalar nofaol).
  denied,

  /// 429 — so'rovlar juda ko'p.
  rate,

  /// Internet yo'q.
  offline,

  /// Boshqasi (5xx va h.k.).
  other,
}

/// Ish AI vositalari holati.
class CaseAiState {
  const CaseAiState({
    this.running,
    this.results = const {},
    this.approved = const {},
    this.failure,
    this.failureTool,
    this.error,
  });

  /// Hozir tayyorlanayotgan vosita (bir vaqtda bitta).
  final CaseAiTool? running;

  /// Oxirgi tayyorlangan, hali tasdiqlanmagan natijalar (xotirada).
  final Map<CaseAiTool, String> results;

  /// Telefonda saqlangan (tasdiqlangan) natijalar.
  final Map<CaseAiTool, CaseAiApproved> approved;

  /// Oxirgi xato (null — yo'q) va qaysi vositada.
  final CaseAiFailure? failure;
  final CaseAiTool? failureTool;

  /// Xatoning o'zi (matn uchun).
  final Object? error;

  /// 403 — vositalar bu ishda ishlamaydi.
  bool get denied => failure == CaseAiFailure.denied;

  /// Vosita uchun ko'rsatiladigan matn: tasdiqlanmagan yangi natija, bo'lmasa
  /// tasdiqlangani ('' — yo'q).
  String textOf(CaseAiTool t) => results[t] ?? approved[t]?.text ?? '';

  CaseAiState copyWith({
    CaseAiTool? running,
    bool clearRunning = false,
    Map<CaseAiTool, String>? results,
    Map<CaseAiTool, CaseAiApproved>? approved,
    CaseAiFailure? failure,
    CaseAiTool? failureTool,
    Object? error,
    bool clearFailure = false,
  }) => CaseAiState(
    running: clearRunning ? null : (running ?? this.running),
    results: results ?? this.results,
    approved: approved ?? this.approved,
    failure: clearFailure ? null : (failure ?? this.failure),
    failureTool: clearFailure ? null : (failureTool ?? this.failureTool),
    error: clearFailure ? null : (error ?? this.error),
  );
}

/// Ish bo'yicha AI vositalari (2026-11-23, web `portal/CaseAiTools.tsx`):
/// xulosa, xronologiya, yetishmayotgan hujjatlar, mijozga savollar,
/// versiyalarni solishtirish — `POST /ai/cases/{id}/tools`. Natija
/// tahrirlanadi va "Tasdiqlash"da telefonda saqlanadi ([CaseAiStore]).
///
/// - Bir vaqtda bitta vosita; xato — kapsula ichida (402 — yoqilmagan, 403 —
///   ruxsat yo'q, 429 — keyinroq; qolgani — qayta urinish).
/// - Tasdiqlangan natijalar sahifa ochilganda o'qiladi (shu foydalanuvchi va
///   shu ish bo'yicha).
final caseAiProvider = NotifierProvider.autoDispose.family<CaseAiController, CaseAiState, String>(CaseAiController.new);

class CaseAiController extends Notifier<CaseAiState> {
  CaseAiController(this.caseId);

  final String caseId;

  String get _user => ref.read(sessionProvider).user?.id ?? '';

  @override
  CaseAiState build() {
    unawaited(_loadApproved());
    return const CaseAiState();
  }

  Future<void> _loadApproved() async {
    final store = ref.read(caseAiStoreProvider);
    final user = _user;
    final found = <CaseAiTool, CaseAiApproved>{};
    for (final t in CaseAiTool.values) {
      final a = await store.read(user, caseId, t);
      if (a != null) found[t] = a;
    }
    if (!ref.mounted || found.isEmpty) return;
    state = state.copyWith(approved: {...found, ...state.approved});
  }

  static CaseAiFailure failureOf(Object e) {
    if (e is! ApiError) return CaseAiFailure.other;
    if (e.status == 0 && !e.isAborted) return CaseAiFailure.offline;
    if (e.status == 402) return CaseAiFailure.quota;
    if (e.status == 403) return CaseAiFailure.denied;
    if (e.status == 429) return CaseAiFailure.rate;
    return CaseAiFailure.other;
  }

  /// Vositani ishga tushiradi; natija matni (null — xato yoki band).
  Future<String?> run(CaseAiTool tool) async {
    if (state.running != null || state.denied) return null;
    state = state.copyWith(running: tool, clearFailure: true);
    try {
      final r = await ref.read(caseAiApiProvider).run(caseId, tool);
      if (!ref.mounted) return null;
      state = state.copyWith(clearRunning: true, results: {...state.results, tool: r.result});
      return r.result;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(clearRunning: true, failure: failureOf(e), failureTool: tool, error: e);
      return null;
    }
  }

  /// Tahrirlangan natijani tasdiqlaydi — telefonda saqlanadi. Xato tashlanadi.
  Future<void> approve(CaseAiTool tool, String text) async {
    final saved = await ref.read(caseAiStoreProvider).write(_user, caseId, tool, text.trim(), DateTime.now());
    if (!ref.mounted) return;
    final results = {...state.results}..remove(tool);
    state = state.copyWith(results: results, approved: {...state.approved, tool: saved});
  }

  /// Xato qatorini yopadi (qayta urinishdan oldin).
  void clearFailure() {
    if (state.failure != null && !state.denied) state = state.copyWith(clearFailure: true);
  }
}
