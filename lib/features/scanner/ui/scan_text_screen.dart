import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/loading_view.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_files.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_tool_glyph.dart';

/// "Matnni olish" (CamScanner'dagi OCR, 2026-11-24): sahifadagi matn — iPhone'da
/// telefonning o'zida (Apple Vision), internetsiz. Matnni belgilab olish,
/// pastda «Nusxa olish» (asosiy) va «Ulashish». Matn hech qayerda saqlanmaydi.
/// 4 holat: o'qilmoqda, xato ("Qayta urinish"), matn yo'q, matn.
class ScanTextScreen extends ConsumerStatefulWidget {
  const ScanTextScreen({super.key, required this.pageKey});

  final int pageKey;

  static Future<void> open(BuildContext context, int pageKey) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => ScanTextScreen(pageKey: pageKey)));

  @override
  ConsumerState<ScanTextScreen> createState() => _ScanTextScreenState();
}

class _ScanTextScreenState extends ConsumerState<ScanTextScreen> {
  String? _text;
  bool _failed = false;
  bool _reading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    final page = ref.read(scanReviewProvider).pageOf(widget.pageKey);
    if (page == null) return;
    setState(() {
      _reading = true;
      _failed = false;
    });
    try {
      final text = await ref.read(scanTextReaderProvider).read(page.image.path, turns: page.turns);
      if (!mounted) return;
      setState(() {
        _text = text;
        _reading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _reading = false;
      });
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showSnack(context, AppLocalizations.of(context).scannerTextCopied);
  }

  Future<void> _share(String text) async {
    final ok = await ref.read(scanFilesProvider).shareText(text);
    if (!ok && mounted) showSnack(context, AppLocalizations.of(context).docFilesShareFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = _text ?? '';
    final Widget body;
    if (_reading) {
      body = LoadingView(message: l.scannerTextReading);
    } else if (_failed) {
      body = EmptyView(
        icon: AppIcons.duoWarning,
        message: l.scannerTextFailed,
        action: WideButton(label: l.commonRetry, icon: AppIcons.refresh, onPressed: () => unawaited(_read())),
      );
    } else if (text.isEmpty) {
      body = EmptyView(icon: AppIcons.duoSearch, title: l.scannerTextEmpty, message: l.scannerTextEmptyHint);
    } else {
      body = ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          FadeSlideIn(
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Kartaning boshi: belgi va bitta eslatma (alohida suzib yurgan matn yo'q).
                  Row(
                    children: [
                      ScanGlyphIcon(ScanGlyph.text, color: cs.primary, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.scannerTextNote,
                          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
                  ),
                  SelectableText(text, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(l.scannerTextTitle),
        ),
      ),
      body: body,
      bottomNavigationBar: text.isEmpty || _reading || _failed
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface,
                border: Border(top: BorderSide(color: cs.outlineVariant)),
              ),
              child: SafeArea(
                top: false,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.6,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      children: [
                        Tooltip(
                          message: l.scannerShare,
                          child: SizedBox.square(
                            dimension: 52,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size.square(52),
                              ),
                              onPressed: () => unawaited(_share(text)),
                              child: Icon(AppIcons.share, size: 22, color: cs.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: WideButton(
                            label: l.scannerTextCopy,
                            icon: AppIcons.copy,
                            onPressed: () => unawaited(_copy(text)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
