// Yon menyu (iOS simulyatori): burger bosiladi, menyu rasmga olinadi.
//
//   tool/design_tour.sh integration_test/side_menu_tour_test.dart img-live
//
// `34_yon_menyu/` — rasmlar. Soxta mijoz, tarmoq yo'q.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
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

  testWidgets('yon menyu', (tester) async {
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
    await _wait(2500);
    // Burger — yon menyu.
    await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Menyu'));
    await _wait(1200);
    _say('SHOT:34_yon_menyu/01_ochiq');
    await _wait(1500);
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await _wait(1200);
    _say('SHOT:34_yon_menyu/02_pastki_qismi');
    await _wait(1500);
  });
}
