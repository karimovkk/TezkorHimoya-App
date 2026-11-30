import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_quad.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_crop_view.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_preview_bar.dart';

/// Sahifa chetlarini kesish (CamScanner'dagidek, 2026-11-24): asl rasm
/// (galereya suratida — kesilmagani), ustida 4 burchak va 4 tomon tutqichi,
/// ushlanganda lupa. Pastda «Avto» (topilgan chetlar — galereya suratida),
/// «To'liq» (butun rasm), «Burish» va bitta asosiy «Qo'llash». Perspektiva
/// qo'llanganda to'g'rilanadi. Hech narsa o'zgartirilmasa — skaner kesgani
/// qoladi. Qayta ochilsa — oxirgi kesish bilan.
///
/// To'liq ekranli oyna (`fullscreenDialog`): chap chetdan surib yopilmaydi
/// (burchakni surish bilan adashmasin) — yopish "×" bilan.
class ScanCropScreen extends ConsumerStatefulWidget {
  const ScanCropScreen({super.key, required this.pageKey});

  final int pageKey;

  /// Ildiz navigatorida ochadi.
  static Future<void> open(BuildContext context, int pageKey) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => ScanCropScreen(pageKey: pageKey)));

  @override
  ConsumerState<ScanCropScreen> createState() => _ScanCropScreenState();
}

class _ScanCropScreenState extends ConsumerState<ScanCropScreen> with SingleTickerProviderStateMixin {
  late final ReviewPage? _page = ref.read(scanReviewProvider).pageOf(widget.pageKey);
  late final ScanQuad _initial = _page?.cropQuad ?? ScanQuad.full;
  late ScanQuad _quad = _initial;
  late int _turns = _page?.turns ?? 0;

  /// «Avto»/«To'liq»: burchaklar yangi joyga silliq o'tadi.
  late final AnimationController _jump = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  ScanQuad _from = ScanQuad.full;
  ScanQuad _to = ScanQuad.full;

  @override
  void initState() {
    super.initState();
    _jump.addListener(() {
      setState(() => _quad = ScanQuad.lerp(_from, _to, Curves.easeOutCubic.transform(_jump.value)));
    });
  }

  @override
  void dispose() {
    _jump.dispose();
    super.dispose();
  }

  void _moveTo(ScanQuad target) {
    if (reduceMotionOf(context)) {
      _jump.stop();
      setState(() => _quad = target);
      return;
    }
    _from = _quad;
    _to = target;
    _jump.forward(from: 0);
  }

  void _apply(ReviewPage page) {
    var crop = _quad.clamped();
    ScanQuad? result;
    if (page.edit.crop == null && crop.near(_initial)) {
      // O'zgartirilmadi — skaner (yoki galereya) kesgani qoladi.
      result = null;
    } else if (crop.isFull) {
      // Butun rasm: galereya suratida — asli, skanda — o'zi.
      result = page.scan.original == null ? null : ScanQuad.full;
    } else {
      result = crop;
    }
    ref.read(scanReviewProvider.notifier).setCrop(page.key, result, turns: _turns);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final page = _page;
    final desk = DocPalette.desk(cs);
    if (page == null) return Scaffold(backgroundColor: desk, appBar: AppBar());
    final base = page.base;
    final valid = _quad.validOn(Size(base.width.toDouble(), base.height.toDouble()));
    final detected = page.detected;
    final reduce = reduceMotionOf(context);
    return Scaffold(
      backgroundColor: desk,
      appBar: AppBar(
        backgroundColor: desk,
        surfaceTintColor: Colors.transparent,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(l.scannerCropTitle),
        ),
      ),
      body: ScanCropView(
        image: base,
        quad: _quad,
        turns: _turns,
        valid: valid,
        onChanged: (q) {
          _jump.stop();
          setState(() => _quad = q);
        },
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.6,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Yo'riqnoma panelning o'zida (sahifada yolg'iz matn qolmasin); xato bo'lsa — qizil.
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: AnimatedSwitcher(
                    duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
                    child: Text(
                      valid ? l.scannerCropHint : l.scannerCropInvalid,
                      key: ValueKey(valid),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: valid ? cs.onSurfaceVariant : cs.error,
                        fontWeight: valid ? FontWeight.w500 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                ScanPreviewBar(
                  color: cs.surface,
                  actions: [
                    if (detected != null)
                      ScanPreviewAction(
                        icon: AppIcons.scan,
                        label: l.scannerCropAuto,
                        selected: _quad.near(detected, 0.004),
                        onPressed: () => _moveTo(detected),
                      ),
                    ScanPreviewAction(
                      icon: AppIcons.image,
                      label: l.scannerCropFull,
                      selected: _quad.isFull,
                      onPressed: () => _moveTo(ScanQuad.full),
                    ),
                    ScanPreviewAction(
                      icon: AppIcons.rotateRight,
                      label: l.scannerPageRotate,
                      onPressed: () => setState(() => _turns = (_turns + 1) % 4),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: WideButton(
                    label: l.scannerCropApply,
                    icon: AppIcons.check,
                    onPressed: valid ? () => _apply(page) : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
