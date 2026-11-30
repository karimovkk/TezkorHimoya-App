import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/chat/chat_composer_draft.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/client_questions.dart';

/// Buyurtma sahifasidagi "Mijozga savollar · TH AI" kapsulasi ichi (MD 2026-11-26 §5):
/// - boshida — bitta gap va "Savollarni tayyorlash" (so'rov faqat shu bosilganda);
/// - kutish — aylana va izoh (javob ~20 s);
/// - xato — sababi va (mumkin bo'lsa) "Qayta urinish";
/// - savollar — kartochkalar (savol va nega kerakligi), bosilsa belgilanadi/olinadi (boshida hammasi);
///   pastda "Chatga qo'yish" — tanlanganlar chatning yozish maydoniga tushadi, advokat tahrirlab o'zi
///   yuboradi. Hech narsa o'zi yuborilmaydi.
class SellerClientQuestions extends ConsumerWidget {
  const SellerClientQuestions({super.key, required this.orderId, required this.roomId});

  final String orderId;
  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = ref.watch(clientQuestionsProvider(orderId));
    final ctrl = ref.read(clientQuestionsProvider(orderId).notifier);
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final error = s.error;
    if (s.loading) {
      return Row(
        key: const ValueKey('client-questions-loading'),
        children: [
          SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary)),
          const SizedBox(width: 12),
          Expanded(child: FitText(l.sellerWorkAiQuestionsLoading, minScale: 0.7, style: muted)),
        ],
      );
    }
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitText(error.text(l), minScale: 0.7, style: muted),
          const SizedBox(height: 8),
          if (error.retryable)
            InlineAction(
              key: const ValueKey('client-questions-retry'),
              label: l.commonRetry,
              icon: AppIcons.refresh,
              expand: true,
              onPressed: () => unawaited(ctrl.load()),
            ),
        ],
      );
    }
    if (!s.ready) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitText(l.sellerWorkAiQuestionsLead, minScale: 0.7, style: muted),
          const SizedBox(height: 8),
          InlineAction(
            key: const ValueKey('client-questions-load'),
            label: l.sellerWorkAiQuestionsMake,
            icon: AppIcons.sparkle,
            expand: true,
            onPressed: () => unawaited(ctrl.load()),
          ),
        ],
      );
    }
    final count = s.picked.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FitText(l.sellerWorkAiQuestionsHint, minScale: 0.7, style: muted),
        for (final (i, q) in s.items.indexed) ...[
          const SizedBox(height: 8),
          _QuestionCard(
            key: ValueKey('client-question-$i'),
            question: q,
            picked: s.picked.contains(i),
            onTap: () {
              HapticFeedback.selectionClick();
              ctrl.toggle(i);
            },
          ),
        ],
        const SizedBox(height: 12),
        WideButton(
          key: const ValueKey('client-questions-to-chat'),
          label: l.sellerWorkAiQuestionsToChat(count),
          icon: AppIcons.chat,
          onPressed: count == 0
              ? null
              : () {
                  ref.read(chatComposerDraftProvider.notifier).put(roomId, s.draft());
                  openRoute(context, Routes.sellerChat(roomId));
                },
        ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({super.key, required this.question, required this.picked, required this.onTap});

  final ClientQuestion question;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final motion = motionDurationOf(context, const Duration(milliseconds: 160));
    return Semantics(
      checked: picked,
      button: true,
      child: Material(
        color: picked ? cs.primary.withValues(alpha: 0.06) : cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: picked ? cs.primary : cs.outlineVariant, width: picked ? 1.4 : 0.8),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: motion,
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: picked ? cs.primary : Colors.transparent,
                    border: Border.all(color: picked ? cs.primary : cs.outline, width: 1.6),
                  ),
                  child: picked ? Icon(AppIcons.check, size: 14, color: cs.onPrimary) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        question.text,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.35),
                      ),
                      if (question.why.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          question.why,
                          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
