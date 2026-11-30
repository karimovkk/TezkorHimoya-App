// Pastki menyu belgilari animatsiyasi (iOS 26+ simulyatori):
// tool/design_tour.sh integration_test/tab_fx_tour_test.dart img-live
//
// Tizim menyusi native view — testdan bosib bo'lmaydi. Shuning uchun
// bosilgandagi chaqiruv (`tezkor/tab_bar_fx`) to'g'ridan-to'g'ri yuboriladi
// va animatsiya o'rtasida rasm olinadi. Tarmoq yo'q: soxta mijoz.
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('menyu belgilari animatsiyasi', (tester) async {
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
    const ch = MethodChannel('tezkor/tab_bar_fx');
    // ignore: avoid_print
    print('REC:start');
    await _wait(1500);
    final sw = Stopwatch()..start();
    // Mijoz menyusi (2026-11-18): Bosh sahifa, Xizmatlar, AI, Buyurtmalar, Profil.
    for (final (i, fx) in const [(0, 'bounce'), (1, 'wiggle'), (2, 'spin'), (3, 'bounce'), (4, 'pop')]) {
      // ignore: avoid_print
      print('TABFX t=${sw.elapsedMilliseconds} $i $fx');
      final ok = await ch.invokeMethod<bool>('animate', {'index': i, 'effect': fx});
      // ignore: avoid_print
      print('TABFX result $i $fx -> $ok');
      await _wait(1500);
    }
    // ignore: avoid_print
    print('REC:stop');
    await _wait(2000);
  });
}
