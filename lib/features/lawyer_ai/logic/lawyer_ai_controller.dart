import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_ids.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_save_result.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';

/// Vaqt manbai (testlarda almashtiriladi): kutish soati va "juda uzoq kutildi".
final lawyerAiClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// TH AI suhbati — ish bo'yicha ([LawyerAiContext.key]: bir ishga bitta
/// suhbat, ishsiz — `none`); sahifa ochiq turguncha (yopilsa yo'qoladi,
/// kutilayotgan so'rov bekor qilinadi).
final lawyerAiProvider = NotifierProvider.autoDispose.family<LawyerAiController, LawyerAiState, String>(
  LawyerAiController.new,
);

/// TH AI — advokat va yurist yordamchisi (`POST /api/ai/assistant`,
/// `mode: lawyer_copilot`). Web manbasi: `law/components/copilot/CopilotPanel.tsx`
/// (`send`, `retry`, `cancel`, `newChat`, `save`, `rate`), `store.ts`
/// (`detach`, `attach`).
///
/// - Bir vaqtda bitta savol; savol trim qilinadi, 4000 belgigacha.
/// - Har urinish — yangi `request_id`; suhbat — bitta `session_id` ("Yangi
///   suhbat"da yangisi).
/// - Savol sahifa va ish bilan ([send] `context`); "Kontekstni uzish"dan
///   keyin ([detach]) — ishsiz; qayta urinish o'sha savolning kontekstida.
/// - To'xtatish — so'rov bekor qilinadi, savol "to'xtatildi" bo'lib qoladi
///   (qayta yuborish mumkin).
/// - Taklif qoralama sifatida faqat [saveAction] da saqlanadi — UI uni
///   foydalanuvchi tasdiqlagandan keyin chaqiradi.
/// - 403 `*_copilot_role_required` — TH AI bu hisobga yopiq
///   ([LawyerAiAccessController.markDenied]): sahifa "ochiq emas" holatiga o'tadi.
/// - Suhbat faqat xotirada (Prefs/SecureStore/logga yozilmaydi).
class LawyerAiController extends Notifier<LawyerAiState> {
  LawyerAiController(this.contextKey);

  /// Suhbat kaliti ([LawyerAiContext.key]).
  final String contextKey;

  CancelToken? _cancel;
  int _seq = 0;

  /// Har savolning konteksti (qayta urinish shu bilan).
  final _contexts = <String, LawyerAiContext>{};

  /// Suhbatda eng ko'p savol (web `MAX_TURNS`).
  static const maxTurns = 60;

  /// Savolning eng ko'p uzunligi (web `maxLength`).
  static const maxLength = 4000;

  @override
  LawyerAiState build() {
    ref.onDispose(() => _cancel?.cancel());
    return LawyerAiState(sessionId: newLawyerAiId());
  }

  DateTime _now() => ref.read(lawyerAiClockProvider)();

  bool get _denied => ref.read(lawyerAiAccessProvider).isDenied;

  LawyerAiRepository get _repo => ref.read(lawyerAiRepositoryProvider);

  /// Yangi savol [context] sahifasidan (kontekst uzilgan bo'lsa — ishsiz).
  /// false — yuborilmadi (bo'sh, javob kutilmoqda yoki TH AI yopiq).
  bool send(String raw, {LawyerAiContext context = LawyerAiContext.home}) {
    final text = raw.trim();
    if (text.isEmpty || state.sending || _denied) return false;
    final ask = text.length > maxLength ? text.substring(0, maxLength) : text;
    final ctx = state.attached ? context : context.detached;
    final turn = LawyerAiTurn(
      id: 't${++_seq}',
      ask: ask,
      status: LawyerAiTurnStatus.sending,
      startedAt: _now(),
      surface: ctx.surface,
      entity: ctx.entity,
    );
    _contexts[turn.id] = ctx;
    final turns = [...state.turns, turn];
    final kept = turns.length > maxTurns ? turns.sublist(turns.length - maxTurns) : turns;
    _contexts.removeWhere((id, _) => !kept.any((t) => t.id == id));
    state = state.copyWith(turns: kept);
    unawaited(_run(turn));
    return true;
  }

  /// Javob olinmagan (yoki to'xtatilgan) savolni qayta yuboradi.
  void retry(String turnId) {
    if (state.sending || _denied) return;
    final i = state.turns.indexWhere((t) => t.id == turnId);
    if (i < 0) return;
    final old = state.turns[i];
    if (old.status != LawyerAiTurnStatus.failed && old.status != LawyerAiTurnStatus.stopped) return;
    if (old.failure != null && !old.failure!.canRetry) return;
    final turn = old.copyWith(status: LawyerAiTurnStatus.sending, startedAt: _now(), clearFailure: true);
    _put(turn);
    unawaited(_run(turn));
  }

  /// Kutilayotgan javobni to'xtatadi (savol "to'xtatildi" bo'lib qoladi).
  void stop() => _cancel?.cancel();

  /// Yangi suhbat: kutilayotgan so'rov bekor qilinadi, savollar tozalanadi
  /// (kontekst holati — uzilgan yoki bog'langan — saqlanadi).
  void newChat() {
    _cancel?.cancel();
    _cancel = null;
    _contexts.clear();
    state = LawyerAiState(sessionId: newLawyerAiId(), attached: state.attached);
  }

  /// "Kontekstni uzish": keyingi savollar ishsiz (umumiy) bo'ladi.
  void detach() {
    if (state.attached) state = state.copyWith(attached: false);
  }

  /// "Kontekstni qaytarish".
  void attach() {
    if (!state.attached) state = state.copyWith(attached: true);
  }

  /// Taklifni qoralama sifatida saqlaydi — faqat foydalanuvchi tasdiqlagandan
  /// keyin chaqiriladi. Nom bo'lmasa — [fallbackTitle], matn bo'lmasa —
  /// javob matni; ish — taklifning o'zi aytgani, bo'lmasa savolniki.
  Future<void> saveAction(String turnId, LawyerAiAction action, {required String fallbackTitle}) async {
    final t = _turn(turnId);
    final reply = t?.reply;
    if (t == null || reply == null || !action.saveable) return;
    if (t.saves[action.id]?.state == LawyerAiSaveState.saving) return;
    _setSave(turnId, action.id, const LawyerAiSave(LawyerAiSaveState.saving));
    final own = LawyerAiEntityType.tryParse(action.entityType);
    final entity = own != null && action.entityId.isNotEmpty ? LawyerAiEntity(own, action.entityId) : t.entity;
    try {
      final r = await _repo.save(
        LawyerAiSaveInput(
          requestId: reply.requestId,
          actionId: action.id,
          actionType: action.type,
          title: action.title.isNotEmpty ? action.title : fallbackTitle,
          content: action.content.isNotEmpty ? action.content : reply.answer,
          surface: t.surface,
          entity: entity,
        ),
      );
      if (!ref.mounted) return;
      final s = switch (r.status) {
        LawyerAiSaveStatus.saved => LawyerAiSaveState.saved,
        LawyerAiSaveStatus.confirmationRequired => LawyerAiSaveState.confirmationRequired,
        LawyerAiSaveStatus.notExecuted => LawyerAiSaveState.notExecuted,
      };
      _setSave(turnId, action.id, LawyerAiSave(s, message: r.message));
    } catch (e) {
      if (!ref.mounted) return;
      final failure = LawyerAiFailure.of(e);
      if (failure.kind == LawyerAiFailureKind.role) ref.read(lawyerAiAccessProvider.notifier).markDenied();
      _setSave(turnId, action.id, LawyerAiSave(LawyerAiSaveState.error, failure: failure));
    }
  }

  /// Javobga baho yuboradi (keyin o'zgartirish mumkin). Xato — tashlanadi
  /// (oyna o'zida ko'rsatadi).
  Future<void> rate(String turnId, LawyerAiFeedback feedback) async {
    final reply = _turn(turnId)?.reply;
    if (reply == null) return;
    await _repo.feedback(reply.requestId, feedback.rating, useful: feedback.useful, comment: feedback.comment);
    if (!ref.mounted) return;
    final t = _turn(turnId);
    if (t != null) _put(t.copyWith(feedback: feedback));
  }

  LawyerAiTurn? _turn(String id) {
    for (final t in state.turns) {
      if (t.id == id) return t;
    }
    return null;
  }

  void _setSave(String turnId, String actionId, LawyerAiSave save) {
    final t = _turn(turnId);
    if (t == null) return;
    _put(t.copyWith(saves: {...t.saves, actionId: save}));
  }

  void _put(LawyerAiTurn turn) {
    state = state.copyWith(turns: [for (final t in state.turns) t.id == turn.id ? turn : t]);
  }

  Future<void> _run(LawyerAiTurn turn) async {
    final cancel = _cancel = CancelToken();
    final sessionId = state.sessionId;
    final started = _now();
    final question = LawyerAiQuestion(
      message: turn.ask,
      sessionId: sessionId,
      requestId: newLawyerAiId(),
      locale: ref.read(langCodeProvider),
      role: ref.read(sessionProvider).user?.role ?? '',
      time: started,
      context: _contexts[turn.id] ?? LawyerAiContext(surface: turn.surface, entity: turn.entity),
    );
    try {
      final reply = await _repo.ask(question, cancelToken: cancel);
      if (!ref.mounted || state.sessionId != sessionId) return;
      _update(turn.id, (t) => t.copyWith(status: LawyerAiTurnStatus.done, reply: reply, saves: const {}));
    } catch (e) {
      if (!ref.mounted || state.sessionId != sessionId) return;
      final failure = LawyerAiFailure.of(e, elapsed: _now().difference(started));
      if (failure.kind == LawyerAiFailureKind.role) ref.read(lawyerAiAccessProvider.notifier).markDenied();
      final stopped = failure.kind == LawyerAiFailureKind.stopped;
      _update(
        turn.id,
        (t) => t.copyWith(status: stopped ? LawyerAiTurnStatus.stopped : LawyerAiTurnStatus.failed, failure: failure),
      );
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  void _update(String id, LawyerAiTurn Function(LawyerAiTurn t) change) {
    final t = _turn(id);
    if (t == null || t.status != LawyerAiTurnStatus.sending) return;
    _put(change(t));
  }
}
