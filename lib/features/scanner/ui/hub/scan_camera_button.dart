import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Katta dumaloq kamera tugmasi (CamScanner'dagi kabi pastda o'rtada): brend gradienti, ostida yumshoq nur.
/// Sahifa ochilganda ikki marta "to'lqin" tarqatadi, so'ng tinch (kadr so'ralmaydi); bosilsa — biroz
/// kichrayadi. Bosish — oddiy hujjat, bosib turish — skanerlash turini tanlash.
class ScanCameraButton extends StatefulWidget {
  const ScanCameraButton({super.key, required this.onTap, required this.onLongPress});

  final VoidCallback onTap;
  final VoidCallback onLongPress;

  static const size = 72.0;

  @override
  State<ScanCameraButton> createState() => _ScanCameraButtonState();
}

class _ScanCameraButtonState extends State<ScanCameraButton> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  bool _down = false;
  bool _started = false;
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context)) return;
    // Ikki to'lqin va dam — keyin kadr yo'q (taymer sahifa yopilsa bekor qilinadi).
    _delay = Timer(const Duration(milliseconds: 500), () async {
      for (var i = 0; i < 2 && mounted; i++) {
        await _wave.forward(from: 0).orCancel.catchError((_) {});
      }
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    const s = ScanCameraButton.size;
    return Semantics(
      button: true,
      label: l.scannerNew,
      hint: l.scannerHubModesHint,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        onLongPress: () {
          setState(() => _down = false);
          unawaited(HapticFeedback.mediumImpact());
          widget.onLongPress();
        },
        child: SizedBox.square(
          dimension: s + 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _wave,
                builder: (context, _) {
                  final t = Curves.easeOutCubic.transform(_wave.value);
                  if (_wave.value == 0 || _wave.value == 1) return const SizedBox.shrink();
                  return Container(
                    width: s + 40 * t,
                    height: s + 40 * t,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: cs.primary.withValues(alpha: 0.5 * (1 - t)), width: 3),
                    ),
                  );
                },
              ),
              AnimatedScale(
                scale: _down ? 0.92 : 1,
                duration: motionDurationOf(context, const Duration(milliseconds: 120)),
                curve: Curves.easeOut,
                child: Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3D82FF), AppColors.brandBlue, Color(0xFF0040B8)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandBlue.withValues(alpha: 0.35),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(AppIcons.cameraFill, size: 32, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
