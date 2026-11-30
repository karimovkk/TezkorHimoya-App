// "Mijozdan hujjat so'rash" ko'rinishi (2026-11-21):
//   flutter test test_preview/doc_requests_preview_test.dart → build/previews/doc_requests_*.png
// Tarmoq yo'q: soxta ApiClient (production'ga hech narsa ketmaydi).
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_preset_grid.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_upload_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/requested_docs_screen.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/seller_doc_requests_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';

import '../test/core/doc_requests/doc_requests_fakes.dart';
import 'fakes/base_fakes.dart';
import 'fakes/home_fakes.dart';
import 'fakes/profile_fakes.dart';
import 'preview_harness.dart';

String _ago(Duration d) => DateTime.now().toUtc().subtract(d).toIso8601String();

/// Mijozga kelgan so'rovlar: ikkitasi kutilmoqda (biri izohli), biri yuborilgan, biri yopilgan.
List<Map<String, dynamic>> _incoming() => [
  drJson(
    'p1',
    title: 'Pasport nusxasi',
    by: 'Dilnoza Rahimova',
    byId: 'u-seller',
    message: 'Ikkala tomoni ham aniq ko\'rinsin, chetlari kesilmasin.',
    created: _ago(const Duration(minutes: 40)),
  ),
  drJson('p2', title: 'Ijara shartnomasi', by: 'Dilnoza Rahimova', created: _ago(const Duration(hours: 3))),
  drJson(
    's1',
    title: 'Mehnat shartnomasi',
    status: 'fulfilled',
    by: 'Dilnoza Rahimova',
    created: _ago(const Duration(days: 2)),
    file: {
      ...drFile(name: 'Mehnat shartnomasi.pdf', size: 1992294),
      'uploaded_at': _ago(const Duration(days: 1)),
    },
  ),
  drJson(
    'c1',
    title: 'Nikoh guvohnomasi',
    status: 'cancelled',
    by: 'Dilnoza Rahimova',
    created: _ago(const Duration(days: 9)),
  ),
];

/// Advokat yuborgan so'rovlar (ikki mijozga).
List<Map<String, dynamic>> _outgoing() => [
  drJson(
    'a1',
    title: 'Pasport nusxasi',
    client: 'u-client',
    clientName: 'Aziz Karimov',
    created: _ago(const Duration(minutes: 40)),
  ),
  drJson(
    'a2',
    title: 'Sud qarori',
    status: 'fulfilled',
    client: 'u-client',
    clientName: 'Aziz Karimov',
    created: _ago(const Duration(days: 1)),
    file: {
      ...drFile(name: 'Sud qarori 2026-11-20.pdf', size: 845213),
      'uploaded_at': _ago(const Duration(hours: 5)),
    },
  ),
  drJson(
    'a3',
    title: 'Ijara shartnomasi',
    client: 'u-2',
    clientName: 'Malika Sobirova',
    created: _ago(const Duration(hours: 6)),
  ),
];

DrFakeApi _api({bool seller = false, bool createFails = false}) => DrFakeApi({
  'GET /workspace/document-requests': (_) => seller ? _outgoing() : _incoming(),
  // Soxta javob (tarmoq yo'q): yaratilgan so'rov yoki "bu mijozga yuborib bo'lmaydi".
  'POST /workspace/document-requests': (_) => createFails
      ? throw ApiError(404, message: 'Not Found')
      : drJson('new', title: 'Ijara shartnomasi', client: 'u-client', clientName: 'Aziz Karimov'),
  'GET /platform/policies': (_) => {
    'items': {
      'workspace': {'file_max_mb': 50},
    },
  },
  'GET /marketplace/me/orders/o2': (_) => {
    'order': {
      'id': 'o2',
      'work_id': 'MP-20261121-0042',
      'status': 'in_progress',
      'payment_status': 'paid',
      'service_title': 'Ijara shartnomasini tekshirish',
      'lawyer': {'id': 'u-seller', 'name': 'Dilnoza Rahimova'},
      'secure_chat_room_id': 'room-2',
      'can_start_chat': true,
      'started_at': _ago(const Duration(hours: 5)),
      'created_at': _ago(const Duration(days: 1)),
    },
  },
  'GET /marketplace/me/orders/mo-1': (_) => {
    'id': 'mo-1',
    'work_id': 'MP-20261121-0533',
    'status': 'in_progress',
    'payment_status': 'paid',
    'service_title': 'Ijara shartnomasini tekshirish',
    'client_user_id': 'u-client',
    'client': {'name': 'Aziz Karimov'},
    'details': {'client_note': 'Shartnomani 1-dekabrgacha ko\'rib bering.'},
    'started_at': _ago(const Duration(hours: 5)),
    'expected_completed_at': DateTime.now().toUtc().add(const Duration(days: 2)).toIso8601String(),
  },
});

/// Oyna ochilishidan oldingi bo'sh sahifa — vaqtinchalik nom, test oxirida o'chiriladi.
const _hostShot = 'doc_requests_zz_host';

void _dropHostShot() {
  final f = File('build/previews/$_hostShot.png');
  if (f.existsSync()) f.deleteSync();
}

late Directory _tmp;
late PickedDocFile _pdf;

List<Override> _client(DrFakeApi api, {DocPicker? picker}) => [
  ...basePreviewOverrides(),
  apiClientProvider.overrideWithValue(api),
  docRequestsEnabledProvider.overrideWithValue(true),
  appResumesProvider.overrideWithValue(const Stream.empty()),
  docPickerProvider.overrideWithValue(picker ?? FakeDocPicker(scanner: true, scanResult: _pdf, filesResult: _pdf)),
];

List<Override> _seller(DrFakeApi api) => [
  ...sellerBasePreviewOverrides(),
  apiClientProvider.overrideWithValue(api),
  docRequestsEnabledProvider.overrideWithValue(true),
  appResumesProvider.overrideWithValue(const Stream.empty()),
];

/// Oyna ochadigan sahifa.
class _Host extends StatelessWidget {
  const _Host(this.open);

  final void Function(BuildContext context) open;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('')),
    body: Center(
      child: Builder(
        builder: (context) => TextButton(onPressed: () => open(context), child: const Text('open')),
      ),
    ),
  );
}

Future<void> _openHost(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
    _tmp = Directory.systemTemp.createTempSync('dr_preview');
    final f = File('${_tmp.path}/scan.pdf')..writeAsBytesSync([0x25, 0x50, 0x44, 0x46, 0x2D]);
    _pdf = PickedDocFile(
      path: f.path,
      name: 'Pasport nusxasi.pdf',
      size: 1992294,
      source: DocPickSource.scan,
      pages: 2,
    );
  });
  tearDownAll(() => _tmp.deleteSync(recursive: true));

  testWidgets('client page', (tester) async {
    final o = _client(_api());
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_client_page',
      const RequestedDocsScreen(),
      overrides: o,
      size: const Size(393, 1700),
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, 'doc_requests_client_page_dark', const RequestedDocsScreen(), overrides: o, dark: true);
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_client_page_320_ru',
      const RequestedDocsScreen(),
      overrides: o,
      lang: 'ru',
      size: const Size(320, 1900),
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_client_page_430_en_x13',
      const RequestedDocsScreen(),
      overrides: o,
      lang: 'en',
      size: const Size(430, 1900),
      textScale: 1.3,
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_client_page_375_cyrl',
      const RequestedDocsScreen(),
      overrides: o,
      lang: 'uz_Cyrl',
      size: const Size(375, 1800),
    );
    final empty = DrFakeApi({'GET /workspace/document-requests': (_) => []});
    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, 'doc_requests_client_empty', const RequestedDocsScreen(), overrides: _client(empty));
  });

  testWidgets('seller page', (tester) async {
    final o = _seller(_api(seller: true));
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_seller_page',
      const SellerDocRequestsScreen(),
      overrides: o,
      size: const Size(393, 1500),
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_seller_page_dark',
      const SellerDocRequestsScreen(),
      overrides: o,
      dark: true,
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_seller_page_320_x2',
      const SellerDocRequestsScreen(),
      overrides: o,
      size: const Size(320, 2600),
      textScale: 2,
    );
  });

  testWidgets('request sheet (lawyer)', (tester) async {
    final o = _seller(_api(seller: true));
    final host = _Host((c) => showDocRequestSheet(c, clientUserId: 'u-client', clientName: 'Aziz Karimov'));
    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, _hostShot, host, overrides: o);
    await _openHost(tester);
    final l = AppLocalizations.of(tester.element(find.byType(DocRequestSheet)));
    await tester.tap(find.descendant(of: find.byType(DocPresetGrid), matching: find.text(l.docRequestsPresetPassport)));
    await captureCurrent(tester, 'doc_requests_sheet');

    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, _hostShot, host, overrides: o, lang: 'ru', size: const Size(320, 760));
    await _openHost(tester);
    final ru = AppLocalizations.of(tester.element(find.byType(DocRequestSheet)));
    await tester.tap(find.descendant(of: find.byType(DocPresetGrid), matching: find.text(ru.docRequestsPresetOther)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).first, 'Свидетельство о браке');
    await captureCurrent(tester, 'doc_requests_sheet_other_320_ru');

    // Tor ekran va katta matn: 2 ustun (2 + 2 + 1 — oxirgisi o'rtada).
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, _hostShot, host, overrides: o, size: const Size(320, 1150), textScale: 1.3);
    await _openHost(tester);
    await tester.tap(
      find.descendant(of: find.byType(DocPresetGrid), matching: find.text(l.docRequestsPresetEmployment)),
    );
    await captureCurrent(tester, 'doc_requests_sheet_320_x13');

    // ×2 matn: bitta ustun — kartalar yotiq qator (chapda glif, o'ngda ✓).
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, _hostShot, host, overrides: o, lang: 'en', size: const Size(320, 1750), textScale: 2);
    await _openHost(tester);
    final en = AppLocalizations.of(tester.element(find.byType(DocRequestSheet)));
    await tester.tap(find.descendant(of: find.byType(DocPresetGrid), matching: find.text(en.docRequestsPresetCourt)));
    await captureCurrent(tester, 'doc_requests_sheet_320_en_x2');

    // Katta telefon, ×1,3: 3 ustun saqlanadi.
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, _hostShot, host, overrides: o, lang: 'en', size: const Size(430, 1000), textScale: 1.3);
    await _openHost(tester);
    await captureCurrent(tester, 'doc_requests_sheet_430_en_x13');

    await tester.pumpWidget(const SizedBox());

    for (final (name, fails) in [('doc_requests_sheet_sent', false), ('doc_requests_sheet_error_dark', true)]) {
      await tester.pumpWidget(const SizedBox());
      await savePreview(
        tester,
        _hostShot,
        host,
        overrides: _seller(_api(seller: true, createFails: fails)),
        dark: fails,
      );
      await _openHost(tester);
      final l2 = AppLocalizations.of(tester.element(find.byType(DocRequestSheet)));
      await tester.tap(find.descendant(of: find.byType(DocPresetGrid), matching: find.text(l2.docRequestsPresetLease)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.widgetWithText(WideButton, l2.docRequestsSend));
      // Yashil belgi chizilib bo'lguncha (≈0,9 s), oyna hali yopilmagan (1,2 s).
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await captureCurrent(tester, name, frames: 1);
      await tester.pump(const Duration(seconds: 2));
    }

    // Kirill oxirida: `savePreview` sana tilini test oxirigacha shu yozuvda qoldiradi.
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, _hostShot, host, overrides: o, lang: 'uz_Cyrl', size: const Size(375, 860));
    await _openHost(tester);
    final cyrl = AppLocalizations.of(tester.element(find.byType(DocRequestSheet)));
    await tester.tap(find.descendant(of: find.byType(DocPresetGrid), matching: find.text(cyrl.docRequestsPresetOther)));
    await captureCurrent(tester, 'doc_requests_sheet_375_cyrl_other');
    _dropHostShot();
  });

  testWidgets('upload sheet (client)', (tester) async {
    final request = DocRequest.fromJson(_incoming().first);
    final host = _Host((c) => showDocUploadSheet(c, request));
    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, _hostShot, host, overrides: _client(_api()));
    await _openHost(tester);
    await captureCurrent(tester, 'doc_requests_upload_choose');

    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, _hostShot, host, overrides: _client(_api()), dark: true);
    await _openHost(tester);
    await captureCurrent(tester, 'doc_requests_upload_choose_dark');

    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, _hostShot, host, overrides: _client(_api()));
    await _openHost(tester);
    final l = AppLocalizations.of(tester.element(find.byType(DocUploadSheet)));
    await tester.tap(find.text(l.docRequestsSourceScan));
    await captureCurrent(tester, 'doc_requests_upload_picked');

    final slow = _api();
    final gate = Completer<Object?>();
    slow.onUpload = (_, onProgress, _) async {
      onProgress?.call(0.45);
      return gate.future;
    };
    await tester.pumpWidget(const SizedBox());

    await savePreview(tester, _hostShot, host, overrides: _client(slow));
    await _openHost(tester);
    await tester.tap(find.text(l.docRequestsSourceScan));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(WideButton, l.docRequestsSendFile));
    await captureCurrent(tester, 'doc_requests_upload_progress', frames: 2);
    gate.complete(drJson('p1', status: 'fulfilled', file: drFile()));
    await captureCurrent(tester, 'doc_requests_upload_done', frames: 2);
    await tester.pump(const Duration(seconds: 2));
    _dropHostShot();
  });

  testWidgets('entry points in context', (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final home = [..._client(_api()), ...homePreviewOverrides(), prefsProvider.overrideWithValue(prefs)];
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_home_card',
      const HomeScreen(),
      overrides: home,
      size: const Size(393, 1000),
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_order_card',
      const OrderDetailScreen(orderId: 'o2'),
      overrides: _client(_api()),
      size: const Size(393, 1100),
    );
    final profile = [..._client(_api()), ...profilePreviewOverrides(), prefsProvider.overrideWithValue(prefs)];
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_profile_row',
      const ProfileScreen(),
      overrides: profile,
      size: const Size(393, 1200),
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_seller_order',
      const SellerOrderScreen(orderId: 'mo-1'),
      overrides: _seller(_api(seller: true)),
      size: const Size(393, 1700),
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'doc_requests_seller_order_dark_430',
      const SellerOrderScreen(orderId: 'mo-1'),
      overrides: _seller(_api(seller: true)),
      dark: true,
      size: const Size(430, 1700),
    );
    // Kirill oxirida: `savePreview` sana tilini test oxirigacha shu yozuvda qoldiradi.
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'doc_requests_home_card_320_cyrl',
      const HomeScreen(),
      overrides: home,
      lang: 'uz_Cyrl',
      size: const Size(320, 900),
    );
  });
}
