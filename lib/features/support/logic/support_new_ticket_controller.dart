import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/models/support_meta.dart';
import '../data/models/support_ticket.dart';
import '../data/support_repository.dart';
import 'support_live_activity.dart';
import 'support_meta_provider.dart';
import 'support_text.dart';
import 'support_ticket_echo.dart';

/// Yangi murojaat formasi holati (matn ekranning o'zida).
class SupportNewTicketState {
  const SupportNewTicketState({this.category = '', this.urgent = false, this.submitting = false, this.error});

  /// Tanlangan mavzu ('' — matndan aniqlanadi).
  final String category;

  /// "Shoshilinch" → `priority: high`.
  final bool urgent;
  final bool submitting;

  /// Oxirgi yuborish xatosi (kontakt bloklandi, tarmoq va h.k.).
  final Object? error;

  SupportNewTicketState copyWith({String? category, bool? urgent, bool? submitting, Object? error, bool clearError = false}) =>
      SupportNewTicketState(
        category: category ?? this.category,
        urgent: urgent ?? this.urgent,
        submitting: submitting ?? this.submitting,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Yangi murojaat (`POST /support/tickets`).
///
/// Web (`SupportHub.submit`, `createSupportTicket`): mavzu (`subject`) —
/// matnning birinchi gapi; kategoriya tanlanmasa matndan aniqlanadi;
/// "Shoshilinch" → `priority: high`, aks holda `normal`; `source:
/// support_page`; `context` da sahifa, rol va mavzu tanlanganmi.
/// Yaratilgach Live Activity ochiladi ([supportLiveActivityProvider]).
final supportNewTicketProvider =
    NotifierProvider.autoDispose<SupportNewTicketController, SupportNewTicketState>(SupportNewTicketController.new);

class SupportNewTicketController extends Notifier<SupportNewTicketState> {
  @override
  SupportNewTicketState build() => const SupportNewTicketState();

  void setCategory(String key) => state = state.copyWith(category: key, clearError: true);

  void setUrgent(bool value) => state = state.copyWith(urgent: value);

  void clearError() {
    if (state.error != null) state = state.copyWith(clearError: true);
  }

  /// Joriy rol uchun mavzular (server kategoriyalari bilan).
  List<String> topics() {
    final meta = ref.read(supportMetaProvider).value ?? SupportMeta.fallback;
    return supportTopicsFor(seller: ref.read(sessionProvider).isSeller, meta: meta);
  }

  /// Yuboradi. Natija — yaratilgan murojaat; xato bo'lsa null va [SupportNewTicketState.error].
  Future<SupportTicket?> submit(String message) async {
    final text = message.trim();
    if (state.submitting || text.length < supportMessageMin) return null;
    final topics = this.topics();
    final picked = topics.contains(state.category) ? state.category : '';
    final role = ref.read(sessionProvider).role;
    final live = ref.read(supportLiveActivityProvider.notifier);
    state = state.copyWith(submitting: true, clearError: true);
    try {
      final ticket = await ref.read(supportRepositoryProvider).create(
            message: text,
            subject: supportSubjectFrom(text),
            category: supportResolveCategory(picked: picked, message: text, topics: topics),
            priority: state.urgent ? 'high' : 'normal',
            context: {
              'current_path': Routes.support,
              'role': _webRole(role),
              'topic_picked': picked.isNotEmpty,
            },
          );
      // Operator javobi kutilmoqda — forma yopilgan bo'lsa ham.
      unawaited(live.track(ticket));
      if (!ref.mounted) return ticket;
      state = state.copyWith(submitting: false);
      ref.read(supportTicketEchoProvider.notifier).emit(ticket);
      return ticket;
    } catch (e) {
      if (ref.mounted) state = state.copyWith(submitting: false, error: e);
      return null;
    }
  }

  /// Web portal roli (`client` | `lawyer` | `advocate`).
  static String _webRole(AppRole? role) => switch (role) {
        AppRole.lawyer => 'lawyer',
        AppRole.advocate => 'advocate',
        _ => 'client',
      };
}
