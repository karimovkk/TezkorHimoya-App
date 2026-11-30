import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/share/share_targets.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_files.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_crop_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_page_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_text_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/studio/scan_studio.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_add_sheet.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_image.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_pages_grid.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_review_actions.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_share_sheet.dart';

enum _PageAct { view, crop, filter, rotate, delete }

enum _Export { view, share }

/// Skanerdan keyingi ko'rib chiqish (`Routes.scanReview`, 2026-11-21; CamScanner'dagidek
/// tahrir — 2026-11-24): tepada hujjat kartasi (belgi, nom "Skan 21.11.2026 17:30",
/// "5 sahifa · 2.1 MB", sahifalar tayyorlanayotgani), sahifalar to'ri (bosilsa —
/// tahrirlash ekrani, "⋮" — ko'rish, kesish, filtr, burish, o'chirish; bosib turib
/// surilsa — tartib), "Sahifa qo'shish", pastda "PDF saqlash", "Ko'rish" va
/// "Ulashish" (PDF yoki rasmlar). O'chirilgan sahifa xabardagi "Qaytarish" bilan
/// qaytadi. Saqlanmagan skandan chiqishda so'raladi. Hamma narsa shu telefonda.
class ScanReviewScreen extends ConsumerStatefulWidget {
  const ScanReviewScreen({super.key, this.fromList = false});

  /// "Skanerlarim"dan ochilgan: saqlangach o'sha ro'yxatga qaytiladi.
  final bool fromList;

  /// Testlar va ko'rinish uchun "hozir" (standart nomdagi vaqt; ilovada null).
  static DateTime Function()? debugClock;

  /// Tahrir studiyasi (rasmga olingach darhol; to'rdagi sahifa ham shu yerda ochiladi). Eski to'r va
  /// to'liq ekranli sahifa testlari uchun o'chiriladi.
  static bool studio = true;

  @override
  ConsumerState<ScanReviewScreen> createState() => _ScanReviewScreenState();
}

class _ScanReviewScreenState extends ConsumerState<ScanReviewScreen> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  final _scroll = ScrollController();
  late final DateTime _startedAt = ScanReviewScreen.debugClock?.call() ?? DateTime.now();
  ScanJob? _job;
  bool _attached = false;
  bool _named = false;
  bool _leaving = false;

  /// Ko'rish yoki ulashish uchun PDF tayyorlanmoqda (o'sha tugmada aylana).
  _Export? _export;

  /// Tahrir studiyasi ochiq (rasmga olingach — darhol; to'rdan sahifa bosilsa ham).
  bool _studio = false;
  int? _studioKey;

  @override
  void initState() {
    super.initState();
    // Ish shu yerda faqat o'qiladi (qurish paytida provayder o'zgartirilmaydi) —
    // birinchi kadrdan keyin olinadi va ko'rib chiqishga ulanadi.
    _job = ref.read(scanJobProvider);
    // Rasmga olingach — to'g'ridan-to'g'ri studiyada (matn rejimi o'z sahifasiga boradi).
    _studio = ScanReviewScreen.studio && _job != null && _job!.mode != ScanMode.text;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final job = _job;
      if (job != null) {
        ref.read(scanJobProvider.notifier).take();
        ref.read(scanReviewProvider.notifier).attach(job);
      }
      setState(() => _attached = true);
    });
    _nameFocus.addListener(_selectNameOnce);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_named) {
      _named = true;
      _name.text = ScanNames.defaultName(AppLocalizations.of(context), _startedAt);
    }
  }

  /// Birinchi bosishda standart nom to'liq belgilanadi (darhol yangisini yozish uchun).
  void _selectNameOnce() {
    if (!_nameFocus.hasFocus) return;
    _nameFocus.removeListener(_selectNameOnce);
    _name.selection = TextSelection(baseOffset: 0, extentOffset: _name.text.length);
  }

  @override
  void dispose() {
    ScanPageImage.evictAll();
    _name.dispose();
    _nameFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _title(AppLocalizations l) {
    final typed = ScanNames.clean(_name.text);
    return typed.isEmpty ? ScanNames.defaultName(l, _startedAt) : typed;
  }

  void _onNotice(ReviewNotice? prev, ReviewNotice? next) {
    if (next == null || next == prev || !mounted) return;
    final l = AppLocalizations.of(context);
    switch (next.kind) {
      case ReviewNoticeKind.dropped:
        showSnack(context, l.scannerDropped(ScanLimits.maxPages));
      case ReviewNoticeKind.scanError:
        final e = next.error ?? const DocScanException('scan');
        unawaited(ScanLauncher.showScanError(context, e));
      case ReviewNoticeKind.buildFailed:
        showSnack(context, l.scannerBuildFailed);
      case ReviewNoticeKind.saveFailed:
        showSnack(context, l.scannerSaveFailed);
      case ReviewNoticeKind.renderFailed:
        showSnack(context, l.scannerRenderFailed);
      case ReviewNoticeKind.exportFailed:
        showSnack(context, l.scannerExportFailed);
    }
  }

  Future<void> _add() async {
    final ctrl = ref.read(scanReviewProvider.notifier);
    final scanner = ref.read(docScannerProvider);
    final camera = ref.read(scannerAvailableProvider).value ?? false;
    final gallery = scanner.galleryImport;
    if (camera && !gallery) {
      await ctrl.addFromCamera();
      return;
    }
    if (gallery && !camera) {
      await ctrl.addFromGallery();
      return;
    }
    final from = await showScanAddSheet(context);
    if (from == null || !mounted) return;
    switch (from) {
      case ScanAddSource.camera:
        await ctrl.addFromCamera();
      case ScanAddSource.gallery:
        await ctrl.addFromGallery();
    }
  }

  Future<void> _menu(ReviewPage page) async {
    final l = AppLocalizations.of(context);
    final st = ref.read(scanReviewProvider);
    final number = st.indexOf(page.key) + 1;
    if (number <= 0) return;
    final act = await showSelectSheet<_PageAct>(
      context,
      title: l.scannerPageTitle(number),
      options: [
        SelectOption(value: _PageAct.view, label: l.scannerView, icon: AppIcons.visibility),
        SelectOption(value: _PageAct.crop, label: l.scannerToolCrop, icon: AppIcons.crop),
        SelectOption(value: _PageAct.filter, label: l.scannerToolFilter, icon: AppIcons.filters),
        SelectOption(value: _PageAct.rotate, label: l.scannerPageRotate, icon: AppIcons.rotateRight),
        SelectOption(value: _PageAct.delete, label: l.scannerPageDelete, icon: AppIcons.delete, destructive: true),
      ],
    );
    if (act == null || !mounted) return;
    final ctrl = ref.read(scanReviewProvider.notifier);
    switch (act) {
      case _PageAct.view:
        await _open(page);
      case _PageAct.crop:
        await ScanCropScreen.open(context, page.key);
      case _PageAct.filter:
        await _open(page, tool: ScanPageTool.filter);
      case _PageAct.rotate:
        ctrl.rotate(page.key);
      case _PageAct.delete:
        removeScanPage(context, ref, page.key);
    }
  }

  /// Sahifa studiyada ochiladi (o'sha sahifa o'rtaga "tushadi").
  Future<void> _open(ReviewPage page, {ScanPageTool tool = ScanPageTool.none}) async {
    if (!ScanReviewScreen.studio) return ScanPagePreview.open(context, page.key, tool: tool);
    FocusScope.of(context).unfocus();
    setState(() {
      _studio = true;
      _studioKey = page.key;
    });
  }

  Future<String?> _prepare(_Export kind, String title) async {
    setState(() => _export = kind);
    try {
      return await ref.read(scanReviewProvider.notifier).preparePdf(title: title);
    } finally {
      if (mounted) setState(() => _export = null);
    }
  }

  Future<void> _view() async {
    final l = AppLocalizations.of(context);
    final title = _title(l);
    final path = await _prepare(_Export.view, title);
    if (path == null || !mounted) return;
    await ref.read(scanFilesProvider).view(path, title: title, fileName: ScanNames.fileName(title));
  }

  /// "Ulashish": PDF (bitta fayl) yoki rasmlar (JPG, har sahifa alohida).
  Future<void> _share() async {
    final l = AppLocalizations.of(context);
    final st = ref.read(scanReviewProvider);
    final format = await showScanShareSheet(context, pages: st.count, size: RecordingText.size(st.estimateBytes));
    if (format == null || !mounted) return;
    final title = _title(l);
    final files = ref.read(scanFilesProvider);
    switch (format) {
      case ScanShareFormat.pdf:
        final path = await _prepare(_Export.share, title);
        if (path == null || !mounted) return;
        final ok = await files.share(path, fileName: ScanNames.fileName(title));
        if (!ok && mounted) showSnack(context, l.docFilesShareFailed);
      case ScanShareFormat.images:
        setState(() => _export = _Export.share);
        try {
          final out = await ref.read(scanReviewProvider.notifier).prepareImages(title: title);
          if (out == null || !mounted) return;
          final ok = await files.shareImages(out.paths, dir: out.dir);
          if (!ok && mounted) showSnack(context, l.docFilesShareFailed);
        } finally {
          if (mounted) setState(() => _export = null);
        }
    }
  }

  /// "PDF saqlash" (2026-11-26, egasi: "saqlash bosilganda qayerga tushishini tanlashi kerak"): Skanerlarimga ·
  /// Fayllarimga (advokat/yurist) · Mijozga (chat). Fayllar/chat — PDF alohida vaqtinchalik nusxada (skan sahifasi
  /// yopilganda o'z papkasi o'chiriladi), sahifa yopiladi va o'sha joy ochiladi.
  Future<void> _saveTo() async {
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final title = _title(l);
    final session = ref.read(sessionProvider);
    final router = GoRouter.of(context);
    bool can(String path) => appRedirect(session: session, consentRequired: false, path: path) == null;
    final elsewhere =
        (session.isSeller && can(Routes.sellerFiles)) ||
        can(session.isSeller ? Routes.sellerChats : Routes.clientChats);
    if (!elsewhere) return _save();
    OutboxFile? pdf;
    final target = await showShareTargets(
      context,
      ref,
      const [],
      onScans: _save,
      title: l.shareTargetTitle,
      navigate: false,
    );
    if (target == null || target == ShareTarget.scans || !mounted) return;
    final path = await _prepare(_Export.share, title);
    if (path == null || !mounted) return;
    try {
      final dir = await Directory.systemTemp.createTemp('share_out');
      final name = ScanNames.fileName(title);
      final copy = await File(path).copy('${dir.path}/$name');
      pdf = OutboxFile(path: copy.path, name: name, size: await copy.length());
    } catch (_) {
      if (mounted) showSnack(context, l.scannerSaveFailed);
      return;
    }
    if (!mounted) return;
    ref.read(shareOutboxProvider.notifier).put([pdf]);
    setState(() => _leaving = true);
    Navigator.of(context).pop();
    router.push(
      target == ShareTarget.files ? Routes.sellerFiles : (session.isSeller ? Routes.sellerChats : Routes.clientChats),
    );
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final userId = ref.read(sessionProvider).user?.id ?? '';
    final saved = await ref.read(scanReviewProvider.notifier).save(userId: userId, title: _title(l));
    if (saved == null || !mounted) return;
    final router = GoRouter.of(context);
    setState(() => _leaving = true);
    Navigator.of(context).pop();
    final messenger = rootMessengerKey.currentState;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l.scannerSaved),
          action: widget.fromList
              ? null
              : SnackBarAction(label: l.scannerSavedAction, onPressed: () => unawaited(router.push(Routes.scans))),
        ),
      );
  }

  /// Saqlanmagan sahifalar bilan chiqish — so'raladi.
  Future<void> _confirmLeave() async {
    final l = AppLocalizations.of(context);
    final leave =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.delete,
            title: l.scannerDiscardTitle,
            lead: l.scannerDiscardLead,
            danger: true,
            confirmLabel: l.scannerDiscard,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.scannerKeep,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (!leave || !mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    ref.listen<ReviewNotice?>(scanReviewProvider.select((s) => s.notice), _onNotice);
    // Matn rejimi: birinchi sahifa kelgach — darhol uning matni.
    ref.listen<int>(scanReviewProvider.select((s) => s.pages.length), (_, n) {
      if (n == 0 || !ref.read(scanReviewProvider.notifier).takeTextFirst()) return;
      final key = ref.read(scanReviewProvider).pages.first.key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(ScanTextScreen.open(context, key));
      });
    });
    final st = ref.watch(scanReviewProvider);
    final ctrl = ref.read(scanReviewProvider.notifier);
    final camera = ref.watch(scannerAvailableProvider).value ?? false;
    final canAddAny = camera || ref.read(docScannerProvider).galleryImport;
    // Birinchi kadr: ish hali ulanmagan — kutilayotgan varaqlar skeleti shu yerdan.
    final pending = _attached ? st.pending : (_job?.expected ?? 0);
    final empty = st.pages.isEmpty && pending == 0;
    final guard = !_leaving && (st.pages.isNotEmpty || st.busy || pending > 0);

    final Widget body;
    if (empty) {
      final failure = st.failure;
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: EmptyView(
            icon: AppIcons.duoDocument,
            title: failure == null ? l.scannerEmptyReviewTitle : null,
            message: failure == null ? l.scannerEmptyReviewText : (scanErrorText(l, failure) ?? l.scannerFailed),
            action: canAddAny
                ? WideButton(
                    label: failure == null ? l.scannerAddPage : l.scannerNew,
                    icon: failure == null ? AppIcons.add : AppIcons.camera,
                    busy: st.task == ReviewTask.adding,
                    onPressed: st.canAdd ? () => unawaited(_add()) : null,
                  )
                : null,
          ),
        ),
      );
    } else {
      body = ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          _DocHeader(
            name: _name,
            focus: _nameFocus,
            enabled: !st.busy,
            meta: [l.scannerPages(st.count + pending), if (st.pages.isNotEmpty) RecordingText.size(st.estimateBytes)],
            working: st.processing > 0 || pending > 0,
            hint: st.full ? l.scannerLimit(ScanLimits.maxPages) : (st.count > 0 ? l.scannerEditHint : null),
          ),
          const SizedBox(height: 14),
          ScanPagesGrid(
            pages: st.pages,
            pending: pending,
            onOpen: (p) => unawaited(_open(p)),
            onMenu: (p) => unawaited(_menu(p)),
            onMove: ctrl.move,
            onAdd: canAddAny && st.canAdd ? () => unawaited(_add()) : null,
          ),
        ],
      );
    }

    final Widget screen;
    if (_studio && !empty) {
      screen = PopScope(
        key: const ValueKey('studio'),
        canPop: false,
        // "Orqaga" — hujjat ko'rinishi (barcha sahifalar, nom, saqlash).
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _studio = false);
        },
        child: ScanStudio(
          key: const ValueKey('scan-studio'),
          initialKey: _studioKey,
          pending: pending,
          saving: st.task == ReviewTask.saving,
          onSave: st.canExport ? () => unawaited(_saveTo()) : null,
          onPages: () => setState(() => _studio = false),
          onAdd: canAddAny && st.canAdd ? () => unawaited(_add()) : null,
          onDelete: (key) => removeScanPage(context, ref, key),
        ),
      );
    } else {
      screen = _grid(context, l, st, empty, guard, body);
    }
    return AnimatedSwitcher(duration: motionDurationOf(context, const Duration(milliseconds: 260)), child: screen);
  }

  Widget _grid(BuildContext context, AppLocalizations l, ScanReviewState st, bool empty, bool guard, Widget body) {
    return PopScope(
      key: const ValueKey('grid'),
      canPop: !guard,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          // Chiqildi: "Qaytarish" xabari keyingi sahifada qolib ketmasin (saqlanganda
          // "Saqlandi" xabari chiqishdan keyin ko'rsatiladi).
          ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
          return;
        }
        if (st.busy) return;
        unawaited(_confirmLeave());
      },
      child: Scaffold(
        appBar: AppBar(
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(l.scannerReviewTitle),
          ),
        ),
        body: body,
        bottomNavigationBar: empty
            ? null
            : ScanReviewActions(
                saveLabel: l.scannerSavePdf,
                viewLabel: l.scannerView,
                shareLabel: l.scannerShare,
                saving: st.task == ReviewTask.saving,
                viewing: st.task == ReviewTask.building && _export == _Export.view,
                sharing:
                    (st.task == ReviewTask.building || st.task == ReviewTask.exporting) && _export == _Export.share,
                onSave: st.canExport ? () => unawaited(_saveTo()) : null,
                onView: st.canExport ? () => unawaited(_view()) : null,
                onShare: st.canExport ? () => unawaited(_share()) : null,
              ),
      ),
    );
  }
}

/// Sahifani o'chiradi va xabarda "Qaytarish" taklif qiladi (to'r va to'liq ekran).
void removeScanPage(BuildContext context, WidgetRef ref, int key) {
  final l = AppLocalizations.of(context);
  final ctrl = ref.read(scanReviewProvider.notifier);
  final removed = ctrl.remove(key);
  if (removed == null) return;
  final messenger = ScaffoldMessenger.maybeOf(context) ?? rootMessengerKey.currentState;
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l.scannerPageDeleted(removed.number)),
        action: SnackBarAction(label: l.scannerUndo, onPressed: () => ctrl.undo(removed)),
        duration: const Duration(seconds: 5),
      ),
    );
}

/// Hujjat kartasi (ko'rib chiqish boshi): fonsiz ko'k PDF belgisi, "Hujjat nomi"
/// va nom maydoni (karta bosilsa — yoziladi), qalam belgisi; ostida "5 sahifa ·
/// 2.1 MB" va sahifalar tayyorlanayotgan bo'lsa — kichik aylana.
class _DocHeader extends StatelessWidget {
  const _DocHeader({
    required this.name,
    required this.focus,
    required this.enabled,
    required this.meta,
    required this.working,
    this.hint,
  });

  final TextEditingController name;
  final FocusNode focus;
  final bool enabled;
  final List<String> meta;
  final bool working;

  /// Kartaning oxirgi qatori: qanday tahrirlanadi yoki sahifalar chegarasi.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final reduce = reduceMotionOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? focus.requestFocus : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerLow : cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: dark ? Border.all(color: cs.outlineVariant) : null,
          boxShadow: dark
              ? null
              : [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 5))],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(AppIcons.filePdf, size: 34, color: cs.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.scannerNameLabel,
                          style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 2),
                        TextField(
                          controller: name,
                          focusNode: focus,
                          enabled: enabled,
                          // Sanagichsiz (maydon ostida "21/80" chiqmasin) — chegara baribir.
                          inputFormatters: [LengthLimitingTextInputFormatter(ScanNames.maxLength)],
                          textInputAction: TextInputAction.done,
                          textCapitalization: TextCapitalization.sentences,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          // Chegarasiz: karta o'zi maydon (tema chegarasi bu yerda kerak emas).
                          decoration: const InputDecoration(
                            isDense: true,
                            filled: false,
                            contentPadding: EdgeInsets.symmetric(vertical: 4),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                          ),
                          onSubmitted: (_) => focus.unfocus(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ExcludeSemantics(child: Icon(AppIcons.edit, size: 20, color: cs.onSurfaceVariant)),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
              ),
              Row(
                children: [
                  Expanded(
                    child: RecMetaText(
                      meta,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: working ? 1 : 0,
                    duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
                    child: Semantics(
                      label: working ? l.scannerWriting : null,
                      child: SizedBox.square(
                        dimension: 18,
                        child: working ? const CircularProgressIndicator(strokeWidth: 2) : null,
                      ),
                    ),
                  ),
                ],
              ),
              if (hint != null) ...[
                const SizedBox(height: 6),
                Text(hint!, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
