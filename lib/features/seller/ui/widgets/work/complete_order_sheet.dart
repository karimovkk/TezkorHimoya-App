import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/blocking_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_file_ref.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/checklist_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_checklist_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/pick_work_files.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_icons.dart';

/// Yakunlash oynasini ochadi (pastki oyna — ilova uslubi, [ActionSheet]).
/// [onRefused] — server yakunlashga ruxsat bermadi (403): kirish tugmasi
/// yashiriladi. Sudrab yopilmaydi, fayllar yuklanayotganda fon yoki "orqaga"
/// bilan ham yopilmaydi — ish yarim qolmasin.
/// Natija `true` — buyurtma yakunlandi (topshirildi).
Future<bool?> showCompleteOrderSheet(BuildContext context, SellerOrder order, {VoidCallback? onRefused}) =>
    showActionSheet<bool>(
      context,
      enableDrag: false,
      builder: (_) => CompleteOrderSheet(order: order, onRefused: onRefused),
    );

/// Ishni natija bilan yakunlash: natija matni (4000 belgigacha) va/yoki
/// fayllar (5 tagacha, har biri 20 MB gacha, buyurtma chatiga yuklanadi).
/// Majburiy nazorat bandlari bajarilmagan bo'lsa ular ko'rsatiladi (server
/// `required_checklist_incomplete` bersa — aynan u sanagan bandlar).
///
/// Web: `components/marketplace/CompleteOrderDialog.tsx`.
class CompleteOrderSheet extends ConsumerStatefulWidget {
  const CompleteOrderSheet({super.key, required this.order, this.onRefused});

  final SellerOrder order;
  final VoidCallback? onRefused;

  static const textMax = 4000;
  static const filesMax = 5;
  static const fileMb = 20;

  @override
  ConsumerState<CompleteOrderSheet> createState() => _CompleteOrderSheetState();
}

/// Tanlangan fayl va uning yuklanish holati.
class _Attachment {
  _Attachment(this.file);

  final WorkUpload file;
  WorkFileRef? uploaded;
  bool uploading = false;
  bool failed = false;
}

class _CompleteOrderSheetState extends ConsumerState<CompleteOrderSheet> {
  final _text = TextEditingController();
  final List<_Attachment> _files = [];
  bool _busy = false;
  bool _refused = false;
  String? _error;
  String? _textError;
  List<BlockingItem>? _blocked;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final l = AppLocalizations.of(context);
    final picked = await pickWorkFiles();
    if (!mounted || picked.isEmpty) return;
    var tooBig = false;
    setState(() {
      for (final f in picked) {
        if (_files.length >= CompleteOrderSheet.filesMax) break;
        if (f.size > CompleteOrderSheet.fileMb * 1024 * 1024) {
          tooBig = true;
          continue;
        }
        _files.add(_Attachment(f));
      }
      _error = tooBig ? l.sellerWorkTooBig(CompleteOrderSheet.fileMb) : null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    if (_text.text.trim().isEmpty && _files.isEmpty) {
      setState(() => _error = l.sellerWorkCompleteRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _textError = null;
      _blocked = null;
    });
    final notifier = ref.read(sellerOrderProvider(widget.order.id).notifier);
    try {
      final refs = <WorkFileRef>[];
      for (final a in _files) {
        if (a.uploaded != null) {
          refs.add(a.uploaded!);
          continue;
        }
        // Oyna yopilgan (masalan, sahifa olib tashlangan) — qolgani to'xtaydi.
        if (!mounted) return;
        setState(() {
          a.uploading = true;
          a.failed = false;
        });
        try {
          a.uploaded = await notifier.uploadResultFile(a.file, l.sellerWorkCompleteCaption);
          refs.add(a.uploaded!);
        } catch (_) {
          a.failed = true;
          rethrow;
        } finally {
          if (mounted) setState(() => a.uploading = false);
        }
      }
      if (!mounted) return;
      await notifier.complete(text: _text.text, files: refs);
      if (!mounted) return;
      // Muvaffaqiyat oynasini buyurtma sahifasi ochadi (2026-11-28, 15-band).
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final blocked = BlockingItem.fromError(e);
      final fields = fieldErrorsOf(e, Localizations.localeOf(context).languageCode);
      setState(() {
        if (blocked != null) {
          _blocked = blocked;
        } else if (fields['result_text'] != null) {
          _textError = fields['result_text'];
        } else {
          final msg = errorText(context, e, codes: workErrorCodes(l));
          _error = msg.isNotEmpty ? msg : l.sellerWorkCompleteError;
        }
      });
      if (e is ApiError && e.isForbidden) {
        setState(() => _refused = true);
        widget.onRefused?.call();
      }
      if (e is ApiError && e.isConflict) await notifier.refresh().catchError((_) {});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final canAttach = widget.order.roomId.isNotEmpty;
    final pending = checklistBlockers(ref.watch(orderChecklistProvider(widget.order.id)).value);
    final blocked = _blocked;
    final blockerTitles = blocked != null
        ? [
            for (var i = 0; i < blocked.length; i++)
              blocked[i].title.isNotEmpty
                  ? serverText(context, blocked[i].title)
                  : l.sellerWorkCompleteBlockedItem(i + 1),
          ]
        : [for (final it in pending) serverText(context, it.title)];
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    return ActionSheet(
      icon: AppIcons.duoSealCheck,
      title: l.sellerWorkCompleteTitle,
      lead: l.sellerWorkCompleteLead,
      busy: _busy,
      canPop: !_busy,
      error: _error ?? '',
      confirmLabel: l.sellerWorkCompleteConfirm,
      onConfirm: _refused ? null : _submit,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        if (pending.isNotEmpty || blocked != null) ...[
          StateBar(
            icon: AppIcons.checklist,
            title: l.sellerWorkCompletePendingTitle,
            text: l.sellerWorkCompletePendingCount(
              blocked != null && blocked.isNotEmpty ? blocked.length : pending.length,
            ),
          ),
          // Bajarilmagan band — oddiy ro'yxat nuqtasi (bosiladigan radio tugmaga o'xshamasin);
          // nuqta matn bilan bir qatorda va u bilan birga kattalashadi.
          for (final t in blockerTitles)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 0, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      '•',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t, style: theme.textTheme.bodySmall)),
                ],
              ),
            ),
          const SizedBox(height: 16),
        ],
        AppTextField(
          controller: _text,
          enabled: !_busy,
          minLines: 4,
          maxLines: 8,
          maxLength: CompleteOrderSheet.textMax,
          label: l.sellerWorkCompleteTextLabel,
          hint: l.sellerWorkCompleteTextPh,
          errorText: _textError,
        ),
        const SizedBox(height: 6),
        Text(l.sellerWorkCompleteFilesLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        for (final a in _files) _FileLine(attachment: a, busy: _busy, onRemove: () => setState(() => _files.remove(a))),
        InlineAction(
          label: l.commonAttachFile,
          icon: AppIcons.attach,
          chevron: false,
          onPressed: !canAttach || _busy || _files.length >= CompleteOrderSheet.filesMax ? null : _pick,
        ),
        const SizedBox(height: 6),
        Text(
          canAttach
              ? l.sellerWorkCompleteFilesHint(CompleteOrderSheet.filesMax, CompleteOrderSheet.fileMb)
              : l.sellerWorkCompleteNoRoom,
          style: muted,
        ),
      ],
    );
  }
}

/// Tanlangan fayl: holat belgisi (yuklanmoqda — aylana, yuklandi — ko'k ✓,
/// xato — qizil), to'liq nom va "olib tashlash" (yuklanmagan bo'lsa).
class _FileLine extends StatelessWidget {
  const _FileLine({required this.attachment, required this.busy, required this.onRemove});

  final _Attachment attachment;
  final bool busy;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final a = attachment;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: a.failed ? Border.all(color: cs.error.withValues(alpha: 0.6)) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 24,
                child: AnimatedSwitcher(
                  duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                  child: a.uploading
                      ? const Padding(
                          key: ValueKey('up'),
                          padding: EdgeInsets.all(3),
                          child: CircularProgressIndicator(strokeWidth: 2, strokeCap: StrokeCap.round),
                        )
                      : Icon(
                          a.uploaded != null
                              ? AppIcons.successFill
                              : a.failed
                              ? AppIcons.error
                              : WorkIcons.file(a.file.name),
                          key: ValueKey('${a.uploaded != null}-${a.failed}'),
                          size: 22,
                          color: a.failed ? cs.error : cs.primary,
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(a.file.name, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              ),
              if (a.uploaded == null && !busy)
                IconButton(icon: const Icon(AppIcons.close, size: 18), tooltip: l.sellerWorkRemove, onPressed: onRemove)
              else
                const SizedBox(width: 48, height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
