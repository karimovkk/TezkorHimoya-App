// Qo'ng'iroq ekranlari — v1 prototipi: video qo'ng'iroq.
//
// Suhbatdosh videosi butun ekranda; tepada ism va taymer (ostida yengil soya —
// har qanday kadrda o'qiladi), chapda "Kichraytirish", o'ngda "Chat"; o'z
// kamerangiz — burchaklari yumaloq kichik oyna (sudrab istalgan burchakka
// qo'yiladi); pastda "shisha" panel: Kamerani almashtirish · Kamera · Ovozsiz ·
// Karnay · Tugatish (faqat belgi — ekranni to'smasin; nomlar ekran o'quvchida).
//
// Kadrlar o'rnida bosh sahifa banneridagi rasm bo'laklari (faqat ko'rinish uchun).
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';

import 'v1_data.dart';
import 'v1_kit.dart';
import 'v1_text.dart';

const _frames = 'assets/images/banners/lawyers.jpg';
const _framesSize = Size(1200, 400);

/// Suhbatdosh (advokat) kadri.
const _remote = Rect.fromLTWH(905, 0, 186, 400);

/// O'z kamerangiz kadri (3:4).
const _self = Rect.fromLTWH(704, 2, 180, 240);

class CallV1VideoCall extends StatelessWidget {
  const CallV1VideoCall({
    super.key,
    this.name = CallV1Data.lawyer,
    this.elapsed = CallV1Data.live,
    this.recording = false,
  });

  final String name;
  final Duration elapsed;
  final bool recording;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final pad = MediaQuery.paddingOf(context);
    const panel = 78.0;
    final panelBottom = pad.bottom + 6;
    final shadow = [Shadow(color: CallV1Colors.black.withValues(alpha: 0.45), blurRadius: 12)];
    Widget topButton(IconData icon, String label) => Semantics(
      button: true,
      label: label,
      child: ClipOval(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            color: CallV1Colors.black.withValues(alpha: 0.24),
            child: Icon(icon, size: 22, color: CallV1Colors.white),
          ),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: CallV1Colors.black),
        const CallV1Crop(asset: _frames, imageSize: _framesSize, src: _remote),
        // Tepada va pastda yengil soya: oq yozuv va tugmalar har kadrda ko'rinadi.
        Align(
          alignment: Alignment.topCenter,
          child: Container(
            height: pad.top + 130,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [CallV1Colors.black.withValues(alpha: 0.5), CallV1Colors.black.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: 240,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [CallV1Colors.black.withValues(alpha: 0), CallV1Colors.black.withValues(alpha: 0.5)],
              ),
            ),
          ),
        ),
        Positioned(
          top: pad.top + 6,
          left: 14,
          right: 14,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              topButton(CallV1Icons.minimize, t.minimize),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    children: [
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppText.display,
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          color: CallV1Colors.white,
                          shadows: shadow,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        callV1Clock(elapsed),
                        style: CallV1Type.status(alpha: 0.86, size: 15).copyWith(shadows: shadow),
                      ),
                      if (recording) ...[
                        const SizedBox(height: 8),
                        CallV1Pill(text: t.recording, dot: CallV1Colors.rec),
                      ],
                    ],
                  ),
                ),
              ),
              topButton(CallV1Icons.chat, t.chat),
            ],
          ),
        ),
        // O'z kamerangiz: burchaklari yumaloq, oq hoshiya va soya.
        Positioned(
          right: 14,
          bottom: panelBottom + panel + 14,
          width: 106,
          height: 142,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: CallV1Colors.black.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const CallV1Crop(asset: _frames, imageSize: _framesSize, src: _self),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: CallV1Colors.white.withValues(alpha: 0.28), width: 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: panelBottom,
          height: panel,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(panel / 2),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: CallV1Colors.black.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(panel / 2),
                  border: Border.all(color: CallV1Colors.white.withValues(alpha: 0.12), width: 0.8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    CallV1RoundButton(
                      label: t.switchCamera,
                      icon: CallV1Icons.flip,
                      size: 54,
                      iconSize: 25,
                      showLabel: false,
                    ),
                    CallV1RoundButton(
                      label: t.cameraOff,
                      icon: CallV1Icons.video,
                      size: 54,
                      iconSize: 25,
                      showLabel: false,
                    ),
                    CallV1RoundButton(
                      label: t.muted,
                      icon: CallV1Icons.micOff,
                      size: 54,
                      iconSize: 25,
                      showLabel: false,
                    ),
                    CallV1RoundButton(
                      label: t.speaker,
                      icon: CallV1Icons.speaker,
                      kind: CallV1Kind.selected,
                      size: 54,
                      iconSize: 25,
                      showLabel: false,
                    ),
                    CallV1RoundButton(
                      label: t.end,
                      kind: CallV1Kind.decline,
                      size: 54,
                      showLabel: false,
                      glyph: const CallV1HangUpIcon(size: 26, color: CallV1Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
