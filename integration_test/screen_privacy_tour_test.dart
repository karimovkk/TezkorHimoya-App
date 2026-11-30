// Ekran himoyasi (hujjat namunasi) iOS simulyatorida:
//
//   tool/design_tour.sh integration_test/screen_privacy_tour_test.dart img-live
//
// Haqiqiy ilova (soxta sessiya va hujjatlar, tarmoq yo'q — `127.0.0.1:9`):
// shablon sahifasi ochiladi → native himoyalangan qatlam o'rnatilgani, joyida
// va siljimagani tekshiriladi (`debugState`, faqat DEBUG), ekran rasmi olinadi
// (simulyatorda bo'sh chiqishi kafolat emas — himoyani faqat haqiqiy qurilma
// isbotlaydi); sahifadan chiqqach qatlam asl holiga qaytgani tekshiriladi.
// Himoya bu yerda doim yoqiq (sayohatdagi `SCREEN_PRIVACY` qiymatidan qat'i nazar).
import 'dart:async';

import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_channel.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_controller.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/documents_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('hujjat namunasi faqat himoyalangan qatlamda', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
          ...documentsPreviewOverrides(),
          screenPrivacyChannelProvider.overrideWithValue(ScreenPrivacyChannel(enabled: true)),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await _wait(4000);
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    final router = container.read(routerProvider);
    const native = MethodChannel('tezkor/screen_privacy');
    Future<Map<String, Object?>> nativeState() async =>
        await native.invokeMapMethod<String, Object?>('debugState') ?? const {};

    final before = await nativeState();
    _say('STATE_BEFORE:$before');
    _say('SHOT:43_ekran_himoyasi/00_bosh_sahifa');
    await _wait(1500);

    unawaited(router.push(Routes.documentTemplate(documentsPreviewTemplateId)));
    await _wait(2500);
    final on = await nativeState();
    _say('STATE_ON:$on');
    _say('DART_ON:${container.read(screenPrivacyProvider)}');

    // Shablon sahifasi ochilishi bilan himoya yoqiladi ("stol"dagi birinchi
    // varaq himoyalangan; to'liq namuna — "Hujjatni ko'rish" ko'ruvchisida).
    final list = find.byType(Scrollable).last;
    await tester.drag(list, const Offset(0, -700));
    await _wait(1500);
    _say('STATE_ON2:${await nativeState()}');
    // Ilova ichidagi rasm (render server): himoya ishlasa — Flutter qismi bo'sh.
    _say('SNAP_ON:${await native.invokeMapMethod<String, Object?>('debugSnapshot', {'label': 'on'})}');
    _say('SHOT:43_ekran_himoyasi/01_namuna_himoyada');
    await _wait(1500);
    final activeOn = container.read(screenPrivacyProvider).active;

    router.pop();
    await _wait(1500);
    final off = await nativeState();
    _say('STATE_OFF:$off');
    _say('DART_OFF:${container.read(screenPrivacyProvider)}');
    _say('SNAP_OFF:${await native.invokeMapMethod<String, Object?>('debugSnapshot', {'label': 'off'})}');
    _say('SHOT:43_ekran_himoyasi/02_chiqqandan_keyin');
    await _wait(1500);
    _say('PULL:43_ekran_himoyasi/ilova_ichidan');
    await _wait(1500);

    // Qayta kirish va chiqish: har safar toza o'rnatiladi va qaytariladi.
    unawaited(router.push(Routes.documentTemplate(documentsPreviewTemplateId)));
    await _wait(2000);
    final again = await nativeState();
    _say('STATE_AGAIN:$again');
    router.pop();
    await _wait(1500);
    final offAgain = await nativeState();
    _say('STATE_OFF_AGAIN:$offAgain');
    _say('SHOT:43_ekran_himoyasi/03_yana_chiqqandan_keyin');
    await _wait(1500);

    expect(on['installed'], isTrue);
    expect(on['intact'], isTrue);
    // Flutter ko'rinishi oynada, ichki (himoyalangan) ko'rinishda va bosish unga yetadi.
    expect(on['contentInWindow'], isTrue);
    expect('${on['contentSuper']}', contains('CanvasView'));
    expect(on['hit'], 'flutter');
    expect(activeOn, isTrue);
    expect(off['installed'], isFalse);
    expect(off['wanted'], isFalse);
    // Chiqqandan keyin asl joyida.
    expect(off['contentInWindow'], isTrue);
    expect(off['contentSuper'], before['contentSuper']);
    expect(off['contentFrame'], before['contentFrame']);
    expect(off['hit'], 'flutter');
    expect(again['installed'], isTrue);
    expect(again['intact'], isTrue);
    expect(offAgain['installed'], isFalse);
    expect(offAgain['contentSuper'], before['contentSuper']);
  });
}
