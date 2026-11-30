// Ilovani tashqaridan ochish (vidjet havolasi) iOS simulyatorida:
//
//   tool/design_tour.sh integration_test/launch_open_tour_test.dart img-live
//
// Ilova `tezkorhimoya://open?to=<kalit>` havolasini o'zi ochadi (vidjet
// bosilganda iOS aynan shuni qiladi; `simctl openurl` esa tasdiq so'raydi):
// sahna delegati → `LaunchBridge` (kanal `tezkor/launch`) → `LaunchService`
// → `app.dart` dagi yagona darvoza → sahifa. Noma'lum kalit (va `home` — vidjet
// foni) — ilova shunchaki ochiladi, ochiq sahifa o'zgarmaydi. Live Activity
// havolasidagi yo'l (`tezkorhimoya://live?route=`) faqat ruxsat etilgan sahifa:
// `..` bilan boshqa sahifaga o'tib bo'lmaydi.
// Soxta mijoz sessiyasi, tarmoq yo'q (`127.0.0.1:9`).
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

import '../test_preview/fakes/base_fakes.dart';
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

  testWidgets('vidjet havolasi kerakli sahifani ochadi', (tester) async {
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
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await _wait(4000);
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    final router = container.read(routerProvider);
    _say('LOCATION_BEFORE:${router.state.uri}');

    Future<String> open(String url) async {
      await const MethodChannel('tezkor/live_activity').invokeMethod<void>('debugOpenURL', {'url': url});
      await _wait(3000);
      return router.state.uri.toString();
    }

    final sos = await open('tezkorhimoya://open?to=sos');
    _say('SHOT:40_tashqi_ochish/01_sos');
    await _wait(1200);
    _say('LOCATION_SOS:$sos');
    expect(sos, '/c/sos');

    final orders = await open('tezkorhimoya://open?to=orders');
    _say('SHOT:40_tashqi_ochish/02_buyurtmalar');
    await _wait(1200);
    _say('LOCATION_ORDERS:$orders');
    expect(orders, '/c/orders');

    // Havoladagi savol olinmaydi: AI sahifasi savolsiz ochiladi.
    final ai = await open('tezkorhimoya://open?to=ai&q=salom&source=intent');
    _say('LOCATION_AI:$ai');
    expect(ai, '/c/ai');

    // Noma'lum kalit — ilova oldinga chiqadi, sahifa o'zgarmaydi.
    final bogus = await open('tezkorhimoya://open?to=bogus');
    _say('LOCATION_BOGUS:$bogus');
    expect(bogus, '/c/ai');

    // Live Activity havolasi `..` bilan ruxsat etilgan ro'yxatdan chiqolmaydi.
    final crafted = Uri(scheme: 'tezkorhimoya', host: 'live', queryParameters: {'route': '/support/../c/orders'});
    final traversal = await open(crafted.toString());
    _say('LOCATION_TRAVERSAL:$traversal');
    expect(traversal, '/c/ai');
  });
}
