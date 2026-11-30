import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/review_target.dart';
import 'package:tezkor_himoya_app/features/profile/logic/reviews_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/action_error.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/avatar_view.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/motion.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/star_rating.dart';

/// Yakunlangan ishni baholash: mutaxassis, katta yulduzlar (1-5, standart
/// [initialRating]) va baho nomi, ixtiyoriy izoh. Natija: true — yuborildi.
class ReviewSheet extends ConsumerStatefulWidget {
  const ReviewSheet({super.key, required this.target, this.initialRating = 5});

  final ReviewTarget target;
  final int initialRating;

  @override
  ConsumerState<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<ReviewSheet> {
  final _comment = TextEditingController();
  late int _rating = widget.initialRating.clamp(1, 5);
  bool _busy = false;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  String _ratingLabel(AppLocalizations l, int n) => switch (n) {
        1 => l.profileRating1,
        2 => l.profileRating2,
        3 => l.profileRating3,
        4 => l.profileRating4,
        _ => l.profileRating5,
      };

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _serverErrors = const {};
    });
    try {
      await ref.read(reviewsProvider.notifier).submit(widget.target, rating: _rating, comment: _comment.text);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, lang);
      setState(() => _serverErrors = fields);
      if (fields['comment'] == null && fields['rating'] == null) showActionError(context, l.profileReviewsSendFailed, e);
    } catch (e) {
      if (mounted) showActionError(context, l.profileReviewsSendFailed, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = widget.target;
    final name = t.lawyerDisplayName.isEmpty ? '—' : t.lawyerDisplayName;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(l.profileReviewsModalTitle, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AvatarView(url: '', name: name, radius: 20),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleSmall),
                    if (t.service.isNotEmpty)
                      Text(
                        serverText(context, t.service),
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Semantics(
            label: l.profileReviewsRatingLabel,
            child: Center(
              child: StarRating(value: _rating, size: 38, onChanged: _busy ? null : (n) => setState(() => _rating = n)),
            ),
          ),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: motionOf(context),
            child: Text(
              _ratingLabel(l, _rating),
              key: ValueKey(_rating),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(color: cs.primary),
            ),
          ),
          if (_serverErrors['rating'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _serverErrors['rating']!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
              ),
            ),
          const SizedBox(height: 18),
          AppTextField(
            controller: _comment,
            label: l.profileReviewsCommentLabel,
            hint: l.profileReviewsCommentPh,
            enabled: !_busy,
            errorText: _serverErrors['comment'],
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 20),
          AppButton(label: l.commonSend, loading: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}
