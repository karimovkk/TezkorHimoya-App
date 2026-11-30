// Qo'ng'iroq ekranlari — v1, egasi tanlagan "iPhone" uslubida (PROTOTIP,
// 2026-11-21):
//   flutter test test_preview/variants/call_v1_preview_test.dart
//   → build/previews/call_v1/{393,375}_*.png
//
// Ilova kodi o'zgartirilmaydi: sahifalar `call_v1/` da statik vidjetlar
// (haqiqiy shriftlar, logo va rasmlar; vaqt va ma'lumot qotirilgan). Tarmoq
// yo'q. Status bar, Dynamic Island / "qosh" va uy chizig'i — faqat rasm
// ramkasi ([CallV1Frame]), ilova emas.
//
// Umumiy rasm (montaj): build/previews/call_v1/overview.png (bir qator, 17
// ekran) va overview_2rows.png (ikki qator) — bu test tugagach `montage`
// vositasi bilan 393_*.png lardan yig'iladi (tartib: kiruvchi → banner →
// chiquvchi → suhbat → tugash → chat → yozib olish → qo'shimchalar).
//
// Tekshiruv: 393 va 375 pt, 375 da matn ×1,3 (uzun ism ham) va ruscha —
// sig'masa (overflow) test yiqiladi.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../preview_harness.dart';
import 'call_v1/v1_active.dart';
import 'call_v1/v1_data.dart';
import 'call_v1/v1_incoming.dart';
import 'call_v1/v1_kit.dart';
import 'call_v1/v1_light.dart';
import 'call_v1/v1_sheets.dart';
import 'call_v1/v1_video.dart';

const _dir = 'call_v1';

/// Daraxt yopiladi (keyingi rasmga eski holat o'tmasin).
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Bitta rasm: [page] qurilma ramkasida, `build/previews/call_v1/<tag>_<name>.png`.
Future<void> _shot(
  WidgetTester tester,
  CallV1Device device,
  String name,
  Widget page, {
  bool light = false,
  String time = '14:05',
  double textScale = 1,
  String lang = 'uz',
}) async {
  await savePreview(
    tester,
    '$_dir/${device.tag}_$name',
    CallV1Frame(device: device, light: light, time: time, child: page),
    size: device.size,
    dark: !light,
    textScale: textScale,
    lang: lang,
  );
  await _close(tester);
}

/// Hamma asosiy ekranlar bitta qurilmada (tartib — montajdagi tartib).
Future<void> _all(
  WidgetTester tester,
  CallV1Device d, {
  double textScale = 1,
  String lang = 'uz',
  String tag = '',
}) async {
  Future<void> shot(String name, Widget page, {bool light = false, String time = '14:05'}) =>
      _shot(tester, d, '$tag$name', page, light: light, time: time, textScale: textScale, lang: lang);

  await shot('01_incoming_audio', const CallV1Incoming());
  await shot('02_incoming_video', const CallV1Incoming(video: true));
  await shot('03_banner', const CallV1ChatList(banner: CallV1Banner()), light: true);
  await shot('04_outgoing', const CallV1AudioCall(phase: CallV1Phase.calling, elapsed: Duration.zero));
  await shot('05_live_audio', const CallV1AudioCall(speakerOn: true), time: '14:09');
  await shot('06_audio_route', const CallV1AudioCall(headset: true, overlay: CallV1RouteSheet()), time: '14:09');
  await shot('07_live_video', const CallV1VideoCall(), time: '14:09');
  await shot('08_reconnecting', const CallV1AudioCall(phase: CallV1Phase.reconnecting, speakerOn: true), time: '14:09');
  await shot(
    '09_ended',
    const CallV1AudioCall(phase: CallV1Phase.ended, elapsed: CallV1Data.ended),
    time: '14:18',
  );
  await shot('10_chat_missed', const CallV1ChatRoom(), light: true, time: '14:07');
  // Quloqchin (AirPods) ulangan: "Karnay" o'rnida "Ovoz" — shu yerda ko'rinadi.
  await shot('11_recording', const CallV1AudioCall(headset: true, recording: true), time: '14:09');
  await shot('12_consent', const CallV1AudioCall(speakerOn: true, overlay: CallV1ConsentSheet()), time: '14:09');
  await shot(
    '13_consent_lawyer',
    const CallV1AudioCall(
      name: CallV1Data.client,
      letters: CallV1Data.clientLetters,
      speakerOn: true,
      overlay: CallV1ConsentSheet(lawyer: true),
    ),
    time: '14:09',
  );
  await shot('14_minimized', const CallV1ChatList(pill: CallV1BackPill()), light: true, time: '14:12');
  await shot('15_second_call', const CallV1AudioCall(speakerOn: true, top: CallV1SecondCall()), time: '14:11');
  await shot('16_time_left', const CallV1AudioCall(speakerOn: true, left: CallV1Data.left), time: '14:09');
  await shot('17_quick_reply', const CallV1Incoming(overlay: CallV1QuickReplySheet()));
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('call v1 · 393', (tester) => _all(tester, CallV1Device.pro));
  testWidgets('call v1 · 375', (tester) => _all(tester, CallV1Device.mini));

  // Kesilmasligini tekshirish: 375 pt, matn ×1,3, uzun ism va ruscha (eng
  // uzun yozuvlar). Xato (overflow) bo'lsa test yiqiladi.
  testWidgets('call v1 · 375 · matn ×1,3', (tester) async {
    await _shot(
      tester,
      CallV1Device.mini,
      'x1_incoming_long_x13',
      const CallV1Incoming(name: CallV1Data.longName, letters: CallV1Data.longLetters),
      textScale: 1.3,
    );
    await _all(tester, CallV1Device.mini, textScale: 1.3, tag: 'x13_');
  });
  testWidgets('call v1 · 375 · ru', (tester) => _all(tester, CallV1Device.mini, lang: 'ru', tag: 'ru_'));
}
