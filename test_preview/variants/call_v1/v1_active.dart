// Qo'ng'iroq ekranlari — v1 prototipi: audio qo'ng'iroq (chiquvchi, davom
// etayotgan, qayta ulanish, tugagan).
//
// Hamma holatda joylashuv bir xil (holat almashganda hech narsa sakramaydi):
// tepada avatar, katta ism va holat qatori (taymer), pastda iPhone'dagidek
// 2 × 3 katak — Karnay · Video · Ovozsiz / Chat · TUGATISH · Kichraytirish.
// Tanlangan (yoqilgan) tugma — oq doira, qora belgi.
import 'package:material_ui/material_ui.dart';

import 'v1_data.dart';
import 'v1_kit.dart';
import 'v1_text.dart';

enum CallV1Phase {
  /// Chaqirilmoqda (chaqiruvchi gudokni eshitadi).
  calling,

  /// Suhbat davom etmoqda.
  live,

  /// Internet uzildi — aloqa tiklanmoqda.
  reconnecting,

  /// Qo'ng'iroq tugadi (1,5 s ko'rinib, o'zi yopiladi).
  ended,
}

class CallV1AudioCall extends StatelessWidget {
  const CallV1AudioCall({
    super.key,
    this.phase = CallV1Phase.live,
    this.name = CallV1Data.lawyer,
    this.letters = CallV1Data.lawyerLetters,
    this.elapsed = CallV1Data.live,
    this.speakerOn = false,
    this.muted = false,
    this.headset = false,
    this.recording = false,
    this.overlay,
    this.top,
    this.left,
  });

  final CallV1Phase phase;
  final String name;
  final String letters;
  final Duration elapsed;
  final bool speakerOn;
  final bool muted;

  /// Bluetooth quloqchin ulangan: "Karnay" o'rnida "Ovoz" (tanlov oynasi).
  final bool headset;

  /// Tepada "● Yozib olinmoqda".
  final bool recording;

  /// Ekran ustidagi oyna (ovoz chiqishi, rozilik).
  final Widget? overlay;

  /// Tepadagi qo'shimcha (masalan, ikkinchi qo'ng'iroq kapsulasi).
  final Widget? top;

  /// Vaqti cheklangan qo'ng'iroq (Tezkor — 30 daqiqa, uchrashuvlar): qolgan
  /// vaqt taymer ostida chip bo'lib turadi (2 daqiqa qolganda — oq, tebranish).
  final Duration? left;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final compact = MediaQuery.sizeOf(context).height < 830;
    final safeTop = MediaQuery.paddingOf(context).top;
    final ended = phase == CallV1Phase.ended;
    final rings = switch (phase) {
      CallV1Phase.calling => CallV1Rings.waves,
      CallV1Phase.reconnecting => CallV1Rings.dashed,
      _ => CallV1Rings.none,
    };
    final route = headset
        ? CallV1Control(t.audioOut, icon: CallV1Icons.headphones, kind: CallV1Kind.selected)
        : CallV1Control(t.speaker, icon: CallV1Icons.speaker, kind: speakerOn ? CallV1Kind.selected : CallV1Kind.glass);
    return Stack(
      fit: StackFit.expand,
      children: [
        CallV1Background(dim: ended),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                SizedBox(height: compact ? 20 : 34),
                Opacity(
                  opacity: phase == CallV1Phase.reconnecting ? 0.62 : 1,
                  child: CallV1Avatar(letters: letters, rings: rings, dim: ended),
                ),
                const SizedBox(height: 10),
                CallV1Name(name, size: compact ? 32 : 34),
                const SizedBox(height: 8),
                _Status(phase: phase, elapsed: elapsed),
                if (left != null && phase == CallV1Phase.live) ...[
                  const SizedBox(height: 12),
                  CallV1Pill(text: t.timeLeft(callV1Clock(left!)), icon: CallV1Icons.timer),
                ],
                const Spacer(),
                CallV1Grid(
                  dim: ended,
                  top: [
                    route,
                    CallV1Control(t.video, icon: CallV1Icons.video),
                    CallV1Control(
                      t.muted,
                      icon: CallV1Icons.micOff,
                      kind: muted ? CallV1Kind.selected : CallV1Kind.glass,
                    ),
                  ],
                  bottom: [
                    CallV1Control(t.chat, icon: CallV1Icons.chat),
                    CallV1Control(
                      t.end,
                      kind: ended ? CallV1Kind.off : CallV1Kind.decline,
                      glyph: CallV1HangUpIcon(size: 34, color: CallV1Colors.white.withValues(alpha: ended ? 0.7 : 1)),
                    ),
                    CallV1Control(t.minimize, icon: CallV1Icons.minimize),
                  ],
                ),
                SizedBox(height: compact ? 24 : 34),
              ],
            ),
          ),
        ),
        if (recording)
          Positioned(
            top: safeTop + (compact ? 4 : 2),
            left: 0,
            right: 0,
            child: Center(
              child: CallV1Pill(text: t.recording, dot: CallV1Colors.rec),
            ),
          ),
        // Ikkinchi qo'ng'iroq: hozirgisi biroz xiralashadi — qaror kartada.
        if (top != null) ...[
          ColoredBox(color: CallV1Colors.black.withValues(alpha: 0.38)),
          Positioned(top: safeTop + 4, left: 8, right: 8, child: top!),
        ],
        ?overlay,
      ],
    );
  }
}

/// Ism ostidagi holat qatori.
class _Status extends StatelessWidget {
  const _Status({required this.phase, required this.elapsed});

  final CallV1Phase phase;
  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final style = CallV1Type.status();
    Widget line(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: style.color),
        const SizedBox(width: 7),
        Flexible(
          child: Text(text, style: style, textAlign: TextAlign.center),
        ),
      ],
    );
    return switch (phase) {
      // Gudok belgisi (karnay to'lqinlari) gudok ritmida yonib-o'chadi.
      CallV1Phase.calling => line(CallV1Icons.speakerWaves, t.calling),
      CallV1Phase.live => Text(callV1Clock(elapsed), style: style),
      CallV1Phase.reconnecting => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          line(CallV1Icons.offline, t.reconnecting),
          const SizedBox(height: 4),
          Text(t.reconnectingHint, textAlign: TextAlign.center, style: CallV1Type.status(alpha: 0.5, size: 14)),
        ],
      ),
      CallV1Phase.ended => Text(
        t.ended(callV1Clock(elapsed)),
        textAlign: TextAlign.center,
        style: CallV1Type.status(alpha: 0.62),
      ),
    };
  }
}

/// Qo'ng'iroq paytida ikkinchi qo'ng'iroq (band holat): tepada qora karta —
/// kim qo'ng'iroq qilyapti va ikki teng tugma: qizil "Rad etish", yashil
/// "Qabul qilish · hozirgisi tugaydi" (hozirgisi tugab, yangisi ulanadi).
class CallV1SecondCall extends StatelessWidget {
  const CallV1SecondCall({super.key, this.name = CallV1Data.client, this.letters = CallV1Data.clientLetters});

  final String name;
  final String letters;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: CallV1Colors.banner,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: CallV1Colors.white.withValues(alpha: 0.08), width: 0.8),
          boxShadow: [
            BoxShadow(color: CallV1Colors.black.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CallV1Avatar(letters: letters, size: 44, reserve: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: CallV1Type.button().copyWith(fontSize: 17)),
                      const SizedBox(height: 1),
                      CallV1KindLine(
                        text: t.secondCall,
                        align: TextAlign.start,
                        style: CallV1Type.status(alpha: 0.7, size: 13.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: CallV1PillButton(
                      label: t.decline,
                      color: CallV1Colors.decline,
                      glyph: const CallV1HangUpIcon(size: 20, color: CallV1Colors.white),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CallV1PillButton(
                      label: t.accept,
                      sub: t.endsCurrent,
                      color: CallV1Colors.accept,
                      glyph: const Icon(CallV1Icons.phone, size: 19, color: CallV1Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
