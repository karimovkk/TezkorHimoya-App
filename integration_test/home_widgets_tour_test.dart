// Bosh ekran va ekran qulfi vidjetlari maketlari (iOS simulyatori, DEBUG):
//
//   tool/design_tour.sh integration_test/home_widgets_tour_test.dart img-live
//
// Ilova kengaytmadagi vidjet ko'rinishlarini (`ios/TezkorLiveActivity/
// HomeWidgetViews.swift`) PNG qiladi (`WidgetPreviews`, kanal `tezkor/launch`
// → `debugRenderWidgets`): har til (uz, ru, en) uchun bitta varaq — kichik va
// o'rta vidjet iPhone SE va Pro Max o'lchamida (yorug', qorong'i, "tusli") va
// ekran qulfi vidjetlari. Skript ularni `img-live/41_vidjetlar/` ga oladi.
// Tarmoq yo'q, ilova ishga tushirilmaydi (faqat iOS kanali).
import 'dart:io' show Platform;

import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('vidjet maketlari', (tester) async {
    if (!Platform.isIOS) return;
    final paths = await const MethodChannel('tezkor/launch').invokeListMethod<String>('debugRenderWidgets');
    for (final p in paths ?? const <String>[]) {
      _say('PREVIEW:$p');
    }
    expect(paths, hasLength(3));
    _say('PULL:41_vidjetlar');
    await _wait(2500);
  });
}
