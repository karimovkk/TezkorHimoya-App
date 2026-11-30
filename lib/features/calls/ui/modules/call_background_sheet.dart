import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_backdrops.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';

/// "Fon effektlari" oynasini ochadi (qo'ng'iroq ustida, suzuvchi).
Future<void> showCallBackgroundSheet(BuildContext context, {required CallSession session}) =>
    showCallFloatingSheet<void>(context, builder: (_) => CallBackgroundSheet(session: session));

/// Effekt nomi (qatordagi izoh va ekran o'quvchi uchun).
String callBackgroundName(AppLocalizations l, CallBackground b) => switch (b.kind) {
  CallBackgroundKind.none => l.callBackgroundOff,
  CallBackgroundKind.blurLight => l.callBackgroundBlurLightName,
  CallBackgroundKind.blur => l.callBackgroundBlurStrongName,
  CallBackgroundKind.backdrop => l.callBackgroundImageName(_backdropLabel(l, b.backdrop!)),
};

String _backdropLabel(AppLocalizations l, CallBackdrop b) => switch (b) {
  CallBackdrop.studio => l.callBackgroundStudio,
  CallBackdrop.office => l.callBackgroundOffice,
  CallBackdrop.brand => l.callBackgroundBrand,
  CallBackdrop.warm => l.callBackgroundWarm,
};

/// "Fon effektlari" (2026-11-28, egasi: "Google Meet'dagidek fon — xiralashtirish, virtual fon, har xil effektlar"):
/// tepada o'z kamerangiz jonli (effekt darhol ko'rinadi), ostida bir qator izoh, "Xiralashtirish" (Yo'q · Yengil ·
/// Kuchli) va "Fon" (Studiya · Ofis · Ko'k · Iliq). Har karta — kichik ko'rinish: xona yoki fon va oldida odam
/// siluyeti; tanlangani ko'k hoshiya va ✓, qo'llanayotganida aylana. Qatorlar doim to'la (3 va 4 karta).
class CallBackgroundSheet extends ConsumerWidget {
  const CallBackgroundSheet({super.key, required this.session});

  final CallSession session;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final bg = ref.watch(callBackgroundProvider);
    final call = ref.watch(callControllerProvider(session).select((s) => (video: s.localVideo, on: s.camOn)));
    final video = call.on ? call.video : null;

    final String note;
    final bool error;
    if (bg.failed) {
      (note, error) = (l.callBackgroundFailed, true);
    } else if (video == null) {
      (note, error) = (l.callBackgroundCameraOff, false);
    } else if (!bg.front) {
      (note, error) = (l.callBackgroundBackCamera, false);
    } else if (bg.selected.isNone) {
      (note, error) = (l.callBackgroundHint, false);
    } else {
      (note, error) = (l.callBackgroundPrivate, false);
    }

    void pick(CallBackground b) {
      if (bg.busy != null || (b == bg.selected && !bg.failed)) return;
      unawaited(HapticFeedback.selectionClick());
      unawaited(ref.read(callBackgroundProvider.notifier).select(b));
    }

    Widget tile(CallBackground b, String label) => _EffectTile(
      key: ValueKey('call-bg-${b.id}'),
      effect: b,
      label: label,
      semanticLabel: callBackgroundName(l, b),
      selected: bg.selected == b,
      busy: bg.busy == b,
      onTap: () => pick(b),
    );

    final previewHeight = math.min(220.0, MediaQuery.sizeOf(context).height * 0.27);
    return CallFloatingSheet(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CallSheetHeader(l.callBackgroundTitle),
            const SizedBox(height: 14),
            Center(
              child: _Preview(video: video, height: previewHeight),
            ),
            const SizedBox(height: 10),
            _Note(
              text: note,
              error: error,
              all: [
                l.callBackgroundHint,
                l.callBackgroundPrivate,
                l.callBackgroundCameraOff,
                l.callBackgroundBackCamera,
                l.callBackgroundFailed,
              ],
            ),
            const SizedBox(height: 14),
            _SectionTitle(l.callBackgroundBlurSection),
            const SizedBox(height: 8),
            _TileRow(
              gap: _gap,
              children: [
                tile(CallBackground.none, l.callBackgroundNone),
                tile(CallBackground.blurLight, l.callBackgroundBlurLight),
                tile(CallBackground.blur, l.callBackgroundBlurStrong),
              ],
            ),
            const SizedBox(height: 16),
            _SectionTitle(l.callBackgroundImageSection),
            const SizedBox(height: 8),
            _TileRow(
              gap: _gap,
              children: [for (final b in CallBackdrop.values) tile(CallBackground.image(b), _backdropLabel(l, b))],
            ),
          ],
        ),
      ),
    );
  }
}

/// O'z kamerangiz (ko'zgudagidek) — effekt shu yerda darhol ko'rinadi. Kamera o'chiq — belgi.
class _Preview extends StatelessWidget {
  const _Preview({required this.video, required this.height});

  final lk.VideoTrack? video;
  final double height;

  @override
  Widget build(BuildContext context) {
    final track = video;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        key: const ValueKey('call-bg-preview'),
        height: height,
        width: height * 3 / 4,
        child: track == null
            ? ColoredBox(
                color: AppColors.callOnDark.withValues(alpha: 0.07),
                child: Center(
                  child: Icon(AppIcons.videoOff, size: 34, color: AppColors.callOnDark.withValues(alpha: 0.55)),
                ),
              )
            : ExcludeSemantics(child: CallVideoView(track: track)),
      ),
    );
  }
}

/// Izoh: holat almashganda yumshoq so'nib almashadi. Joy eng uzun izohga ko'ra oldindan olinadi — matn
/// 1 qatordan 2 qatorga o'tganda oyna sakramaydi.
class _Note extends StatelessWidget {
  const _Note({required this.text, required this.error, required this.all});

  final String text;
  final bool error;

  /// Chiqishi mumkin bo'lgan hamma izohlar (joy shulardan eng balandiga).
  final List<String> all;

  @override
  Widget build(BuildContext context) {
    final motion = reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 200);
    final normal = CallSheetText.small(alpha: 0.7);
    final failed = CallSheetText.small(alpha: 1, color: AppColors.callDecline);
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        for (final t in {...all, text})
          ExcludeSemantics(
            excluding: t != text,
            child: AnimatedOpacity(
              duration: motion,
              opacity: t == text ? 1 : 0,
              child: Text(t, textAlign: TextAlign.center, style: t == text && error ? failed : normal),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: CallSheetText.small(alpha: 0.92).copyWith(fontWeight: FontWeight.w600, fontSize: 15)),
  );
}

/// Teng enli kartalar qatori (balandligi bir xil — 4 kartali qatordagi kvadrat).
class _TileRow extends StatelessWidget {
  const _TileRow({required this.children, required this.gap});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (i, c) in children.indexed) ...[if (i > 0) SizedBox(width: gap), Expanded(child: c)],
    ],
  );
}

class _EffectTile extends StatelessWidget {
  const _EffectTile({
    super.key,
    required this.effect,
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.busy,
    required this.onTap,
  });

  final CallBackground effect;
  final String label;
  final String semanticLabel;
  final bool selected;
  final bool busy;
  final VoidCallback onTap;

  /// Karta balandligi — torroq qatorda ham (320 pt) 48 pt dan kichik emas.
  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    final blue = AppColors.dark.primary;
    final radius = BorderRadius.circular(16);
    final motion = reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 180);
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
        children: [
          PressScale(
            child: GestureDetector(
              onTap: onTap,
              child: AnimatedContainer(
                duration: motion,
                height: height,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18.5),
                  border: Border.all(color: selected ? blue : AppColors.callOnDark.withValues(alpha: 0.1), width: 2.5),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: CallEffectThumbPainter(effect)),
                      if (busy)
                        ColoredBox(
                          color: AppColors.callShade.withValues(alpha: 0.45),
                          child: const Center(
                            child: SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.callOnDark),
                            ),
                          ),
                        )
                      else if (selected)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(color: blue, shape: BoxShape.circle),
                            child: const Icon(AppIcons.check, size: 12, color: AppColors.callOnDark),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          FitText(
            label,
            textAlign: TextAlign.center,
            minScale: 0.6,
            style: CallSheetText.small(alpha: selected ? 1 : 0.72)
                .copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// Karta ko'rinishi: xona (xiralashtirish — o'sha xona xira) yoki fon, oldida odam siluyeti.
class CallEffectThumbPainter extends CustomPainter {
  CallEffectThumbPainter(this.effect);

  final CallBackground effect;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (effect.kind) {
      case CallBackgroundKind.none:
        paintCallRoom(canvas, size);
      case CallBackgroundKind.blurLight || CallBackgroundKind.blur:
        final sigma = size.shortestSide * (effect.kind == CallBackgroundKind.blur ? 0.09 : 0.035);
        canvas.saveLayer(rect, Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma));
        paintCallRoom(canvas, size);
        canvas.restore();
      case CallBackgroundKind.backdrop:
        paintCallBackdrop(canvas, size, effect.backdrop!);
    }
    paintCallSilhouette(canvas, size);
  }

  @override
  bool shouldRepaint(CallEffectThumbPainter old) => old.effect != effect;
}
