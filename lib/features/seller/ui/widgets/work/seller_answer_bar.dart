import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/decline_reasons.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// Pastki yopishgan panel (buyurtma va taklif sahifalari): sahifa rangidagi
/// fon, yengil soya, xavfsiz hudud; ichida bitta asosiy amal (yoki
/// [Rad etish] [Qabul qilish]) va (bo'lsa) tugma nega nofaolligi — [note].
class SellerBottomPanel extends StatelessWidget {
  const SellerBottomPanel({super.key, required this.child, this.note = '', this.leading});

  final Widget child;

  /// Chapda (2026-11-28, egasi namunasi): dumaloq qo'ng'iroq tugmasi; null — yo'q.
  final Widget? leading;

  /// Tugma ustidagi qisqa izoh (masalan, "2 ta majburiy band qoldi").
  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        border: dark ? Border(top: BorderSide(color: cs.outlineVariant)) : null,
        boxShadow: dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (note.isNotEmpty) ...[
                Text(
                  note,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
              ],
              if (leading case final lead?)
                Row(
                  children: [
                    lead,
                    const SizedBox(width: 12),
                    Expanded(child: child),
                  ],
                )
              else
                child,
            ],
          ),
        ),
      ),
    );
  }
}

/// [Rad etish] [Qabul qilish] — BITTA javob paneli: bosh sahifadagi va
/// "Yangi" ro'yxatidagi qaror kartasi (`DecisionCard`), buyurtma va taklif
/// sahifalarining pastki paneli. Joy bo'lsa yonma-yon (teng), tor joyda yoki
/// katta matnda ustma-ust — asosiysi tepada. Javob ketayotganda ikkalasi
/// nofaol.
///
/// Javob umumiy [answerProvider] orqali (409 — boshqasi oldi, muddat —
/// operator, 403 — sabab): qabul — pastki oynada tasdiq, rad — sabablar
/// oynasi ("Boshqa" — izoh majburiy). Natija [onAnswered] ga beriladi.
/// [offer] — taklif: javob takliflar ro'yxati orqali (`offersProvider` —
/// javob berilgan taklif yangilangach ham ro'yxatda natijasi bilan qoladi).
/// [deadline] — kartadagi javob muddati (natija shu muddatga bog'lanadi:
/// buyurtma keyin yangi muddat bilan qaytsa, eski natija qo'llanmaydi).
class SellerAnswerButtons extends ConsumerWidget {
  const SellerAnswerButtons({
    super.key,
    required this.orderId,
    required this.onAnswered,
    this.offer = false,
    this.deadline,
    this.height,
  });

  final String orderId;
  final void Function(AnswerOutcome outcome) onAnswered;
  final bool offer;
  final DateTime? deadline;

  /// Tugmalar balandligi (null — [WideButton] standarti).
  final double? height;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final busy = ref.watch(answerProvider.select((s) => s.isBusy(orderId)));
    final yes = WideButton(
      label: l.sellerWorkAccept,
      busy: busy,
      height: height,
      onPressed: busy ? null : () => unawaited(_accept(context)),
    );
    final no = WideButton(
      label: l.sellerWorkDecline,
      kind: WideButtonKind.secondary,
      height: height,
      onPressed: busy ? null : () => unawaited(_decline(context, ref)),
    );
    return LayoutBuilder(
      builder: (context, c) {
        final half = (c.maxWidth - _gap) / 2;
        // Javob ketayotganda ham joylashuv o'zgarmaydi (aylana sig'masa — WideButton uni o'zi tashlaydi).
        final side = _fits(context, l.sellerWorkDecline, half) && _fits(context, l.sellerWorkAccept, half);
        if (!side) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [yes, const SizedBox(height: 8), no]);
        }
        return Row(
          children: [
            Expanded(child: no),
            const SizedBox(width: _gap),
            Expanded(child: yes),
          ],
        );
      },
    );
  }

  /// [label] tugmada ([WideButton] ichki chetlari va belgi joyi bilan) [width] ga bir qatorda sig'adimi.
  static bool _fits(BuildContext context, String label, double width) {
    final theme = Theme.of(context);
    final style =
        theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ?? theme.textTheme.labelLarge;
    final p = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w + 40 <= width;
  }

  Future<void> _accept(BuildContext context) async {
    // Tasdiq oynasi (matn yo'q) — sudrab yopiladi; so'rov ketayotganda oyna o'zi ushlaydi.
    final outcome = await showActionSheet<AnswerOutcome>(
      context,
      builder: (_) => SellerAcceptSheet(orderId: orderId, offer: offer, deadline: deadline),
    );
    if (outcome != null && context.mounted) onAnswered(outcome);
  }

  Future<void> _decline(BuildContext context, WidgetRef ref) async {
    final outcome = await showDeclineSheet(context, ref, orderId, offer: offer, deadline: deadline);
    if (outcome == null || !context.mounted) return;
    // Javob ketdi — yengil tebranish (2026-11-28 UI/UX audit: muhim amal sezilsin).
    unawaited(HapticFeedback.lightImpact());
    onAnswered(outcome);
  }
}

/// Rad etish sabablari oynasi (yagona — qaror kartasi, buyurtma va taklif
/// sahifalari): tayyor sabablar (standart — "Bandman"), "Boshqa" uchun izoh
/// majburiy ("Izoh (majburiy)"), boshqalarida ixtiyoriy; 422 maydon xatolari
/// oynada. Natija qaytadi (oyna yopilsa — null). [offer] — taklif (javob
/// `offersProvider` orqali). Izoh ixtiyoriy — oyna sudrab yopiladi (so'rov
/// ketayotganda — yo'q).
///
/// Buyurtma qaytarib olinsa (2026-11-21, `assignment_revoked` —
/// [AnswerState.isRevoked]) oyna o'zi yopiladi va natija — null (javob
/// yuborilmagan; so'rov ketayotgan bo'lsa — u tugagach).
Future<AnswerOutcome?> showDeclineSheet(
  BuildContext context,
  WidgetRef ref,
  String orderId, {
  bool offer = false,
  DateTime? deadline,
}) async {
  final l = AppLocalizations.of(context);
  final answers = ref.read(answerProvider.notifier);
  final offers = offer ? ref.read(offersProvider.notifier) : null;
  AnswerOutcome? outcome;
  // `showReasonSheet` ning o'zi (o'sha oyna), ustida qaytarib olishni kuzatuvchi.
  await showActionSheet<bool>(
    context,
    builder: (_) => RevokedSheetGuard(
      orderId: orderId,
      deadline: deadline,
      child: ReasonSheet(
        // Rad etish — ogohlantirish (kelishuv emas): mijozning bekor qilish oynasidagidek.
        icon: AppIcons.duoWarning,
        title: l.sellerKitDeclineTitle,
        lead: l.sellerWorkDeclineLead,
        choices: [
          for (final code in DeclineReasons.codes)
            ReasonChoice(
              value: code,
              label: WorkLabels.declineReason(l, code),
              note: DeclineReasons.needsNote(code) ? ReasonNote.required : ReasonNote.optional,
            ),
        ],
        initialChoice: DeclineReasons.initial,
        label: l.sellerWorkDeclineNote,
        requiredLabel: l.sellerWorkDeclineNoteRequired,
        hint: l.sellerWorkDeclineNotePh,
        requiredText: l.sellerKitDeclineNoteNeeded,
        confirmLabel: l.sellerWorkDecline,
        busyLabel: l.sellerWorkDecline,
        keepLabel: l.commonBack,
        dragGuard: true,
        errorCodes: workErrorCodes(l),
        choiceErrorKeys: const ['reason_code'],
        textErrorKeys: const ['note', 'reason_text', 'reason'],
        submit: (code, note) async {
          if (offers != null) {
            await offers.decline(orderId, reasonCode: code, note: note);
            outcome = ref.read(answerProvider).outcomeOf(orderId) ?? AnswerOutcome.declined;
          } else {
            outcome = await answers.decline(orderId, reasonCode: code, note: note, deadline: deadline);
          }
        },
      ),
    ),
  );
  return outcome;
}

/// Javob oynasini (rad etish sabablari, qabul tasdig'i) buyurtma qaytarib
/// olinganda ([AnswerState.isRevoked]) yopadi — javob so'rovi ketmayotgan
/// bo'lsa darhol, ketayotgan bo'lsa u tugagach (oyna o'zi natija bilan
/// yopiladi). Taklif va hujjat so'rovlariga tegishli emas (`assignment_revoked`
/// faqat marketplace biriktirishida keladi).
class RevokedSheetGuard extends ConsumerStatefulWidget {
  const RevokedSheetGuard({super.key, required this.orderId, required this.child, this.deadline});

  final String orderId;
  final DateTime? deadline;
  final Widget child;

  @override
  ConsumerState<RevokedSheetGuard> createState() => _RevokedSheetGuardState();
}

/// Shu oynaning o'zini keyingi kadrda yopadi (qurish paytida emas). Oyna
/// allaqachon yopilayotgan bo'lsa (foydalanuvchi yopdi yoki sudradi) — hech
/// narsa: ostidagi sahifa yopilib ketmasin. Ustida boshqa oyna bo'lsa — faqat
/// shu oyna olib tashlanadi.
void _closeOwnSheet(BuildContext context) {
  final route = ModalRoute.of(context);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final nav = route?.navigator;
    if (route == null || nav == null || !route.isActive) return;
    if (route.isCurrent) {
      nav.pop();
    } else {
      nav.removeRoute(route);
    }
  });
}

class _RevokedSheetGuardState extends ConsumerState<RevokedSheetGuard> {
  bool _closed = false;

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    _closeOwnSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final gone = ref.watch(
      answerProvider.select((s) => s.isRevoked(widget.orderId, deadline: widget.deadline) && !s.isBusy(widget.orderId)),
    );
    if (gone) _close();
    return widget.child;
  }
}

/// Qabul qilishni tasdiqlash oynasi: so'rov shu oynada ketadi (shu paytda
/// yopib ham, sudrab ham bo'lmaydi), xato oynada ko'rsatiladi; natija bilan yopiladi.
class SellerAcceptSheet extends ConsumerStatefulWidget {
  const SellerAcceptSheet({super.key, required this.orderId, this.offer = false, this.deadline});

  final String orderId;

  /// Taklif: javob `offersProvider` orqali.
  final bool offer;

  /// Kartadagi javob muddati.
  final DateTime? deadline;

  @override
  ConsumerState<SellerAcceptSheet> createState() => _SellerAcceptSheetState();
}

class _SellerAcceptSheetState extends ConsumerState<SellerAcceptSheet> {
  bool _busy = false;
  String _error = '';
  bool _revokedClosing = false;

  /// Qaytarib olingan buyurtma: oyna natijasiz yopiladi (keyingi kadrda).
  void _closeRevoked() {
    if (_revokedClosing) return;
    _revokedClosing = true;
    _closeOwnSheet(context);
  }

  Future<void> _go() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final AnswerOutcome outcome;
      if (widget.offer) {
        await ref.read(offersProvider.notifier).accept(widget.orderId);
        outcome = ref.read(answerProvider).outcomeOf(widget.orderId) ?? AnswerOutcome.accepted;
      } else {
        outcome = await ref.read(answerProvider.notifier).accept(widget.orderId, deadline: widget.deadline);
      }
      // Buyurtma qabul qilindi — tasdiq tebranishi (2026-11-28 UI/UX audit).
      if (outcome == AnswerOutcome.accepted) unawaited(HapticFeedback.mediumImpact());
      if (mounted) Navigator.of(context).pop(outcome);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is ApiError && e.isAborted ? '' : errorText(context, e, codes: workErrorCodes(l));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Buyurtma qaytarib olindi — so'rov ketmayotgan bo'lsa oyna yopiladi.
    if (!widget.offer) {
      final gone = ref.watch(
        answerProvider.select((s) => s.isRevoked(widget.orderId, deadline: widget.deadline) && !_busy),
      );
      if (gone) _closeRevoked();
    }
    return ActionSheet(
      icon: AppIcons.duoHandshake,
      title: l.sellerWorkAcceptConfirmTitle,
      lead: l.sellerWorkAcceptConfirmText,
      busy: _busy,
      canPop: !_busy,
      error: _error,
      confirmLabel: l.sellerWorkAcceptConfirmYes,
      onConfirm: _go,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
    );
  }
}
