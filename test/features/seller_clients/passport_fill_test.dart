import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/platform/passport_reader.dart';
import 'package:tezkor_himoya_app/core/utils/mrz.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/passport_fill_card.dart';

import '../../../test_preview/fakes/seller_clients_fakes.dart';
import '../../core/mrz_test.dart' show uzPassport;
import '../../helpers/app_harness.dart';

class _FakeReader extends PassportReader {
  _FakeReader({this.available = true, List<PassportScanResult>? results})
    : results = results ?? [],
      super(channel: const MethodChannel('test/mrz'));

  final bool available;
  final List<PassportScanResult> results;
  int scans = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<PassportScanResult> scan(PassportScanTexts texts) async {
    scans++;
    return results.isEmpty ? const PassportScanCancelled() : results.removeAt(0);
  }
}

MrzData _uz() => Mrz.parse(uzPassport())!;

Future<void> _pump(WidgetTester tester, _FakeReader reader, {double width = 393, double scale = 1}) async {
  tester.view.physicalSize = Size(width * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    appHarness(
      const ClientFormScreen(),
      overrides: [...clientsOverrides(previewClientsApi()), passportReaderProvider.overrideWithValue(reader)],
    ),
  );
  await tester.pumpAndSettle();
}

String _field(WidgetTester tester, String key) => tester
    .widget<EditableText>(find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(EditableText)))
    .controller
    .text;

void main() {
  test('reader accepts only the same valid result twice in a row', () {
    final r = _FakeReader()..scanningForTest = true;
    final [l1, l2] = uzPassport();
    expect(r.offer(const ['noise']), isFalse);
    expect(r.offer([l1, l2]), isFalse, reason: 'first hit');
    expect(r.offer(const ['noise']), isFalse);
    expect(r.offer([l1, l2]), isTrue, reason: 'second identical valid read');
    expect(r.accepted?.pinfl, '31502901234567');
    final other = _FakeReader()..scanningForTest = true;
    expect(other.offer(uzPassport(pinfl: '31502901234567')), isFalse);
    expect(other.offer(uzPassport(pinfl: '31502901234568')), isFalse, reason: 'different result resets');
  });

  testWidgets('no card where the phone cannot read passports', (tester) async {
    await _pump(tester, _FakeReader(available: false));
    expect(find.byType(PassportFillCard), findsNothing);
  });

  testWidgets('read → sheet → "Formaga qo\'yish" fills name and PINFL; doc number shown masked only', (tester) async {
    final reader = _FakeReader(results: [PassportRead(_uz())]);
    await _pump(tester, reader);
    expect(find.text("Pasportdan to'ldirish"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('seller-client-passport-card')));
    await tester.pumpAndSettle();
    expect(find.text("Hujjatdan o'qildi"), findsOneWidget);
    expect(find.text('Karimov Aziz Akmal'), findsOneWidget);
    expect(find.text('31502901234567'), findsOneWidget);
    expect(find.textContaining('AB•••4567'), findsOneWidget);
    expect(find.textContaining('AB1234567'), findsNothing);
    expect(_field(tester, 'seller-client-form-name'), '', reason: 'nothing written before confirming');
    await tester.tap(find.text("Formaga qo'yish"));
    await tester.pumpAndSettle();
    expect(_field(tester, 'seller-client-form-name'), 'Karimov Aziz Akmal');
    expect(_field(tester, 'seller-client-form-pinfl'), '31502901234567');
    expect(find.text("F.I.Sh. va JShShIR hujjatdan yozildi"), findsOneWidget);
  });

  testWidgets('"Qayta o\'qish" opens the camera again; cancel leaves the form untouched', (tester) async {
    final reader = _FakeReader(results: [PassportRead(_uz())]);
    await _pump(tester, reader);
    await tester.tap(find.byKey(const ValueKey('seller-client-passport-card')));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Qayta o'qish"));
    await tester.pumpAndSettle();
    expect(reader.scans, 2);
    expect(_field(tester, 'seller-client-form-name'), '');
  });

  testWidgets('existing text: the sheet warns it will be replaced', (tester) async {
    await _pump(tester, _FakeReader(results: [PassportRead(_uz())]));
    await tester.enterText(find.byKey(const ValueKey('seller-client-form-name')), 'Eski ism');
    await tester.tap(find.byKey(const ValueKey('seller-client-passport-card')));
    await tester.pumpAndSettle();
    expect(find.text('Formada yozilgan F.I.Sh. va JShShIR almashtiriladi.'), findsOneWidget);
  });

  testWidgets('expired document and missing PINFL are said once each', (tester) async {
    final expired = Mrz.parse(uzPassport(expiry: '200101', pinfl: '<<<<<<<<<<<<<<'))!;
    await _pump(tester, _FakeReader(results: [PassportRead(expired)]));
    await tester.tap(find.byKey(const ValueKey('seller-client-passport-card')));
    await tester.pumpAndSettle();
    expect(find.text("Hujjat muddati o'tgan."), findsOneWidget);
    expect(find.text("JShShIR hujjatda topilmadi. Uni qo'lda yozing."), findsOneWidget);
    await tester.tap(find.text("Formaga qo'yish"));
    await tester.pumpAndSettle();
    expect(_field(tester, 'seller-client-form-pinfl'), '');
  });

  testWidgets('camera denied → settings sheet', (tester) async {
    await _pump(tester, _FakeReader(results: [const PassportScanFailed('camera_denied')]));
    await tester.tap(find.byKey(const ValueKey('seller-client-passport-card')));
    await tester.pumpAndSettle();
    expect(find.text("Kameraga ruxsat yo'q"), findsOneWidget);
    expect(find.text('Sozlamalarni ochish'), findsOneWidget);
  });

  for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (430.0, 1.3)]) {
    testWidgets('card and sheet fit at $width pt × $scale', (tester) async {
      await _pump(
        tester,
        _FakeReader(results: [PassportRead(_uz())]),
        width: width,
        scale: scale,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('seller-client-passport-card')));
      await tester.tap(find.byKey(const ValueKey('seller-client-passport-card')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Karimov Aziz Akmal'), findsOneWidget);
    });
  }
}
