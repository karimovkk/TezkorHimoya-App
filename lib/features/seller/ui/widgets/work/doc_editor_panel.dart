import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_editor_session.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_final_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_editor_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/editor_source_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';

/// "Muharrirdagi hujjat" kapsulasining ichi (2026-11-21, advokat v3 "A") —
/// asosiy yo'l (o'z DOCX) o'rniga ikkinchi yo'l: muharrirdagi hujjatni
/// mijozga yuborish. To'liq Word muharriri (OnlyOffice) ilovada ochilmaydi:
///
/// - ulangan bo'lsa — hujjat veb-saytdagi muharrirda tahrirlanadi, bu yerda
///   joriy fayl yuklab olinadi va mijozga yuboriladi (server matnli
///   qoralamani e'tiborsiz qoldiradi — maydon yo'q);
/// - ulanmagan bo'lsa — matnli qoralama ("Qaydni saqlash"; yuborishdan oldin
///   saqlanmagan o'zgarishi saqlanadi, saqlanmasa yuborilmaydi).
///
/// "Muharrir manbasi" (2026-11-23, web `EditorSourcePicker`) — muharrir
/// nimadan boshlanishini tanlash: toza shablon, bo'sh hujjat, AI loyiha,
/// mijoz fayli yoki o'z DOCX ([showEditorSourceSheet]); tanlangach sessiya
/// qayta o'qiladi.
///
/// "Mijozga yuborish" — tasdiq pastki oynada (Material dialog emas), keyin
/// `POST {finalize_url} {notes}`. Ishni olish (409 → "avval oling") sahifaning
/// ish kartasida — bu yerda ko'rsatilmaydi.
///
/// Web: `DocumentEditorWorkspace.tsx` (sessiya, `unconfigured` holati,
/// yakunlash), `saveDocumentRequestDraft`.
class DocEditorPanel extends ConsumerStatefulWidget {
  const DocEditorPanel({super.key, required this.recordId, this.onDelivered});

  final String recordId;

  /// Hujjat mijozga yuborilgach (yakuniy fayl bilan).
  final ValueChanged<DocFinalFile?>? onDelivered;

  @override
  ConsumerState<DocEditorPanel> createState() => _DocEditorPanelState();
}

class _DocEditorPanelState extends ConsumerState<DocEditorPanel> {
  final _draft = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;
  bool _finalizing = false;
  DateTime? _savedAt;

  /// Oxirgi saqlangan qoralama matni (saqlanmagan o'zgarishni aniqlash uchun).
  String _savedText = '';
  String? _draftError;
  String? _notesError;

  /// Qaysi sessiyaning saqlangan qoralamasi maydonga qo'yilgan (har sessiyaga
  /// bir marta; manba almashsa — yangi sessiya).
  String? _restoredFor;

  @override
  void initState() {
    super.initState();
    // Saqlangan qoralama (2026-11-23, `GET …/editor` → `draft`) qaytadan
    // ochilganda maydonga qo'yiladi.
    final current = ref.read(docEditorProvider(widget.recordId)).value;
    if (current != null) _restoreDraft(current);
    ref.listenManual(docEditorProvider(widget.recordId), (_, next) {
      final s = next.value;
      if (s != null && mounted) setState(() => _restoreDraft(s));
    });
  }

  /// Sessiyadagi qoralamani maydonga qo'yadi: faqat yozilgan, lekin
  /// saqlanmagan matn bo'lmasa (foydalanuvchi yozganining ustidan yozilmaydi).
  void _restoreDraft(DocEditorSession s) {
    final key = '${s.recordId}|${s.sessionId}';
    if (_restoredFor == key) return;
    _restoredFor = key;
    if (s.configured || s.draftText.isEmpty || _draft.text != _savedText) return;
    _draft.text = s.draftText;
    _savedText = s.draftText;
    _savedAt = s.draftSavedAt ?? _savedAt;
  }

  @override
  void dispose() {
    _draft.dispose();
    _notes.dispose();
    super.dispose();
  }

  DocEditorController get _ctl => ref.read(docEditorProvider(widget.recordId).notifier);

  /// Qoralamani saqlaydi; muvaffaqiyatda true.
  Future<bool> _save() async {
    if (_saving) return false;
    final l = AppLocalizations.of(context);
    final text = _draft.text;
    setState(() {
      _saving = true;
      _draftError = null;
    });
    try {
      final at = await _ctl.saveDraft(text);
      if (mounted) {
        setState(() {
          _savedAt = at;
          _savedText = text;
        });
      }
      return true;
    } catch (e) {
      if (!mounted) return false;
      final field = fieldErrorsOf(e, Localizations.localeOf(context).languageCode)['content_text'];
      final msg = errorText(context, e);
      setState(() => _draftError = field ?? (msg.isNotEmpty ? msg : l.sellerWorkDocDraftError));
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Saqlangan vaqt: bugun — soat, oldinroq — sana va soat.
  static String _savedAtText(DateTime at) {
    final local = at.toLocal();
    final now = DateTime.now();
    final today = local.year == now.year && local.month == now.month && local.day == now.day;
    return today ? formatTime(local) : formatDateTime(local);
  }

  /// Yuborishni tasdiqlash — pastki oyna.
  Future<bool> _confirm() async {
    final l = AppLocalizations.of(context);
    final ok = await showActionSheet<bool>(
      context,
      builder: (ctx) => ActionSheet(
        icon: AppIcons.duoDocument,
        title: l.sellerWorkDocFinalize,
        lead: l.sellerWorkDocFinalizeConfirmText,
        confirmLabel: l.sellerWorkDocFinalizeConfirmYes,
        onConfirm: () => Navigator.of(ctx).pop(true),
        cancelLabel: l.commonBack,
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );
    return ok ?? false;
  }

  Future<void> _finalize(DocEditorSession s) async {
    if (_finalizing || _saving) return;
    final l = AppLocalizations.of(context);
    if (!await _confirm() || !mounted) return;
    // OnlyOffice ulanmagan: matnli qoralama hujjat manbai — yozilgan, lekin
    // saqlanmagan matn yuborishdan oldin saqlanadi (xato bo'lsa yuborilmaydi).
    if (!s.configured && _draft.text != _savedText && !await _save()) return;
    if (!mounted) return;
    setState(() {
      _finalizing = true;
      _notesError = null;
    });
    try {
      final notes = _notes.text.trim();
      final r = await _ctl.finalize(notes.isNotEmpty ? notes : l.sellerWorkDocFinalizeNotesDefault);
      if (!mounted) return;
      showSnack(context, l.sellerWorkDocFinalizeSent);
      widget.onDelivered?.call(r.file);
    } catch (e) {
      if (!mounted) return;
      final field = fieldErrorsOf(e, Localizations.localeOf(context).languageCode)['notes'];
      if (field != null) {
        setState(() => _notesError = field);
        return;
      }
      final msg = errorText(context, e);
      showSnack(context, msg.isNotEmpty ? msg : l.sellerWorkDocFinalizeError);
    } finally {
      if (mounted) setState(() => _finalizing = false);
    }
  }

  /// "Muharrir nimadan boshlansin?" — tanlangach "Manba o'zgartirildi".
  Future<void> _source() async {
    final l = AppLocalizations.of(context);
    final changed = await showEditorSourceSheet(context, recordId: widget.recordId);
    if (changed && mounted) showSnack(context, l.aiWorkSourceChanged);
  }

  Widget _ready(DocEditorSession s) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final busy = _saving || _finalizing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // OnlyOffice ulangan: hujjat veb-saytdagi muharrirda tahrirlanadi,
        // matnli qoralama esa server tomonidan e'tiborsiz qoldiriladi.
        Text(
          s.configured ? l.sellerWorkV3DocEditorWebText : l.sellerWorkV3DocEditorDraftText,
          style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
        ),
        if (s.fileUrl.isNotEmpty) ...[
          const SizedBox(height: 8),
          CaseFileRow(
            name: l.sellerWorkDocEditorFile,
            icon: AppIcons.fileDoc,
            download: () => ref.read(docRecordProvider(widget.recordId).notifier).download(s.fileUrl),
          ),
        ],
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: InlineAction(label: l.aiWorkSourceEntry, icon: AppIcons.layers, onPressed: busy ? null : _source),
        ),
        if (!s.configured) ...[
          const SizedBox(height: 12),
          AppTextField(
            controller: _draft,
            enabled: !_finalizing,
            minLines: 6,
            maxLines: 16,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _draftError = null),
            label: l.sellerWorkV3Draft,
            errorText: _draftError,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InlineAction(
                label: l.sellerWorkDocSaveDraft,
                icon: AppIcons.saved,
                chevron: false,
                busy: _saving,
                onPressed: busy || (_draft.text.trim().isEmpty && _savedAt == null) ? null : _save,
              ),
              AnimatedSwitcher(
                duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                child: _savedAt == null
                    ? const SizedBox.shrink()
                    : Row(
                        key: ValueKey(_savedAt),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.check, size: 16, color: cs.primary),
                          const SizedBox(width: 4),
                          Text(
                            l.sellerWorkDocDraftSavedAt(_savedAtText(_savedAt!)),
                            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        AppTextField(
          controller: _notes,
          enabled: !_finalizing,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          label: l.sellerWorkV3Note,
          helperText: l.sellerWorkV3Optional,
          errorText: _notesError,
        ),
        const SizedBox(height: 12),
        WideButton(
          label: _finalizing ? l.sellerWorkV3Sending : l.sellerWorkV3DocEditorSend,
          icon: AppIcons.send,
          kind: WideButtonKind.secondary,
          busy: _finalizing,
          onPressed: busy ? null : () => _finalize(s),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final value = ref.watch(docEditorProvider(widget.recordId));
    if (value.isLoading && !value.hasValue) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Skeleton(height: 14), SizedBox(height: 12), Skeleton(height: 44, radius: 12)],
      );
    }
    final err = value.error;
    // Avval ishni olish kerak — ish kartasidagi "Ishni olish" (bu yerda takrorlanmaydi).
    if (!value.hasValue && err is DocClaimNeeded) return const SizedBox.shrink();
    if (!value.hasValue && err != null) {
      final text = errorText(context, err, codes: workErrorCodes(l));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (text.isNotEmpty)
            Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error, height: 1.4)),
          const SizedBox(height: 8),
          InlineAction(
            label: l.commonRetry,
            icon: AppIcons.refresh,
            chevron: false,
            onPressed: () => ref.invalidate(docEditorProvider(widget.recordId)),
          ),
        ],
      );
    }
    return _ready(value.requireValue);
  }
}
