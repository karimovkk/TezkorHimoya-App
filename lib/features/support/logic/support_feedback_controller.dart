import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/models/support_ticket.dart';
import '../data/support_repository.dart';
import 'feedback_form.dart';
import 'support_ticket_echo.dart';

/// Mening «Xato va takliflar» murojaatlarim (oxirgi 50 tadan `feedback*`).
final feedbackTicketsProvider = FutureProvider.autoDispose<List<SupportTicket>>(
  (ref) => ref.read(supportRepositoryProvider).feedbackTickets(),
);

class SupportFeedbackState {
  const SupportFeedbackState({this.submitting = false, this.error});

  final bool submitting;

  /// Oxirgi yuborish xatosi (kontakt bloklandi, tarmoq va h.k.).
  final Object? error;
}

/// «Xato va takliflar» yuborish (web `FeedbackPage.submit`): murojaat
/// `POST /support/tickets` bilan — `source: feedback_bug | feedback_suggestion
/// | feedback_other`, `context` da tur, bo'lim, sahifa, rol, "javob
/// berilganda xabar bering" va (bo'lsa) skrinshot. Javoblar odatdagi yordam
/// yozishmasi orqali keladi.
final supportFeedbackProvider = NotifierProvider.autoDispose<SupportFeedbackController, SupportFeedbackState>(
  SupportFeedbackController.new,
);

class SupportFeedbackController extends Notifier<SupportFeedbackState> {
  @override
  SupportFeedbackState build() => const SupportFeedbackState();

  void clearError() {
    if (state.error != null) state = SupportFeedbackState(submitting: state.submitting);
  }

  /// Yuboradi (tekshiruvni ekran qiladi). Natija — yaratilgan murojaat;
  /// xato bo'lsa null va [SupportFeedbackState.error].
  Future<SupportTicket?> submit({
    required FeedbackKind kind,
    required FeedbackModule module,
    required String subject,
    required String details,
    required bool notifyWhenAnswered,
    FeedbackShot? shot,
  }) async {
    if (state.submitting) return null;
    final title = subject.trim();
    final text = details.trim();
    if (title.length < feedbackSubjectMin || text.length < feedbackDetailsMin) return null;
    state = const SupportFeedbackState(submitting: true);
    try {
      final ticket = await ref
          .read(supportRepositoryProvider)
          .create(
            message: text,
            subject: title,
            category: kind.category,
            priority: kind.priority,
            source: kind.source,
            context: feedbackContext(
              kind: kind,
              module: module,
              role: ref.read(sessionProvider).user?.appRole,
              notifyWhenAnswered: notifyWhenAnswered,
              shot: shot,
            ),
          );
      if (!ref.mounted) return ticket;
      state = const SupportFeedbackState();
      ref.read(supportTicketEchoProvider.notifier).emit(ticket);
      ref.invalidate(feedbackTicketsProvider);
      return ticket;
    } catch (e) {
      if (ref.mounted) state = SupportFeedbackState(error: e);
      return null;
    }
  }
}
