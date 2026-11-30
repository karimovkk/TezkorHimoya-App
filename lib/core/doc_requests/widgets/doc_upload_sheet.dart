import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../doc_file_size.dart';
import '../doc_picker.dart';
import '../doc_request.dart';
import '../doc_request_errors.dart';
import '../doc_request_opener.dart';
import '../doc_request_presets.dart';
import '../doc_requests_controller.dart';
import '../doc_scanner.dart';
import '../doc_upload_rules.dart';
import '../picked_doc_file.dart';
import 'doc_file_chip.dart';
import 'doc_sheet_success.dart';

/// Mijoz so'ralgan hujjatni yuboradi. true — yuborildi.
///
/// Pastdan oyna, uch qadam:
/// 1. "Qanday yuborasiz?" — Skanerlash (faqat skaner bo'lsa: kamera, chetlari
///    o'zi to'g'rilanadi, PDF), Galereyadan rasm, Fayl tanlash (PDF, Word yoki
///    rasm, N MB gacha). Turi yoki hajmi to'g'ri kelmasa — shu yerda qizil matn.
/// 2. Tanlangan fayl (eskiz/belgi, nomi, turi, hajmi, varaqlari), "Ko'rib
///    chiqish", "Boshqasini tanlash" va "Yuborish" (yuborilganini qaytarib
///    bo'lmaydi — egasi qarori: tasdiq bilan).
/// 3. Yuklanmoqda (foiz va "Bekor qilish"; oyna yopilmaydi) → yashil belgi
///    "Hujjat yuborildi", 1,2 s dan keyin o'zi yopiladi.
///
/// Xato — oynada, fayl saqlanadi (qayta "Yuborish"). Skan va tanlagich
/// nusxalari (vaqtinchalik papkada) yuborilgach yoki oyna yopilganda o'chadi.
/// Ilova qulfi turganda tizim oynalari ochilmaydi.
Future<bool> showDocUploadSheet(BuildContext context, DocRequest request) async =>
    await showActionSheet<bool>(context, enableDrag: false, builder: (_) => DocUploadSheet(request: request)) ?? false;

/// [showDocUploadSheet] oynasining tarkibi (testlar va ko'rinish uchun ochiq).
class DocUploadSheet extends ConsumerStatefulWidget {
  const DocUploadSheet({super.key, required this.request});

  final DocRequest request;

  @override
  ConsumerState<DocUploadSheet> createState() => _DocUploadSheetState();
}

enum _Stage { choose, picked, uploading, done }

class _DocUploadSheetState extends ConsumerState<DocUploadSheet> {
  _Stage _stage = _Stage.choose;
  bool _scanner = false;
  bool _picking = false;
  PickedDocFile? _file;
  String _error = '';

  /// Skaner kamera ruxsatisiz ochilmadi — xato ostida "Sozlamalarni ochish".
  bool _cameraDenied = false;

  /// So'rov endi yo'q yoki allaqachon yuborilgan — faqat "Yopish".
  bool _terminal = false;
  double _progress = 0;
  CancelToken? _cancel;
  Timer? _close;

  /// `dispose` da ham kerak — `ref` u yerda ishlatilmaydi, shuning uchun bir marta olinadi.
  late final DocPicker _picker;

  @override
  void initState() {
    super.initState();
    _picker = ref.read(docPickerProvider);
    unawaited(_checkScanner());
  }

  Future<void> _checkScanner() async {
    bool ok;
    try {
      ok = await _picker.scannerAvailable();
    } catch (_) {
      ok = false;
    }
    if (mounted && ok != _scanner) setState(() => _scanner = ok);
  }

  @override
  void dispose() {
    _close?.cancel();
    final f = _file;
    if (f != null) unawaited(_picker.discard(f));
    super.dispose();
  }

  String _title(AppLocalizations l) => DocRequestPresets.display(l, widget.request.title);

  String _problemText(AppLocalizations l, DocPickProblem p, DocUploadPolicy policy) => switch (p) {
    DocPickProblem.type => l.docRequestsErrType,
    DocPickProblem.tooBig => l.docRequestsErrTooBig(policy.maxMb),
    DocPickProblem.empty => l.docRequestsErrEmpty,
  };

  Future<void> _pick(DocPickSource source) async {
    if (_picking || _stage == _Stage.uploading || AppLockTrip.blocking) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _picking = true;
      _error = '';
      _cameraDenied = false;
    });
    try {
      // Cheklovlar oyna ochilganda o'qila boshlaydi; hali kelmagan bo'lsa — standart
      // qoidalar (tanlagich kutib qolmasin; backend o'zi ham tekshiradi).
      final policy = ref.read(docUploadPolicyProvider).value ?? DocUploadPolicy.defaults;
      final picker = _picker;
      final title = _title(l);
      final f = switch (source) {
        DocPickSource.scan => await picker.scan(title: title),
        DocPickSource.gallery => await picker.gallery(title: title),
        DocPickSource.files => await picker.files(extensions: policy.extensions),
      };
      if (f == null || !mounted) {
        if (f != null) unawaited(picker.discard(f));
        return;
      }
      final problem = policy.check(f);
      if (problem != null) {
        unawaited(picker.discard(f));
        setState(() => _error = _problemText(l, problem, policy));
        return;
      }
      final old = _file;
      if (old != null) unawaited(picker.discard(old));
      setState(() {
        _file = f;
        _stage = _Stage.picked;
        _terminal = false;
      });
    } on DocScanException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.code == 'unavailable') _scanner = false;
        _cameraDenied = e.code == 'camera_denied';
        _error = docRequestErrorOf(l, e, op: DocRequestOp.fulfil) ?? l.docRequestsErrScanner;
      });
    } catch (_) {
      if (mounted) setState(() => _error = l.docRequestsErrPicker);
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      } else {
        _picking = false;
      }
    }
  }

  /// "Boshqasini tanlash": tanlangan fayl tashlanadi, 1-qadamga qaytadi.
  void _again() {
    final old = _file;
    if (old != null) unawaited(_picker.discard(old));
    setState(() {
      _file = null;
      _stage = _Stage.choose;
      _error = '';
      _terminal = false;
    });
  }

  Future<void> _preview() async {
    final f = _file;
    if (f == null) return;
    final l = AppLocalizations.of(context);
    final msg = await DocRequestOpener.preview(context, f, title: _title(l));
    if (msg != null && msg.isNotEmpty && mounted) showSnack(context, msg);
  }

  Future<void> _send() async {
    final f = _file;
    if (f == null || _stage == _Stage.uploading) return;
    final l = AppLocalizations.of(context);
    final policy = ref.read(docUploadPolicyProvider).value ?? DocUploadPolicy.defaults;
    final cancel = CancelToken();
    setState(() {
      _stage = _Stage.uploading;
      _progress = 0;
      _error = '';
      _cancel = cancel;
    });
    try {
      await ref
          .read(incomingDocRequestsProvider.notifier)
          .fulfil(
            widget.request.id,
            f,
            cancelToken: cancel,
            onProgress: (p) {
              if (mounted && _stage == _Stage.uploading) setState(() => _progress = p);
            },
          );
      unawaited(_picker.discard(f));
      if (!mounted) return;
      setState(() {
        _file = null;
        _stage = _Stage.done;
        _cancel = null;
      });
      _close = Timer(motionDurationOf(context, const Duration(milliseconds: 1200)), () {
        if (mounted) Navigator.of(context).pop(true);
      });
    } catch (e) {
      if (!mounted) return;
      final aborted = e is ApiError && e.isAborted;
      setState(() {
        _stage = _Stage.picked;
        _cancel = null;
        _error = aborted
            ? ''
            : (docRequestErrorOf(l, e, op: DocRequestOp.fulfil, maxMb: policy.maxMb) ?? errorText(context, e));
        _terminal = e is ApiError && (e.status == 404 || e.status == 409);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_stage == _Stage.done) {
      return DocSheetSuccess(title: l.docRequestsUploaded, lead: l.docRequestsUploadedLead);
    }
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = widget.request;
    final lead = r.requestedByName.isNotEmpty ? l.docRequestsFrom(r.requestedByName) : l.docRequestsFromYourLawyer;
    final policy = ref.watch(docUploadPolicyProvider).value ?? DocUploadPolicy.defaults;
    final uploading = _stage == _Stage.uploading;

    final List<Widget> body;
    final List<Widget> buttons;
    switch (_stage) {
      case _Stage.choose:
        body = [
          Text(l.docRequestsHow, style: theme.textTheme.labelLarge),
          const SizedBox(height: 10),
          if (_scanner) ...[
            _SourceRow(
              icon: AppIcons.cameraFill,
              title: l.docRequestsSourceScan,
              hint: l.docRequestsSourceScanHint,
              onTap: _picking ? null : () => _pick(DocPickSource.scan),
            ),
            const SizedBox(height: 8),
          ],
          _SourceRow(
            icon: AppIcons.gallery,
            title: l.docRequestsSourceGallery,
            hint: l.docRequestsSourceGalleryHint,
            onTap: _picking ? null : () => _pick(DocPickSource.gallery),
          ),
          const SizedBox(height: 8),
          _SourceRow(
            icon: AppIcons.file,
            title: l.docRequestsSourceFiles,
            hint: l.docRequestsSourceFilesHint(policy.maxMb),
            onTap: _picking ? null : () => _pick(DocPickSource.files),
          ),
        ];
        buttons = [
          WideButton(label: l.commonBack, kind: WideButtonKind.secondary, onPressed: () => Navigator.of(context).pop()),
        ];
      case _Stage.picked:
      case _Stage.uploading:
      case _Stage.done:
        final f = _file!;
        final pct = (_progress * 100).round().clamp(0, 100);
        body = [
          DocFileChip(
            name: f.name,
            meta: _metaOf(l, f),
            image: f.isImage,
            thumbnail: f.isImage
                ? Image.file(
                    File(f.path),
                    cacheWidth: 160,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Center(child: Icon(AppIcons.gallery, color: cs.primary)),
                  )
                : null,
          ),
          const SizedBox(height: 10),
          if (uploading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: _progress <= 0 ? null : _progress, minHeight: 6),
            ),
            const SizedBox(height: 8),
            Text(l.docRequestsUploading(pct), style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          ] else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                InlineAction(
                  label: l.docRequestsPreview,
                  icon: AppIcons.visibility,
                  chevron: false,
                  onPressed: _preview,
                ),
                InlineAction(
                  label: l.docRequestsPickAnother,
                  icon: AppIcons.refresh,
                  chevron: false,
                  onPressed: _again,
                ),
              ],
            ),
            if (!_terminal) ...[
              const SizedBox(height: 12),
              Text(
                l.docRequestsSendCheck,
                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
              ),
            ],
          ],
        ];
        buttons = uploading
            ? [WideButton(label: l.commonCancel, kind: WideButtonKind.secondary, onPressed: () => _cancel?.cancel())]
            : [
                _terminal
                    ? WideButton(label: l.commonClose, onPressed: () => Navigator.of(context).pop(false))
                    : WideButton(label: l.docRequestsSendFile, icon: AppIcons.send, onPressed: _send),
                const SizedBox(height: 8),
                WideButton(
                  label: l.commonBack,
                  kind: WideButtonKind.secondary,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ];
    }

    return PopScope(
      canPop: !uploading,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: IconBadge(icon: AppIcons.duoDocument, size: 64)),
            const SizedBox(height: 8),
            Text(
              _title(l),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              lead,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
            ),
            if (r.message.isNotEmpty && _stage == _Stage.choose) ...[
              const SizedBox(height: 12),
              QuoteBlock(r.message, label: l.docRequestsNote, maxLines: 3),
            ],
            const SizedBox(height: 18),
            ...body,
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(_error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error, height: 1.35)),
              if (_cameraDenied && _stage == _Stage.choose) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: InlineAction(
                    label: l.scannerOpenSettings,
                    icon: AppIcons.settings,
                    chevron: false,
                    onPressed: () {
                      AppLockTrip.expectReturn();
                      unawaited(ref.read(docScannerProvider).openSettings());
                    },
                  ),
                ),
              ],
            ],
            const SizedBox(height: 18),
            ...buttons,
          ],
        ),
      ),
    );
  }

  /// "PDF · 1.9 MB · 2 bet".
  static String _metaOf(AppLocalizations l, PickedDocFile f) => [
    f.kindLabel,
    formatDocFileSize(f.size),
    if (f.pages != null && f.pages! > 0) l.docViewerPages(f.pages!),
  ].where((s) => s.isNotEmpty).join(' · ');
}

/// Manba qatori: fonsiz belgi, nomi va izohi, "›"; butun qator bosiladi (≥ 56 pt).
class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.icon, required this.title, required this.hint, required this.onTap});

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    return PressScale(
      enabled: onTap != null,
      child: Material(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: cs.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Row(
                children: [
                  IconTile(icon: icon, size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FitText(title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        // Tor ekran va katta matnda uzun so'z ("выравниваются") ham bo'linmaydi.
                        FitText(
                          hint,
                          style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
