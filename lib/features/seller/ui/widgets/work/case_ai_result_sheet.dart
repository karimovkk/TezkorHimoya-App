import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

/// AI vositasi natijasi oynasi (2026-11-23, web `CaseAiTools` — natija
/// maydoni): sarlavhada vosita nomi, "AI tayyorlagan" belgisi, tahrirlanadigan
/// matn, "Nusxa olish" va "Ulashish", ixtiyoriy "Yangidan tayyorlash"
/// ([onRegenerate]), pastda "Tasdiqlash" (telefonda saqlanadi — [onApprove])
/// va "Yopish". Matn maydoni bor — sudrab yopilmaydi; saqlash xatosi
/// oynaning o'zida.
///
/// Natija: `true` — tasdiqlandi, `false`/null — yopildi, [regenerate] —
/// "Yangidan tayyorlash" bosildi.
Future<Object?> showCaseAiResultSheet(
  BuildContext context, {
  required String title,
  required String text,
  required Future<void> Function(String text) onApprove,
  bool canRegenerate = false,
}) => showActionSheet<Object>(
  context,
  enableDrag: false,
  builder: (_) => _ResultSheet(title: title, text: text, onApprove: onApprove, canRegenerate: canRegenerate),
);

/// "Yangidan tayyorlash" bosildi ([showCaseAiResultSheet] natijasi).
const regenerate = #regenerate;

class _ResultSheet extends StatefulWidget {
  const _ResultSheet({required this.title, required this.text, required this.onApprove, required this.canRegenerate});

  final String title;
  final String text;
  final Future<void> Function(String text) onApprove;
  final bool canRegenerate;

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet> {
  late final _text = TextEditingController(text: widget.text);
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.onApprove(_text.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      // Himoyalangan xotira xatosi — xom matn ko'rsatilmaydi.
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l.aiWorkCaseSaveError;
      });
    }
  }

  Future<void> _copy() async {
    final l = AppLocalizations.of(context);
    await HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: _text.text));
    if (mounted) showSnack(context, l.commonCopied);
  }

  Future<void> _share(BuildContext anchor) async {
    final l = AppLocalizations.of(anchor);
    final box = anchor.findRenderObject();
    final origin = box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    if (AppLockTrip.blocking) return;
    AppLockTrip.expectReturn();
    try {
      await SharePlus.instance.share(ShareParams(text: _text.text, subject: widget.title, sharePositionOrigin: origin));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: _text.text));
      if (anchor.mounted) showSnack(anchor, l.commonCopied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final empty = widget.text.trim().isEmpty;
    return ActionSheet(
      icon: AppIcons.duoAi,
      title: widget.title,
      lead: empty ? l.aiWorkCaseEmptyResult : l.aiWorkCaseEditHint,
      canPop: !_busy,
      busy: _busy,
      error: _error,
      confirmLabel: l.aiWorkCaseApprove,
      onConfirm: empty ? null : _approve,
      cancelLabel: l.commonClose,
      onCancel: () => Navigator.of(context).pop(false),
      children: [
        Row(
          children: [
            Icon(AppIcons.aiFill, size: 14, color: cs.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l.aiWorkAiMade,
                style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AppTextField(
          controller: _text,
          enabled: !_busy,
          minLines: 8,
          maxLines: 14,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _busy ? null : _copy,
              icon: const Icon(AppIcons.copy, size: 18),
              label: Text(l.commonCopy),
            ),
            Builder(
              builder: (anchor) => TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _busy ? null : () => _share(anchor),
                icon: const Icon(AppIcons.share, size: 18),
                label: Text(l.aiWorkShare),
              ),
            ),
            if (widget.canRegenerate)
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _busy ? null : () => Navigator.of(context).pop(regenerate),
                icon: const Icon(AppIcons.refresh, size: 18),
                label: Text(l.aiWorkCaseRegenerate),
              ),
          ],
        ),
      ],
    );
  }
}

/// Natija matni ilova yozuvida (kirill / yangi lotin) — tahrirlash uchun.
String caseAiDisplayText(BuildContext context, String text) => serverText(context, text);
