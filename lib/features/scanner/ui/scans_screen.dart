import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_days.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_files.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_gallery_start.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scans_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_rename_sheet.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_tile.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scans_privacy_card.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/hub/scan_camera_button.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/hub/scan_mode_sheet.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/hub/scan_tools_grid.dart';

enum _Act { rename, share, delete }

/// "Skanerlarim" (`Routes.scans` = `/scans`; ildiz navigatorida, hamma rol —
/// tasdiqlanmagan advokat ham): skanerlangan hujjatlar (PDF) — faqat shu
/// telefonda. Kunlar bo'yicha (Bugun, Kecha, 12 noyabr); bosilsa — ilova
/// ichidagi ko'ruvchi, "⋮" — nomini o'zgartirish, ulashish, o'chirish (yana
/// so'raladi). Pastda "Hujjatni skanerlash" (skaner bo'lsa) va iPhone'da
/// "Galereyadan". 4 holat: skelet, xato ("Qayta urinish"), bo'sh, ro'yxat.
/// Internet kerak emas.
class ScansScreen extends ConsumerWidget {
  const ScansScreen({super.key});

  /// Testlar uchun "bugun" (ilovada null — `DateTime.now`).
  static DateTime Function()? debugClock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(scansProvider);
    final ctrl = ref.read(scansProvider.notifier);
    final camera = ref.watch(scannerAvailableProvider).value ?? false;
    final gallery = ref.watch(docScannerProvider).galleryImport;
    final value = async.value;
    final Widget body;
    if (value == null && async.hasError) {
      body = ErrorView(error: async.error, onRetry: () => unawaited(ctrl.refresh()));
    } else if (value == null) {
      body = const _Loading();
    } else {
      body = RefreshIndicator.adaptive(
        onRefresh: ctrl.refresh,
        child: _List(view: value, canScan: camera || gallery, camera: camera, gallery: gallery),
      );
    }
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(l.scannerListTitle),
        ),
      ),
      body: body,
      // 2026-11-24 (CamScanner'dagidek): pastda o'rtada katta kamera tugmasi.
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: camera
          ? ScanCameraButton(
              key: const ValueKey('scan-camera'),
              onTap: () => unawaited(ScanLauncher.start(context, fromList: true)),
              onLongPress: () => unawaited(_pickMode(context)),
            )
          : null,
    );
  }
}

/// Skanerlash turini tanlab — skaner.
Future<void> _pickMode(BuildContext context) async {
  final t = await showScanModeSheet(context);
  if (t == null || !context.mounted) return;
  await ScanLauncher.start(context, mode: t.mode, fromList: true);
}

/// (Eski) pastki panel — endi ishlatilmaydi, kamera tugmasi o'rnida.
// ignore: unused_element
class _NewScanBar extends StatelessWidget {
  const _NewScanBar({required this.camera, required this.gallery});

  final bool camera;
  final bool gallery;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: SafeArea(
        top: false,
        // Ro'yxat uchun joy qolsin: panel matni ×1,6 dan oshmaydi.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (camera)
                  WideButton(
                    label: l.scannerNew,
                    icon: AppIcons.camera,
                    onPressed: () => unawaited(ScanLauncher.start(context, fromList: true)),
                  ),
                if (camera && gallery) const SizedBox(height: 8),
                if (gallery)
                  WideButton(
                    label: l.scannerAddGallery,
                    icon: AppIcons.gallery,
                    kind: camera ? WideButtonKind.secondary : WideButtonKind.primary,
                    onPressed: () => unawaited(startGalleryScan(context)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _List extends ConsumerStatefulWidget {
  const _List({required this.view, required this.canScan, required this.camera, required this.gallery});

  final ScansView view;
  final bool canScan;
  final bool camera;
  final bool gallery;

  @override
  ConsumerState<_List> createState() => _ListState();
}

class _ListState extends ConsumerState<_List> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Bosh qism (CamScanner'dagidek): skanerlash turlari to'ri va iPhone'da "Galereyadan".
  List<Widget> _tools(BuildContext context) => [
    if (widget.camera)
      FadeSlideIn(
        child: ScanToolsGrid(
          tools: ScanTool.all,
          onTap: (t) => unawaited(ScanLauncher.start(context, mode: t.mode, fromList: true)),
        ),
      ),
    if (widget.gallery) ...[
      if (widget.camera) const SizedBox(height: 10),
      WideButton(
        key: const ValueKey('scan-gallery'),
        label: AppLocalizations.of(context).scannerAddGallery,
        icon: AppIcons.gallery,
        kind: widget.camera ? WideButtonKind.secondary : WideButtonKind.primary,
        height: 48,
        onPressed: () => unawaited(startGalleryScan(context)),
      ),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final canScan = widget.canScan;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Kamera tugmasi ro'yxatning oxirini yopmasin.
    final pad = EdgeInsets.fromLTRB(16, 12, 16, widget.camera ? 128 : 24);
    if (view.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pad,
        children: [
          ..._tools(context),
          const SizedBox(height: 16),
          const ScansPrivacyCard(),
          const SizedBox(height: 16),
          EmptyView(
            icon: AppIcons.duoDocument,
            title: l.scannerEmptyTitle,
            message: canScan ? l.scannerHubTips : l.scannerEmptyNoScanner,
          ),
        ],
      );
    }
    final q = _q.trim().toLowerCase();
    final items = q.isEmpty
        ? view.items
        : [
            for (final s in view.items)
              if (ScanNames.display(l, s).toLowerCase().contains(q)) s,
          ];
    final now = ScansScreen.debugClock?.call() ?? DateTime.now();
    final lang = Localizations.localeOf(context).languageCode;
    final header = theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pad,
      children: [
        ..._tools(context),
        const SizedBox(height: 16),
        // Qidiruv (nom bo'yicha).
        TextField(
          key: const ValueKey('scan-search'),
          controller: _search,
          onChanged: (v) => setState(() => _q = v),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l.scannerHubSearch,
            hintMaxLines: 3,
            prefixIcon: const Icon(AppIcons.search, size: 20),
            suffixIcon: _q.isEmpty
                ? null
                : IconButton(
                    tooltip: l.commonReset,
                    icon: const Icon(AppIcons.close, size: 18),
                    onPressed: () => setState(() {
                      _search.clear();
                      _q = '';
                    }),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
          child: Text(
            l.scannerHubRecent,
            style: theme.textTheme.titleMedium?.copyWith(fontFamily: AppText.display, fontWeight: FontWeight.w700),
          ),
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: EmptyView(icon: AppIcons.duoSearch, message: l.scannerHubNoResults),
          ),
        for (final g in groupScansByDay(items)) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text(scanDayLabel(l, g.day, lang, now), style: header),
          ),
          for (final s in g.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ScanTile(
                key: ValueKey(s.id),
                scan: s,
                onOpen: () => unawaited(_open(context, ref, s)),
                onMenu: () => unawaited(_actions(context, ref, s)),
              ),
            ),
        ],
        const SizedBox(height: 8),
        const ScansPrivacyCard(),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            l.scannerTotal(view.items.length, RecordingText.size(view.totalBytes)),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref, SavedScan s) async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(scansProvider.notifier);
    final file = await ctrl.pdfOf(s.id);
    if (!context.mounted) return;
    if (file == null) {
      showSnack(context, l.scannerMissing);
      unawaited(ctrl.refresh());
      return;
    }
    final name = ScanNames.display(l, s);
    final ok = await ref.read(scanFilesProvider).view(file.path, title: name, fileName: ScanNames.fileName(name));
    if (!ok && context.mounted) showSnack(context, l.scannerOpenFailed);
  }

  Future<void> _actions(BuildContext context, WidgetRef ref, SavedScan s) async {
    final l = AppLocalizations.of(context);
    final act = await showSelectSheet<_Act>(
      context,
      title: ScanNames.display(l, s),
      options: [
        SelectOption(value: _Act.rename, label: l.scannerRename, icon: AppIcons.edit),
        SelectOption(value: _Act.share, label: l.scannerShare, icon: AppIcons.share),
        SelectOption(value: _Act.delete, label: l.scannerPageDelete, icon: AppIcons.delete, destructive: true),
      ],
    );
    if (act == null || !context.mounted) return;
    switch (act) {
      case _Act.rename:
        await _rename(context, ref, s);
      case _Act.share:
        await _share(context, ref, s);
      case _Act.delete:
        await _delete(context, ref, s);
    }
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, SavedScan s) async {
    final l = AppLocalizations.of(context);
    final name = await showScanRenameSheet(context, current: ScanNames.display(l, s));
    if (name == null || !context.mounted) return;
    try {
      await ref.read(scansProvider.notifier).rename(s.id, name);
    } catch (_) {
      if (context.mounted) showSnack(context, l.scannerRenameFailed);
    }
  }

  Future<void> _share(BuildContext context, WidgetRef ref, SavedScan s) async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(scansProvider.notifier);
    final file = await ctrl.pdfOf(s.id);
    if (!context.mounted) return;
    if (file == null) {
      showSnack(context, l.scannerMissing);
      unawaited(ctrl.refresh());
      return;
    }
    final ok = await ref
        .read(scanFilesProvider)
        .share(file.path, fileName: ScanNames.fileName(ScanNames.display(l, s)));
    if (!ok && context.mounted) showSnack(context, l.docFilesShareFailed);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, SavedScan s) async {
    final l = AppLocalizations.of(context);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.delete,
            title: l.scannerDeleteTitle,
            lead: l.scannerDeleteLead,
            danger: true,
            confirmLabel: l.scannerPageDelete,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    try {
      await ref.read(scansProvider.notifier).delete(s.id);
      if (context.mounted) showSnack(context, l.scannerDeleted);
    } catch (_) {
      if (context.mounted) showSnack(context, l.scannerDeleteFailed);
    }
  }
}

/// Yuklanish: ro'yxat shaklidagi skelet (3 ta karta).
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const AppCard(child: Skeleton(height: 44)),
        const SizedBox(height: 20),
        const Skeleton(width: 90, height: 14),
        const SizedBox(height: 10),
        for (var i = 0; i < 3; i++) ...[
          const AppCard(
            child: Row(
              children: [
                Skeleton(width: 52, height: 72, radius: 8),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Skeleton(width: 160, height: 14), SizedBox(height: 8), Skeleton(width: 120, height: 12)],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
