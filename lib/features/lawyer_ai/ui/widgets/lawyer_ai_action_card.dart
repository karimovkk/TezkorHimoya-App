import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_labels.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_text.dart';

/// Javobdagi taklif (2026-11-23, web `CopilotAnswer.tsx` — `ActionCard`):
/// nomi va turi, "Bog'liq: …", matni (uzun bo'lsa — yumshoq so'nib, "To'liq
/// ko'rish") va pastda holatiga qarab bitta amal:
///
/// - saqlab bo'lmaydigan amal — "Bu amalni AI bajarmaydi…" (va sahifasi
///   bo'lsa "Ochish");
/// - "Qoralama sifatida saqlash" → pastki oynada tasdiq ("Hech narsa
///   yuborilmaydi, to'lanmaydi yoki bajarilmaydi") → [onSave] (so'rov faqat
///   shundan keyin);
/// - saqlanmoqda; saqlandi — "Qoralamalarni ko'rish"; backend yana tasdiq
///   so'radi — "Tasdiqlash"; bajarilmadi — izoh; xato — sababi va qayta.
///
/// Ranglar: ko'k (amal), to'q, kulrang; qizil — faqat xato.
class LawyerAiActionCard extends StatefulWidget {
  const LawyerAiActionCard({
    super.key,
    required this.action,
    required this.save,
    required this.related,
    required this.openRoute,
    required this.onSave,
    required this.onDrafts,
  });

  final LawyerAiAction action;

  /// Saqlash holati (null — hali bosilmagan).
  final LawyerAiSave? save;

  /// "Bog'liq: …" uchun ish nomi ('' — ko'rsatilmaydi).
  final String related;

  /// Bajarilmaydigan amal sahifasi (ilova ocha oladigan; '' — yo'q).
  final String openRoute;

  /// Tasdiqlangandan keyin saqlash.
  final VoidCallback? onSave;
  final VoidCallback onDrafts;

  /// Shundan uzun matn yig'ilgan holda ko'rsatiladi (web `long`).
  static const longText = 260;

  @override
  State<LawyerAiActionCard> createState() => _LawyerAiActionCardState();
}

class _LawyerAiActionCardState extends State<LawyerAiActionCard> {
  bool _more = false;

  /// Tasdiq oynasi — saqlash faqat "Tasdiqlash"dan keyin.
  Future<void> _confirm() async {
    final l = AppLocalizations.of(context);
    final ok = await showActionSheet<bool>(
      context,
      builder: (ctx) => ActionSheet(
        icon: AppIcons.duoDocument,
        title: l.lawyerAiActionConfirmTitle,
        lead: l.lawyerAiActionConfirmText,
        confirmLabel: l.lawyerAiActionConfirm,
        onConfirm: () => Navigator.of(ctx).pop(true),
        cancelLabel: l.commonCancel,
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );
    if (ok == true && mounted) widget.onSave?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final a = widget.action;
    final typeLabel = LawyerAiLabels.actionType(l, a.type);
    final title = a.title.isNotEmpty ? serverText(context, a.title) : typeLabel;
    final long = a.content.length > LawyerAiActionCard.longText;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(LawyerAiLabels.actionIcon(a.type), size: 19, color: cs.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(title, minScale: 0.6, style: theme.textTheme.titleSmall!.copyWith(height: 1.3)),
                      if (title != typeLabel)
                        FitText(
                          typeLabel,
                          minScale: 0.6,
                          style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (widget.related.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(AppIcons.link, size: 14, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FitText(
                      l.lawyerAiActionRelated(widget.related),
                      minScale: 0.6,
                      style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ],
            if (a.content.isNotEmpty) ...[
              const SizedBox(height: 10),
              LawyerAiFoldedText(text: a.content, folded: long && !_more),
              if (long)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: () => setState(() => _more = !_more),
                    child: Text(_more ? l.lawyerAiShowLess : l.lawyerAiShowAll),
                  ),
                ),
            ],
            const SizedBox(height: 6),
            _footer(context),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Widget _footer(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = widget.action;
    final save = widget.save;
    final open = widget.openRoute.isEmpty
        ? null
        : _Action(label: l.commonOpen, icon: AppIcons.arrowUpRight, chevron: false, onPressed: _openPage);
    if (!a.saveable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Note(icon: AppIcons.info, text: l.lawyerAiActionManual),
          if (open != null) ...[const SizedBox(height: 8), open],
        ],
      );
    }
    switch (save?.state) {
      case LawyerAiSaveState.saving:
        return _Action(label: l.lawyerAiActionSaving, busy: true, onPressed: null);
      case LawyerAiSaveState.saved:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Note(icon: AppIcons.check, text: l.lawyerAiActionSaved, strong: true),
            const SizedBox(height: 8),
            _Action(label: l.lawyerAiActionViewDrafts, icon: AppIcons.folder, onPressed: widget.onDrafts),
          ],
        );
      case LawyerAiSaveState.notExecuted:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Note(
              icon: AppIcons.warning,
              text: save!.message.isNotEmpty ? serverText(context, save.message) : l.lawyerAiActionNotExecuted,
            ),
            if (open != null) ...[const SizedBox(height: 8), open],
          ],
        );
      case LawyerAiSaveState.confirmationRequired:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Note(icon: AppIcons.info, text: l.lawyerAiActionConfirmRequired),
            const SizedBox(height: 8),
            _Action(
              label: l.lawyerAiActionConfirm,
              icon: AppIcons.check,
              chevron: false,
              onPressed: widget.onSave == null ? null : _confirm,
            ),
          ],
        );
      case LawyerAiSaveState.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Note(icon: AppIcons.warning, text: _errorText(l, save!.failure), danger: true),
            const SizedBox(height: 8),
            _saveButton(l),
          ],
        );
      case null:
        return _saveButton(l);
    }
  }

  Widget _saveButton(AppLocalizations l) => _Action(
    label: l.lawyerAiActionSave,
    icon: AppIcons.saved,
    chevron: false,
    onPressed: widget.onSave == null ? null : _confirm,
  );

  void _openPage() => openRoute(context, widget.openRoute);

  static String _errorText(AppLocalizations l, LawyerAiFailure? f) => switch (f?.kind) {
    LawyerAiFailureKind.offline => l.commonOffline,
    LawyerAiFailureKind.timeout => l.lawyerAiErrTimeout,
    LawyerAiFailureKind.rate => l.lawyerAiErrRate,
    LawyerAiFailureKind.notFound => l.lawyerAiErrNotFound,
    LawyerAiFailureKind.content => l.lawyerAiErrContent,
    LawyerAiFailureKind.notEnabled => l.commonFeatureUnavailable,
    LawyerAiFailureKind.role => l.lawyerAiUnavailableText,
    LawyerAiFailureKind.mode => l.lawyerAiErrMode,
    _ => l.lawyerAiActionError,
  };
}

/// TH AI matni (javob taklifi, saqlangan qoralama): yig'ilgan holda [lines]
/// qator va pastga qarab so'nadi ("…" yo'q); ochilganda — to'liq. Harakat —
/// silliq o'lcham ("Harakatni kamaytirish"da — darhol).
class LawyerAiFoldedText extends StatelessWidget {
  const LawyerAiFoldedText({super.key, required this.text, required this.folded, this.lines = 6});

  final String text;
  final bool folded;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final body = LawyerAiText(text);
    final line = MediaQuery.textScalerOf(context).scale(15) * 1.5;
    final child = !folded
        ? body
        : ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black, Colors.black, Colors.transparent],
              stops: [0, 0.6, 1],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: line * lines),
              child: ClipRect(
                child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: body),
              ),
            ),
          );
    // "Harakatni kamaytirish"da — darhol ([MotionSize]).
    return MotionSize(child: child);
  }
}

/// Holat izohi: belgi va matn (kulrang; [strong] — ko'k va qalin; [danger] — qizil).
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.strong = false, this.danger = false});

  final IconData icon;
  final String text;
  final bool strong;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = danger ? cs.error : (strong ? cs.primary : cs.onSurfaceVariant);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FitText(
            text,
            minScale: 0.6,
            style: theme.textTheme.bodySmall!.copyWith(
              color: color,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

/// Karta ichidagi och amal (`InlineAction` ko'rinishida): och ko'k fon, ko'k
/// qalin nom (tor ekranda katta matnda uzun so'z bo'linmaydi — shrift biroz
/// kichrayadi), belgi yoki aylana, ixtiyoriy "›". Bosiladigan joy 48 pt.
class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onPressed, this.icon, this.chevron = true, this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool chevron;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = onPressed != null && !busy;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final fg = enabled || busy ? blue : cs.onSurfaceVariant;
    final bg = !enabled && !busy
        ? cs.onSurface.withValues(alpha: 0.06)
        : (dark ? cs.primaryContainer.withValues(alpha: 0.5) : cs.primary.withValues(alpha: 0.09));
    final arrow = chevron && !busy;
    final lead = busy
        ? SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        : (icon == null ? null : Icon(icon, size: 18, color: fg));
    final button = Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(14, 10, arrow ? 10 : 14, 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lead != null) ...[lead, const SizedBox(width: 8)],
                  Flexible(
                    child: FitText(
                      label,
                      minScale: 0.6,
                      style: theme.textTheme.labelLarge!.copyWith(color: fg, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (arrow) ...[const SizedBox(width: 4), Icon(AppIcons.chevronRight, size: 16, color: fg)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      heightFactor: 1,
      child: enabled ? PressScale(child: button) : button,
    );
  }
}
