import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_file_ref.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/checklist_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_checklist_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/checklist_sees.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/pick_work_files.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_icons.dart';

/// Bandni o'zgartirish oynasi (pastki oyna — ilova uslubi, [ActionSheet];
/// izoh yoziladi — sudrab yopilmaydi; saqlash paytida umuman yopilmaydi).
/// Holat — [ChoicePills] (oyna ichidagi yagona tanlov uslubi).
Future<void> showChecklistItemSheet(
  BuildContext context, {
  required SellerOrder order,
  required ChecklistItem item,
  required ChecklistUpload? upload,
}) => showActionSheet<void>(
  context,
  enableDrag: false,
  builder: (_) => ChecklistItemSheet(order: order, item: item, upload: upload),
);

/// Band tahriri: holat (bajarildi / o'tkazish / bajarilmagan), izoh yoki
/// sabab, fayl va rasm dalillari. Saqlashdan oldin talablar tekshiriladi.
///
/// Web: `OrderChecklist.tsx` (`ItemEditor`), `checklistRules.ts`.
class ChecklistItemSheet extends ConsumerStatefulWidget {
  const ChecklistItemSheet({super.key, required this.order, required this.item, required this.upload});

  final SellerOrder order;
  final ChecklistItem item;
  final ChecklistUpload? upload;

  @override
  ConsumerState<ChecklistItemSheet> createState() => _ChecklistItemSheetState();
}

class _ChecklistItemSheetState extends ConsumerState<ChecklistItemSheet> {
  static const _maxFiles = 5;
  static const _defaultMb = 20;

  late ChecklistStatus _status = widget.item.status == ChecklistStatus.pending
      ? ChecklistStatus.done
      : widget.item.status;
  late final _comment = TextEditingController(text: widget.item.comment);
  late final List<WorkFileRef> _keepFiles = [...widget.item.files];
  late final List<WorkFileRef> _keepImages = [...widget.item.images];
  final List<WorkUpload> _newFiles = [];
  final List<WorkUpload> _newImages = [];
  bool _busy = false;
  String? _commentError;
  String? _fileError;
  String? _imageError;
  String? _statusError;
  String? _note;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  int get _maxBytes => (widget.upload?.maxBytes ?? 0) > 0 ? widget.upload!.maxBytes : _defaultMb * 1024 * 1024;
  int get _maxMb => (widget.upload?.maxBytes ?? 0) > 0
      ? (widget.upload!.maxBytes / (1024 * 1024)).round().clamp(1, 1 << 20)
      : _defaultMb;
  bool get _canUpload => widget.upload != null || widget.order.roomId.isNotEmpty;

  Future<void> _pick({required bool images}) async {
    final l = AppLocalizations.of(context);
    final kept = images ? _keepImages.length + _newImages.length : _keepFiles.length + _newFiles.length;
    final picked = await pickWorkFiles(images: images);
    if (!mounted || picked.isEmpty) return;
    var tooBig = false;
    final room = _maxFiles - kept;
    final ok = <WorkUpload>[];
    for (final f in picked) {
      if (ok.length >= room) break;
      if (f.size > _maxBytes) {
        tooBig = true;
        continue;
      }
      ok.add(f);
    }
    setState(() {
      (images ? _newImages : _newFiles).addAll(ok);
      final err = tooBig ? l.sellerWorkTooBig(_maxMb) : null;
      if (images) {
        _imageError = err;
      } else {
        _fileError = err;
      }
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final item = widget.item;
    final problems = itemProblems(
      item,
      status: _status,
      comment: _comment.text,
      files: _keepFiles.length + _newFiles.length,
      images: _keepImages.length + _newImages.length,
    );
    if (problems.isNotEmpty) {
      setState(() {
        _commentError = problems.contains(ItemProblem.reason)
            ? l.sellerWorkChecklistNeedReason
            : problems.contains(ItemProblem.comment)
            ? l.sellerWorkChecklistNeedComment
            : null;
        _imageError = problems.contains(ItemProblem.image) ? l.sellerWorkChecklistNeedImage : null;
        _fileError = problems.contains(ItemProblem.file) ? l.sellerWorkChecklistNeedFile : null;
        _statusError = problems.contains(ItemProblem.skip) ? l.sellerWorkChecklistNoSkipRequired : null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _commentError = _fileError = _imageError = _statusError = _note = null;
    });
    final ev = evidenceOf(item);
    final sendImages = ev.image || _keepImages.isNotEmpty || _newImages.isNotEmpty || item.images.isNotEmpty;
    try {
      await ref
          .read(orderChecklistProvider(widget.order.id).notifier)
          .saveItem(
            item,
            status: _status,
            comment: _comment.text,
            keepFiles: _keepFiles,
            keepImages: _keepImages,
            newFiles: _newFiles,
            newImages: _newImages,
            sendImages: sendImages,
            caption: l.sellerWorkCompleteCaption,
          );
      if (!mounted) return;
      showSnack(context, l.sellerWorkChecklistSaved(serverText(context, item.title)));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      final msg = errorText(context, e, codes: workErrorCodes(l));
      final code = e is ApiError ? e.errorCode.toLowerCase() : '';
      final fields = fieldErrorsOf(e, Localizations.localeOf(context).languageCode);
      setState(() {
        if (fields['comment'] != null ||
            fields['files'] != null ||
            fields['images'] != null ||
            fields['status'] != null) {
          _commentError = fields['comment'];
          _fileError = fields['files'];
          _imageError = fields['images'];
          _statusError = fields['status'];
        } else if (e is ApiError && e.isForbidden) {
          _note = msg.isNotEmpty ? msg : l.sellerWorkChecklistSaveError;
        } else if (RegExp('comment|reason').hasMatch(code)) {
          _commentError = _status == ChecklistStatus.skipped
              ? l.sellerWorkChecklistNeedReason
              : l.sellerWorkChecklistNeedComment;
        } else if (RegExp('image|photo').hasMatch(code)) {
          _imageError = l.sellerWorkChecklistNeedImage;
        } else if (code.contains('file')) {
          _fileError = l.sellerWorkChecklistNeedFile;
        } else {
          _note = msg.isNotEmpty ? msg : l.sellerWorkChecklistSaveError;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _files({
    required String title,
    required List<WorkFileRef> kept,
    required List<WorkUpload> added,
    required String? error,
    required bool images,
  }) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    Widget row(String name, IconData icon, VoidCallback onRemove) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
          child: Row(
            children: [
              Icon(icon, size: 20, color: cs.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(name, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              ),
              IconButton(
                icon: const Icon(AppIcons.close, size: 18),
                tooltip: l.sellerWorkRemove,
                onPressed: _busy ? null : onRemove,
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(title, style: theme.textTheme.labelLarge),
        // Dalilni mijoz ko'radimi (band aytgan bo'lsa).
        if (widget.item.showToClient case final vis?) ...[
          const SizedBox(height: 4),
          ChecklistSees.of(l, images ? vis.images : vis.files),
        ],
        const SizedBox(height: 8),
        for (final f in kept)
          row(f.name.isNotEmpty ? f.name : l.commonFile, AppIcons.attach, () => setState(() => kept.remove(f))),
        for (final f in added)
          row(f.name, images ? AppIcons.image : WorkIcons.file(f.name), () => setState(() => added.remove(f))),
        InlineAction(
          label: images ? l.sellerWorkChecklistAttachImage : l.sellerWorkChecklistAttach,
          icon: images ? AppIcons.addPhoto : AppIcons.attach,
          chevron: false,
          onPressed: !_canUpload || _busy || kept.length + added.length >= _maxFiles
              ? null
              : () => _pick(images: images),
        ),
        const SizedBox(height: 6),
        Text(
          !_canUpload
              ? l.sellerWorkChecklistNoRoom
              : widget.upload != null
              ? l.sellerWorkChecklistUploadHint(_maxMb)
              : l.sellerWorkChecklistFilesHint(_maxMb),
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
        ),
        if (error != null) ...[
          const SizedBox(height: 4),
          Text(error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final item = widget.item;
    final ev = evidenceOf(item);
    final done = _status == ChecklistStatus.done;
    final skip = _status == ChecklistStatus.skipped;
    final showComment = skip || ev.comment || _comment.text.trim().isNotEmpty || _commentError != null;
    final commentLabel = skip
        ? l.sellerWorkChecklistReason
        : done && item.commentRequired
        ? l.sellerWorkChecklistCommentRequired
        : l.sellerWorkChecklistComment;
    return ActionSheet(
      icon: AppIcons.checklist,
      title: serverText(context, item.title),
      lead: item.description.isEmpty ? '' : serverText(context, item.description),
      busy: _busy,
      canPop: !_busy,
      error: _note ?? '',
      confirmLabel: l.commonSave,
      onConfirm: _save,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        // Mijozga boshqa nom bilan ko'rinadi.
        if (item.clientName.isNotEmpty) ...[
          ChecklistSees(text: l.sellerOrdersSeesClientTitle(serverText(context, item.clientName)), shown: true),
          const SizedBox(height: 14),
        ],
        Text(l.sellerWorkChecklistStatusLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        ChoicePills<ChecklistStatus>(
          value: _status,
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  _status = v;
                  _statusError = _commentError = _fileError = _imageError = null;
                }),
          options: [
            ChoiceOption(value: ChecklistStatus.done, label: l.sellerWorkChecklistOptDone),
            if (skippable(item)) ChoiceOption(value: ChecklistStatus.skipped, label: l.sellerWorkChecklistOptSkip),
            ChoiceOption(value: ChecklistStatus.pending, label: l.sellerWorkChecklistOptPending),
          ],
        ),
        if (_statusError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_statusError!, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
          ),
        if (showComment) ...[
          const SizedBox(height: 18),
          AppTextField(
            controller: _comment,
            enabled: !_busy,
            minLines: 2,
            maxLines: 5,
            maxLength: 2000,
            onChanged: (_) => setState(() => _commentError = null),
            label: commentLabel,
            hint: skip ? l.sellerWorkChecklistReasonPh : l.sellerWorkChecklistCommentPh,
            errorText: _commentError,
          ),
          if (item.showToClient case final vis?) ...[const SizedBox(height: 4), ChecklistSees.of(l, vis.comment)],
        ],
        if (done && ev.image)
          _files(
            title: l.sellerWorkChecklistImages,
            kept: _keepImages,
            added: _newImages,
            error: _imageError,
            images: true,
          ),
        if (done && ev.file)
          _files(
            title: l.sellerWorkChecklistFiles,
            kept: _keepFiles,
            added: _newFiles,
            error: _fileError,
            images: false,
          ),
      ],
    );
  }
}
