// Live Activity bosilganda ilova kerakli sahifani ochishi (iOS simulyatori):
//
//   tool/design_tour.sh integration_test/live_activity_open_tour_test.dart img-live
//
// Ilova `tezkorhimoya://live?...&route=/support/new` havolasini ochadi (Live
// Activity bosilganda iOS aynan shuni qiladi; `simctl openurl` esa tasdiq
// so'raydi): sahna delegati → native ko'prik → `LiveActivityService.opened`
// → `app.dart` sahifani ochadi.
// Soxta mijoz sessiyasi, tarmoq yo'q.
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

  testWidgets('Live Activity bosilganda sahifa ochiladi', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        introDoneProvider.overrideWith(_IntroDone.new),
        ...basePreviewOverrides(),
        ...homePreviewOverrides(),
      ],
      child: const TezkorHimoyaApp(),
    ));
    await _wait(4000);
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    final router = container.read(routerProvider);
    _say('LOCATION_BEFORE:${router.state.uri}');

    // Live Activity bosilgandek (iOS widgetURL ni sahna delegatiga beradi).
    await const MethodChannel('tezkor/live_activity').invokeMethod<void>('debugOpenURL', {
      'url': 'tezkorhimoya://live?kind=support&id=tour&route=/support/new',
    });
    await _wait(3000);
    _say('SHOT:32_live_activity/08_tap_opens_route');
    await _wait(1500);
    final after = router.state.uri.toString();
    _say('LOCATION_AFTER:$after');
    expect(after, '/support/new');
  });
}
