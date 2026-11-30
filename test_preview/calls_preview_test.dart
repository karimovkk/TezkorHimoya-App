// Qo'ng'iroq bo'laklari (to'plam): flutter test test_preview/calls_preview_test.dart
//   → build/previews/calls_kit.png
// To'liq ekranlar — `call_screens_preview_test.dart` (build/previews/call_*.png).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_room_buttons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_time_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_notice.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_pulse.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/waiting_call_capsule.dart';

import 'preview_harness.dart';

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('calls kit', (tester) async {
    final waiting = WaitingCall(
      call: IncomingCall.fromJson(const {
        'room_id': 'room-2',
        'call_id': 'call-2',
        'call_type': 'video',
        'caller_name': 'Aziz Karimov',
      }),
      since: DateTime(2026, 11, 21, 14, 11),
    );
    await savePreview(
      tester,
      'calls_kit',
      Builder(
        builder: (context) => MediaQuery(
          // Halqalar — harakatsiz kadr.
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: Material(
            color: AppColors.callShade,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CallBackdrop(),
                SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        children: [
                          CallAvatar(name: 'Dilnoza Rahimova', size: 64, rings: RingStyle.pulse),
                          CallAvatar(name: 'Dilnoza Rahimova', size: 64, rings: RingStyle.waves),
                          CallAvatar(name: 'Dilnoza Rahimova', size: 64, rings: RingStyle.dashed),
                          CallAvatar(name: 'Dilnoza Rahimova', size: 64, dim: true),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        runSpacing: 12,
                        children: [
                          for (final k in CallButtonKind.values)
                            RingActionButton(
                              label: k.name,
                              icon: k == CallButtonKind.accept ? AppIcons.callFill : AppIcons.callMicOff,
                              glyph: k == CallButtonKind.decline ? const CallHangUpGlyph(size: 26) : null,
                              kind: k,
                              size: 56,
                              onPressed: k == CallButtonKind.off ? null : () {},
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Center(
                        child: CallNotice(icon: AppIcons.personFill, text: "Aziz Karimov qo'shildi"),
                      ),
                      const SizedBox(height: 16),
                      WaitingCallCapsule(waiting: waiting, onDecline: () {}, onAccept: () {}),
                      const SizedBox(height: 12),
                      WaitingCallCapsule(waiting: waiting.copyWith(busy: true), onDecline: () {}, onAccept: () {}),
                      // Modullar (2026-11-23): "Yana", o'qilmagan xabarlar soni,
                      // qolgan vaqt (oddiy, oz qoldi — qizil, pauza).
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          CallMoreButton(label: 'Yana', onTap: () {}),
                          CallMoreButton(label: 'Yana', onTap: () {}, onVideo: true),
                          RingActionButton(
                            label: 'Chat',
                            glyph: const CallBadgedIcon(
                              icon: AppIcons.chatFill,
                              count: 3,
                              size: 22,
                              color: AppColors.callOnDark,
                            ),
                            size: 56,
                            onPressed: () {},
                          ),
                          RingActionButton(
                            label: 'Chat',
                            glyph: const CallBadgedIcon(
                              icon: AppIcons.chatFill,
                              count: 12,
                              size: 22,
                              color: AppColors.callOnDark,
                            ),
                            size: 56,
                            onPressed: () {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (final clock in [
                        CallClock(timed: true, endsAt: DateTime.now().add(const Duration(minutes: 12, seconds: 34))),
                        CallClock(timed: true, endsAt: DateTime.now().add(const Duration(seconds: 95))),
                        const CallClock(timed: true, paused: true, frozenLeft: 250),
                      ])
                        Center(
                          child: CallTimeLeftText(
                            clock: clock,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17, color: AppColors.callOnDark),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      dark: true,
    );
    expect(tester.takeException(), isNull);
  });
}
