import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/review_target.dart';
import 'package:tezkor_himoya_app/features/profile/logic/reviews_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/my_review_card.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/pending_review_card.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/review_sheet.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/scrollable_fill.dart';

/// Baholash va sharhlar: baholanmagan ishlar (`GET /reviews/pending`) va
/// qoldirilgan sharhlar (`GET /reviews/me`) — kartalar. Baho `POST /reviews`.
class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  Future<void> _rate(BuildContext context, ReviewTarget target, int stars) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ReviewSheet(target: target, initialRating: stars),
    );
    if (sent == true && context.mounted) showSnack(context, AppLocalizations.of(context).profileReviewsThanks);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    Widget note(String text) => AppCard(child: Text(text, style: muted));
    // Ketma-ket paydo bo'lish (ko'pi bilan 6 qadam).
    var step = 0;
    Widget item(Widget child) => FadeSlideIn(
      delay: Duration(milliseconds: 40 * math.min(step++, 6)),
      child: child,
    );

    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.profileMenuReviews)),
      body: RefreshIndicator.adaptive(
        // Xato ekranda ko'rsatiladi.
        onRefresh: () => ref.refresh(reviewsProvider.future).then<void>((_) {}, onError: (_) {}),
        child: AsyncView<ReviewsData>(
          value: ref.watch(reviewsProvider),
          onRetry: () => ref.invalidate(reviewsProvider),
          loading: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: const [
              Skeleton(width: 180, height: 18),
              SizedBox(height: 12),
              Skeleton(height: 120, radius: 20),
              SizedBox(height: 22),
              Skeleton(width: 160, height: 18),
              SizedBox(height: 12),
              Skeleton(height: 110, radius: 20),
            ],
          ),
          isEmpty: (d) => d.isEmpty,
          empty: ScrollableFill(
            child: EmptyView(message: l.profileReviewsEmpty, icon: AppIcons.duoStar),
          ),
          data: (d) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              item(
                SectionHeader(
                  title: d.pending.isEmpty
                      ? l.profileReviewsPendingTitle
                      : '${l.profileReviewsPendingTitle} · ${d.pending.length}',
                  padding: const EdgeInsets.only(bottom: 4),
                ),
              ),
              if (d.pending.isEmpty)
                item(note(l.profileReviewsNoPending))
              else ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(l.profileReviewsPendingLead, style: muted),
                ),
                for (final (i, t) in d.pending.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  item(PendingReviewCard(target: t, onRate: (n) => _rate(context, t, n))),
                ],
              ],
              const SizedBox(height: 26),
              item(SectionHeader(title: l.profileReviewsMineTitle)),
              if (d.mine.isEmpty)
                item(note(l.profileReviewsNoMine))
              else
                for (final (i, r) in d.mine.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  item(MyReviewCard(review: r)),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
