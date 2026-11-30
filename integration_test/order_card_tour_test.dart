// Bosh sahifadagi "Jarayondagi ishlar" kartasi (iOS simulyatori): ish raqami,
// mutaxassis, 4 qadamli kuzatuv, tugmalar; yorug' va qorong'i tema.
//
//   tool/design_tour.sh integration_test/order_card_tour_test.dart img-live
//
// `37_jarayondagi_ishlar/` — rasmlar. Soxta mijoz, tarmoq yo'q; tema faqat
// xotirada almashadi (simulyatordagi ilova sozlamasi o'zgarmaydi).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_order_card.dart';

import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

/// Tema faqat xotirada: `Prefs` ga yozilmaydi.
class _Theme extends ThemeModeController {
  @override
  ThemeMode build() => ThemeMode.light;

  @override
  Future<void> set(ThemeMode mode) async => state = mode;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('jarayondagi ishlar', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          themeModeProvider.overrideWith(_Theme.new),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await _wait(2500);
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    final card = find.byType(HomeOrderCard).first;

    // Bosh sahifa karta ekranning o'rtasiga keladigan qilib suriladi.
    Future<void> center() async {
      final home = tester.state<ScrollableState>(find.ancestor(of: card, matching: find.byType(Scrollable)).first);
      final position = home.position;
      position.jumpTo((position.pixels + tester.getTopLeft(card).dy - 300).clamp(0, position.maxScrollExtent));
      await _wait(1200);
    }

    // Karta ilova ochilganda hali qurilmagan (ekrandan pastda): avval suriladi.
    final home = find.ancestor(of: find.text('Barchasi').first, matching: find.byType(Scrollable)).last;
    for (var i = 0; i < 6 && find.byType(HomeOrderCard).evaluate().isEmpty; i++) {
      final p = tester.state<ScrollableState>(home).position;
      p.jumpTo((p.pixels + 400).clamp(0, p.maxScrollExtent));
      await _wait(400);
    }
    await center();
    _say('SHOT:37_jarayondagi_ishlar/01_yorug');
    await _wait(800);
    await container.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await _wait(1200);
    _say('SHOT:37_jarayondagi_ishlar/02_qorongi');
    await _wait(800);
    await container.read(themeModeProvider.notifier).set(ThemeMode.light);
    await _wait(500);
  });
}
