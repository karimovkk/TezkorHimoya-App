import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_final_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/pick_work_files.dart';

/// Fayl tanlash (testlarda almashtiriladi).
typedef DocFilePicker = Future<List<WorkUpload>> Function();

/// "Hujjatni topshirish" (2026-11-21, advokat v3 "A") — hujjat sahifasining
/// asosiy amali, telefonda haqiqiy yo'l: uch tik qadam ([VerticalSteps]):
///
/// 1. Shablonni yuklab oling — muharrirdagi fayl (mijoz ma'lumotlari bilan,
///    [editorFileUrl]) va asl shablon (`template_file`), Bearer bilan; fayl
///    yo'q bo'lsa — bu qadam umuman chizilmaydi (ikki qadam qoladi, "bajarildi"
///    deb ko'rinmaydi).
/// 2. Tayyor DOCX ni tanlang — faqat `.docx` (boshqasi — xato matni).
/// 3. Mijozga yuboring — izoh (ixtiyoriy) va "Mijozga yuborish" →
///    `POST {fulfill_file_url}` (multipart: fayl va izoh). 422 `file`/`notes`
///    — maydon ostida; boshqa xato — qisqa xabar. Yuborilgach [onDelivered]
///    (tayyor fayl bilan) — sahifa "yuborildi" holatiga o'tadi.
///
/// Navbatdan oldingi yozuv ham shu yo'l bilan yetkaziladi. Mantiq avvalgi
/// "O'z faylimni yuklayman" kartasidagidek.
///
/// Web: `DocumentRequestsInbox.tsx` (`FulfillModal`).
class DocDeliveryCard extends ConsumerStatefulWidget {
  const DocDeliveryCard({super.key, required this.request, this.editorFileUrl = '', this.onDelivered});

  final LawyerDocRequest request;

  /// Muharrirdagi DOCX (navbat oqimi; '' — yo'q).
  final String editorFileUrl;

  /// Hujjat mijozga yuborilgach (tayyor fayl bilan, bo'lmasa null).
  final ValueChanged<DocFinalFile?>? onDelivered;

  /// Faqat testlar uchun: tizim fayl tanlagichi o'rnida.
  @visibleForTesting
  static DocFilePicker? debugPicker;

  @override
  ConsumerState<DocDeliveryCard> createState() => _DocDeliveryCardState();
}

class _DocDeliveryCardState extends ConsumerState<DocDeliveryCard> {
  final _notes = TextEditingController();
  WorkUpload? _file;
  String? _fileError;
  String? _notesError;
  bool _busy = false;

  /// Shablon shu sahifada yuklab olindi (1-qadam bajarildi).
  bool _fetched = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<DownloadedFile?> _download(String url) async {
    final f = await ref.read(docRecordProvider(widget.request.id).notifier).download(url);
    if (f != null && mounted && !_fetched) setState(() => _fetched = true);
    return f;
  }

  Future<void> _pick() async {
    final l = AppLocalizations.of(context);
    final picker = DocDeliveryCard.debugPicker;
    final picked = picker != null ? await picker() : await pickWorkFiles(extensions: const ['docx'], multiple: false);
    if (!mounted || picked.isEmpty) return;
    final f = picked.first;
    setState(() {
      if (DocRules.isDocx(f.name)) {
        _file = f;
        _fileError = null;
      } else {
        _file = null;
        _fileError = l.sellerWorkDocInvalidFileType;
      }
    });
  }

  Future<void> _submit() async {
    final file = _file;
    if (_busy || file == null) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _notesError = null;
    });
    try {
      final r = await ref.read(docRecordProvider(widget.request.id).notifier).fulfill(file, notes: _notes.text);
      if (!mounted) return;
      showSnack(context, l.sellerWorkDocFulfilled);
      widget.onDelivered?.call(r.file);
    } catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, Localizations.localeOf(context).languageCode);
      if (fields['notes'] != null || fields['file'] != null) {
        setState(() {
          _notesError = fields['notes'];
          _fileError = fields['file'];
        });
        return;
      }
      final msg = errorText(context, e);
      showSnack(context, msg.isNotEmpty ? msg : l.sellerWorkDocFulfillError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = widget.request;
    final tpl = r.templateFile;
    final files = <(String, String)>[
      if (widget.editorFileUrl.isNotEmpty) (l.sellerWorkDocEditorFile, widget.editorFileUrl),
      if (tpl != null && tpl.hasFile && tpl.url.isNotEmpty)
        (tpl.fileName.isNotEmpty ? tpl.fileName : l.sellerWorkDocTemplate, tpl.url),
    ];
    final template = files.isNotEmpty;
    // Shablon yo'q — birinchi qadam yo'q: "tanlash" (0) va "yuborish" (1).
    final current = template ? (_file != null ? 2 : (_fetched ? 1 : 0)) : (_file != null ? 1 : 0);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l.sellerWorkV3DocSteps,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 14),
          VerticalSteps(
            current: current,
            steps: [
              if (template)
                VerticalStep(
                  title: l.sellerWorkV3DocStep1,
                  text: l.sellerWorkV3DocStep1Text,
                  image: DocJobView.glyphDownload,
                  action: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (name, url) in files)
                        CaseFileRow(name: name, icon: AppIcons.fileDoc, download: () => _download(url)),
                    ],
                  ),
                ),
              VerticalStep(
                title: l.sellerWorkV3DocStep2,
                text: l.sellerWorkV3DocStep2Text,
                image: DocJobView.glyphUpload,
                action: _PickRow(file: _file, error: _fileError, onTap: _busy ? null : _pick),
              ),
              VerticalStep(
                title: l.sellerWorkV3DocStep3,
                text: l.sellerWorkV3DocStep3Text,
                image: DocJobView.glyphSend,
              ),
            ],
          ),
          // Izoh va yuborish — karta enida (qadam ustunida tor ekranda katta matn sig'masdi).
          const SizedBox(height: 4),
          AppTextField(
            controller: _notes,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            label: l.sellerWorkV3Note,
            helperText: l.sellerWorkV3Optional,
            errorText: _notesError,
          ),
          const SizedBox(height: 12),
          WideButton(
            label: _busy ? l.sellerWorkV3Sending : l.sellerWorkDocFulfillSubmit,
            icon: AppIcons.send,
            busy: _busy,
            onPressed: _file == null || _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}

/// Fayl tanlash qatori: tanlanmagan — "Fayl tanlash" / "Fayl tanlanmagan";
/// tanlangan — fayl nomi va "Boshqa fayl tanlash". Xato — chegara qizil va
/// ostida matn. Bosiladigan joy ≥ 48 pt.
class _PickRow extends StatelessWidget {
  const _PickRow({required this.file, required this.error, required this.onTap});

  final WorkUpload? file;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final f = file;
    final e = error;
    final radius = BorderRadius.circular(14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          child: Material(
            color: f != null ? cs.primary.withValues(alpha: dark ? 0.16 : 0.06) : Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: e != null ? cs.error : (f != null ? cs.primary.withValues(alpha: 0.5) : cs.outlineVariant),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                    child: Row(
                      children: [
                        IconTile(icon: f != null ? AppIcons.fileDoc : AppIcons.upload, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (f == null)
                                FitText(
                                  l.sellerWorkDocChooseFile,
                                  style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                                )
                              else
                                CaseFileName(
                                  f.name,
                                  style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                                ),
                              const SizedBox(height: 2),
                              FitText(
                                f != null ? l.sellerWorkV3DocChangeFile : l.sellerWorkDocFilePlaceholder,
                                style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(f != null ? AppIcons.sync : AppIcons.add, size: 20, color: cs.primary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (e != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(e, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
          ),
      ],
    );
  }
}
