// Bosh sahifa kartalari (2026-11-28, egasi namunasi): advokat «Bo'limlar» va mijoz «Xizmatlar» — 375 pt (iPhone 11
// Pro) va 430 pt (iPhone 14 Pro Max) da bir xil shakl. → build/previews/home_tiles_{seller,client}_{375,430}.png
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_services_grid.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/home_sections_grid.dart';

import '../test/features/seller/home/seller_home_fixtures.dart';
import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

Widget _page(Widget grid) => Scaffold(
  body: SafeArea(
    child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [grid]),
  ),
);

void main() {
  setUpAll(loadPreviewFonts);

  for (final w in [320.0, 375.0, 430.0]) {
    testWidgets('advokat «Bo\'limlar» $w', (tester) async {
      await savePreview(
        tester,
        'home_tiles_seller_${w.toInt()}',
        _page(const SellerHomeSectionsGrid()),
        size: Size(w, 420),
        overrides: [
          apiClientProvider.overrideWithValue(homeApi()),
          sessionProvider.overrideWith(() => HomeSession(homeSessionState())),
          pendingAnswerCountProvider.overrideWithValue(2),
          for (final o in basePreviewOverrides().skip(1)) o,
        ],
      );
    });

    testWidgets('mijoz «Xizmatlar» $w', (tester) async {
      await savePreview(
        tester,
        'home_tiles_client_${w.toInt()}',
        _page(const HomeServicesGrid()),
        size: Size(w, 520),
        overrides: basePreviewOverrides(),
      );
    });
  }
}
