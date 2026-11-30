import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_actions_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

/// Ishni baholash (`POST /urgent-advokat/requests/{id}/rating`) — Buyurtmalardagi
/// baholash paneli uslubida: katta yulduzlar (oltin — faqat yulduzlar),
/// qolgan vaqt och ko'k qatorda ([StateBar], har soniyada), izoh va to'liq
/// enli "Bahoni yuborish".
///
/// Qoidalar (o'zgarmagan):
/// - forma faqat yozuvning mijoziga va `rating.available && !rating.submitted` da;
/// - qolgan vaqt `deadline_at` dan (qaror backendniki, ~15 daqiqa); muddat
///   o'tgach — "Baholash oynasi yopildi";
/// - 1–2 yulduzda shikoyat matni so'raladi (backend sifat shikoyatini ochadi);
/// - 409 — oyna yopiq (xato emas). Boshqa xato — panel ichida.
///
/// Baho qo'yilgan — rahmat va oltin yulduzlar; shikoyat ochilgan — shu haqida.
class UrgentRatingPanel extends ConsumerStatefulWidget {
  const UrgentRatingPanel({super.key, required this.request});

  final UrgentRequest request;

  /// 1–2 yulduz — shikoyat.
  static const complaintMaxStars = 2;

  /// Sahifada panel kerakmi (ko'rsatadigan narsa bormi).
  static bool shows(UrgentRequest r, UrgentActionsState a, {required bool mine, required DateTime now}) {
    if (a.complaint != null || a.rated || r.rating.submitted || a.ratingClosed) return true;
    final deadline = r.rating.deadlineAt;
    if (r.rating.available && deadline != null && !deadline.isAfter(now)) return true;
    return mine && r.rating.isOpen;
  }

  @override
  ConsumerState<UrgentRatingPanel> createState() => _UrgentRatingPanelState();
}

class _UrgentRatingPanelState extends ConsumerState<UrgentRatingPanel> {
  final _comment = TextEditingController();
  final _complaint = TextEditingController();
  int _stars = 0;
  String _error = '';
  String _commentError = '';
  String _complaintError = '';

  @override
  void dispose() {
    _comment.dispose();
    _complaint.dispose();
    super.dispose();
  }

  String _word(AppLocalizations l, int n) => switch (n) {
    1 => l.urgentRateW1,
    2 => l.urgentRateW2,
    3 => l.urgentRateW3,
    4 => l.urgentRateW4,
    _ => l.urgentRateW5,
  };

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final r = widget.request;
    setState(() {
      _error = '';
      _commentError = '';
      _complaintError = '';
    });
    try {
      await ref
          .read(urgentActionsProvider(r.id).notifier)
          .rate(
            r,
            stars: _stars,
            comment: _comment.text,
            complaint: _stars <= UrgentRatingPanel.complaintMaxStars ? _complaint.text : '',
          );
    } catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, lang);
      setState(() {
        _commentError = fields['comment'] ?? '';
        _complaintError = fields['complaint'] ?? '';
        _error = e is ApiError && e.isAborted
            ? ''
            : errorText(context, e, codes: {'rating_window_closed': l.urgentRateClosedTitle});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final actions = ref.watch(urgentActionsProvider(r.id));
    final deadline = r.rating.deadlineAt;
    final open = r.rating.isOpen && !actions.rated && !actions.ratingClosed && actions.complaint == null;
    // Forma ochiq — qolgan vaqt har soniyada, muddat o'tishi bilan panel o'zi
    // "yopildi"ga o'tadi; boshqa holatda soat yurmaydi (daraxt o'sha — maydonlar joyida).
    return AppCard(
      child: UrgentClock(
        until: open && deadline != null ? deadline : _never,
        builder: (context, now) => _content(context, actions, now),
      ),
    );
  }

  /// O'tib ketgan payt: soat yurmaydi.
  static final _never = DateTime.utc(2000);

  Widget _content(BuildContext context, UrgentActionsState actions, DateTime now) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = widget.request;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final title = theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700);
    final deadline = r.rating.deadlineAt;
    final timedOut = deadline != null && !deadline.isAfter(now);

    final complaint = actions.complaint;
    final given = actions.givenStars > 0 ? actions.givenStars : r.rating.value;
    if (complaint != null || actions.rated || r.rating.submitted) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FitText(complaint != null ? l.urgentComplaintSent : l.urgentRateThanks, style: title),
          if (given > 0) ...[
            const SizedBox(height: 8),
            _GivenStars(value: given),
            const SizedBox(height: 4),
            FitText(l.urgentRateGiven(given), style: muted),
          ],
          if (complaint != null && complaint.workId.isNotEmpty) ...[
            const SizedBox(height: 4),
            FitText(complaint.workId, style: muted),
          ],
        ],
      );
    }
    if (actions.ratingClosed || (r.rating.available && timedOut && actions.idle)) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: AppIcons.timerOff, size: 36, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(l.urgentRateClosedTitle, style: title),
                const SizedBox(height: 2),
                FitText(l.urgentRateClosedText, style: muted),
              ],
            ),
          ),
        ],
      );
    }
    return _form(context, actions, now);
  }

  Widget _form(BuildContext context, UrgentActionsState actions, DateTime now) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = widget.request;
    final reduce = reduceMotionOf(context);
    final busy = actions.busy == UrgentBusy.rate;
    final low = _stars > 0 && _stars <= UrgentRatingPanel.complaintMaxStars;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final deadline = r.rating.deadlineAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconTile(icon: AppIcons.star, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(l.urgentRateTitle, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  FitText(l.urgentRateLead, style: muted),
                ],
              ),
            ),
          ],
        ),
        if (deadline != null) ...[
          const SizedBox(height: 10),
          StateBar(
            icon: AppIcons.timer,
            title: l.urgentRateLeft(formatCountdown(UrgentCaseCard.rateLeftAt(r, now).inSeconds)),
          ),
        ],
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var n = 1; n <= 5; n++)
              AnimatedScale(
                scale: n <= _stars ? 1.08 : 1,
                duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: IconButton(
                  tooltip: l.urgentRateStar(n),
                  iconSize: 34,
                  isSelected: n <= _stars,
                  onPressed: busy ? null : () => setState(() => _stars = n),
                  icon: Icon(
                    n <= _stars ? AppIcons.starFill : AppIcons.star,
                    color: n <= _stars ? AppColors.rating(cs) : cs.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        MotionSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          child: _stars == 0
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: FitText(
                    _word(l, _stars),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge!.copyWith(color: cs.primary),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        AppTextField(
          controller: _comment,
          label: l.ordersRatingCommentLabel,
          hint: l.urgentRateCommentHint,
          helperText: l.ordersOptional,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          enabled: !busy,
          textCapitalization: TextCapitalization.sentences,
          errorText: _commentError.isEmpty ? null : _commentError,
        ),
        // Past baho: shikoyat (backend sifat bo'limiga ochadi) — sarlavha va izoh maydondan tashqarida (o'raladi).
        MotionSize(
          duration: const Duration(milliseconds: 240),
          child: low
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FitText(
                        l.urgentRateLowTitle,
                        style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _complaint,
                        hint: l.urgentRateLowPh,
                        minLines: 2,
                        maxLines: 5,
                        maxLength: 2000,
                        enabled: !busy,
                        textCapitalization: TextCapitalization.sentences,
                        errorText: _complaintError.isEmpty ? null : _complaintError,
                      ),
                      const SizedBox(height: 4),
                      FitText(l.urgentRateLowHint, style: muted),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ],
        const SizedBox(height: 12),
        WideButton(
          label: busy ? l.ordersRatingSending : l.urgentRateSubmit,
          icon: AppIcons.send,
          busy: busy,
          onPressed: _stars > 0 && actions.idle ? _send : null,
        ),
      ],
    );
  }
}

/// Qo'yilgan baho: oltin yulduzlar (tanlanmagani kulrang).
class _GivenStars extends StatelessWidget {
  const _GivenStars({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var n = 1; n <= 5; n++) ...[
          Icon(
            n <= value ? AppIcons.starFill : AppIcons.star,
            size: 22,
            color: n <= value ? AppColors.rating(cs) : cs.onSurfaceVariant,
          ),
          if (n < 5) const SizedBox(width: 4),
        ],
      ],
    );
  }
}
