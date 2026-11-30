// Qo'ng'iroq ekranlari — v1 prototipi: kiruvchi qo'ng'iroq (to'liq ekran).
//
// iPhone'dagidek: tepada katta avatar (jiringlaganda uzluksiz puls), katta ism,
// "Tezkor Himoya · audio qo'ng'iroq"; pastda chapda qizil "Rad etish", o'ngda
// yashil "Qabul qilish". Ustida kichik tugmalar: "Xabar" — rad etib, chatga
// qisqa javob; video qo'ng'iroqda yana "Kamerasiz" — faqat ovoz bilan qabul
// ("Rad etish" ustida — rad etish turi, "Qabul qilish" ustida — qabul turi).
import 'package:material_ui/material_ui.dart';

import 'v1_data.dart';
import 'v1_kit.dart';
import 'v1_text.dart';

class CallV1Incoming extends StatelessWidget {
  const CallV1Incoming({
    super.key,
    this.video = false,
    this.name = CallV1Data.lawyer,
    this.letters = CallV1Data.lawyerLetters,
    this.overlay,
  });

  final bool video;
  final String name;
  final String letters;

  /// Ekran ustidagi oyna ("Xabar" — tayyor javoblar).
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final compact = MediaQuery.sizeOf(context).height < 830;
    Widget small(String label, IconData icon) => CallV1RoundButton(label: label, icon: icon, size: 54, iconSize: 24);
    return Stack(
      fit: StackFit.expand,
      children: [
        const CallV1Background(glowAt: Alignment(0, -0.5)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                SizedBox(height: compact ? 20 : 34),
                CallV1Avatar(letters: letters, rings: CallV1Rings.pulse),
                const SizedBox(height: 10),
                CallV1Name(name, size: compact ? 32 : 34),
                const SizedBox(height: 10),
                CallV1KindLine(text: t.kind(video: video)),
                const Spacer(),
                if (video)
                  Row(
                    children: [
                      Expanded(child: Center(child: small(t.message, CallV1Icons.chat))),
                      Expanded(child: Center(child: small(t.noCamera, CallV1Icons.videoOff))),
                    ],
                  )
                else
                  small(t.message, CallV1Icons.chat),
                SizedBox(height: compact ? 26 : 34),
                Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: CallV1RoundButton(
                          label: t.decline,
                          kind: CallV1Kind.decline,
                          size: 78,
                          glyph: const CallV1HangUpIcon(size: 36, color: CallV1Colors.white),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: CallV1RoundButton(
                          label: t.accept,
                          kind: CallV1Kind.accept,
                          size: 78,
                          icon: video ? CallV1Icons.video : CallV1Icons.phone,
                          iconSize: 36,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 22 : 30),
              ],
            ),
          ),
        ),
        ?overlay,
      ],
    );
  }
}
