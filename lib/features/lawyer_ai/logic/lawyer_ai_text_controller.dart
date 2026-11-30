import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_texts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';

/// "Matn bo'yicha" tahlil holati: oxirgi so'rov ([tool] — vosita, null —
/// erkin savol), javob yoki xato.
class LawyerAiTextState {
  const LawyerAiTextState({this.tool, this.free = false, this.busy = false, this.answer = '', this.failure});

  /// Oxirgi ishlatilgan vosita (erkin savolda — null).
  final LawyerAiTextTool? tool;

  /// Erkin savol yuborildi ("So'rash").
  final bool free;
  final bool busy;

  /// Javob matni ('' — hali yo'q).
  final String answer;
  final LawyerAiFailure? failure;

  /// Natija yoki xato bormi (yoki kutilmoqda).
  bool get started => busy || answer.isNotEmpty || failure != null;
}

/// "Matn bo'yicha" tahlil (web `portal/AiAssistant.tsx`, `askAiAssistant`):
/// advokat ish materialini (holat, faktlar, hujjat matni) joylaydi va 8
/// vositadan birini ishlatadi yoki erkin savol beradi. Shaxsiy ma'lumotni
/// (telefon, e-pochta, JShShIR, pasport) backend AI'ga yuborishdan oldin
/// niqoblaydi. Matn faqat xotirada.
final lawyerAiTextProvider = NotifierProvider.autoDispose<LawyerAiTextController, LawyerAiTextState>(
  LawyerAiTextController.new,
);

class LawyerAiTextController extends Notifier<LawyerAiTextState> {
  CancelToken? _cancel;

  /// Matn kamida shuncha belgi bo'lsa vositalar ishlaydi (web `ready`).
  static const minLength = 8;

  /// Matnning eng ko'p uzunligi.
  static const maxLength = 20000;

  @override
  LawyerAiTextState build() {
    ref.onDispose(() => _cancel?.cancel());
    return const LawyerAiTextState();
  }

  /// Matn yetarlimi (vositalar va "So'rash" faol).
  static bool ready(String text) => text.trim().length >= minLength;

  /// [tool] bilan (null — erkin savol: matnning o'zi savol) tahlil. false —
  /// yuborilmadi (matn qisqa yoki javob kutilmoqda).
  bool run(String text, {LawyerAiTextTool? tool}) {
    final body = text.trim();
    if (!ready(body) || state.busy) return false;
    final clipped = body.length > maxLength ? body.substring(0, maxLength) : body;
    state = LawyerAiTextState(tool: tool, free: tool == null, busy: true);
    unawaited(_go(clipped, tool));
    return true;
  }

  /// Kutilayotgan javobni to'xtatadi.
  void stop() => _cancel?.cancel();

  Future<void> _go(String text, LawyerAiTextTool? tool) async {
    _cancel?.cancel();
    final cancel = _cancel = CancelToken();
    final locale = ref.read(langCodeProvider);
    try {
      final answer = await ref
          .read(lawyerAiRepositoryProvider)
          .analyze(
            tool == null ? text : lawyerAiTextInstruction(locale, tool),
            text: tool == null ? null : text,
            cancelToken: cancel,
          );
      if (!ref.mounted || !identical(_cancel, cancel)) return;
      state = LawyerAiTextState(tool: tool, free: tool == null, answer: answer.trim());
    } catch (e) {
      if (!ref.mounted || !identical(_cancel, cancel)) return;
      state = LawyerAiTextState(tool: tool, free: tool == null, failure: LawyerAiFailure.of(e));
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }
}
