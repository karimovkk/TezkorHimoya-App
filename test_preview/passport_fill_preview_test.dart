import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/platform/passport_reader.dart';
import 'package:tezkor_himoya_app/core/utils/mrz.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_form_screen.dart';

import '../test/core/mrz_test.dart' show uzPassport;
import 'fakes/seller_clients_fakes.dart';
import 'preview_harness.dart';

/// "Mijoz qo'shish → Pasportdan to'ldirish": forma kartasi va tasdiq oynasi →
/// `build/previews/passport_fill_*.png`.
class _Reader extends PassportReader {
  _Reader() : super(channel: const MethodChannel('preview/mrz'));

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<PassportScanResult> scan(PassportScanTexts texts) async => PassportRead(Mrz.parse(uzPassport())!);
}

void main() {
  setUpAll(loadPreviewFonts);
  for (final (lang, dark) in [('uz', false), ('ru', false), ('uz', true)]) {
    testWidgets('passport fill $lang ${dark ? 'dark' : 'light'}', (tester) async {
      final overrides = [...clientsOverrides(previewClientsApi()), passportReaderProvider.overrideWithValue(_Reader())];
      final tag = '${lang}_${dark ? 'dark' : 'light'}';
      await savePreview(
        tester,
        'passport_fill_form_$tag',
        const ClientFormScreen(),
        overrides: overrides,
        lang: lang,
        dark: dark,
      );
      await tester.tap(find.byKey(const ValueKey('seller-client-passport-card')));
      await tester.pumpAndSettle();
      await captureCurrent(tester, 'passport_fill_sheet_$tag');
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
      await captureCurrent(tester, 'passport_fill_done_$tag');
    });
  }
}
