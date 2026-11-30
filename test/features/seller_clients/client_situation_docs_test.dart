// Mijoz qo'shish — "Holat tafsilotlari" va holatga oid hujjatlar (2026-11-28, egasi: "«Mijozning holati» o'rniga
// pastidagi to'g'ri text, hammasi ixtiyoriy, holatga oid hujjatlarni biriktirish").
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_repository.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_docs_upload.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_nav.dart';

import '../../../test_preview/fakes/seller_clients_fakes.dart';
import '../../core/doc_requests/doc_requests_fakes.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

class _Uploader implements ClientDocsUploader {
  _Uploader({this.fail = false});

  final bool fail;
  final calls = <({String clientId, String name, List<String> files})>[];

  @override
  Future<List<PickedDocFile>> upload({
    required String clientId,
    required String name,
    required List<PickedDocFile> files,
    void Function(int done)? onFile,
  }) async {
    calls.add((clientId: clientId, name: name, files: [for (final f in files) f.name]));
    for (var i = 0; i < files.length; i++) {
      onFile?.call(i + 1);
    }
    return fail ? files : const [];
  }
}

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String _result = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        TextButton(
          onPressed: () async {
            final saved = await SellerClientsNav.openForm(context);
            setState(() => _result = 'saved:$saved');
          },
          child: const Text('open-form'),
        ),
        Text('result:$_result'),
      ],
    ),
  );
}

const _photo = PickedDocFile(
  path: '/tmp/holat_1.jpg',
  name: 'Holat hujjati 1.jpg',
  size: 2048,
  source: DocPickSource.gallery,
);

Future<ProviderContainer> _open(WidgetTester tester, List<Override> overrides) async {
  tester.view.physicalSize = const Size(393 * 3, 1900 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: const _Host(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('open-form'));
  await tester.pumpAndSettle();
  expect(find.byType(ClientFormScreen), findsOneWidget);
  return ProviderScope.containerOf(tester.element(find.byType(ClientFormScreen)));
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _attachPhoto(WidgetTester tester) async {
  await _tap(tester, find.byKey(const ValueKey('seller-client-form-doc-add')));
  expect(find.text(_l.sellerClientsDocsSheet), findsOneWidget);
  await _tap(tester, find.text(_l.docRequestsSourceGallery));
}

void main() {
  test('the create answer gives the new id: flat, in client or data; nothing — empty', () {
    expect(SellerClientsRepository.createdIdOf({'id': 'm9'}), 'm9');
    expect(
      SellerClientsRepository.createdIdOf({
        'client': {'id': 'c1'},
      }),
      'c1',
    );
    expect(
      SellerClientsRepository.createdIdOf({
        'data': {'client_id': 'c2'},
      }),
      'c2',
    );
    expect(SellerClientsRepository.createdIdOf(null), '');
  });

  testWidgets('no «Mijozning holati» title; situation goes as its own field; nothing else is required', (tester) async {
    final api = previewClientsApi(conflict: clearJson);
    await _open(tester, clientsOverrides(api));
    expect(find.text('Mijozning holati'), findsNothing);
    expect(find.text(_l.sellerClientsSituation), findsOneWidget);
    expect(find.text(_l.sellerClientsDocsAdd), findsOneWidget);
    expect(find.text(_l.sellerClientsDocsNote), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('seller-client-form-name')), 'Yusupov Jasur');
    await tester.enterText(find.byKey(const ValueKey('seller-client-form-situation')), "Ishdan bo'shatildi.");
    await _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));
    expect(find.text('result:saved:true'), findsOneWidget);
    final body = api.bodies.last! as Map;
    expect(body['situation'], "Ishdan bo'shatildi.");
    expect(body.containsKey('notes'), isFalse, reason: 'the situation is no longer packed into notes');
  });

  testWidgets('a document is attached, shown as a row and can be removed', (tester) async {
    final picker = FakeDocPicker(galleryResult: _photo);
    await _open(tester, [...clientsOverrides(previewClientsApi()), docPickerProvider.overrideWithValue(picker)]);
    await _attachPhoto(tester);
    expect(picker.calls, ['gallery:${_l.sellerClientsDocName(1)}']);
    expect(find.text('Holat hujjati 1.jpg'), findsOneWidget);
    expect(find.text('JPG · 2 KB'), findsOneWidget);
    expect(find.text(_l.sellerClientsDocsAddMore), findsOneWidget);

    await _tap(tester, find.byTooltip(_l.sellerClientsDocRemove));
    expect(find.text('Holat hujjati 1.jpg'), findsNothing);
    expect(picker.discarded, ['/tmp/holat_1.jpg']);
    expect(find.text(_l.sellerClientsDocsAdd), findsOneWidget);
  });

  testWidgets('saved with a document: it goes to the new client\'s folder (the id from the answer)', (tester) async {
    final uploader = _Uploader();
    await _open(tester, [
      ...clientsOverrides(previewClientsApi(conflict: clearJson)),
      docPickerProvider.overrideWithValue(FakeDocPicker(galleryResult: _photo)),
      clientDocsUploaderProvider.overrideWithValue(uploader),
    ]);
    await tester.enterText(find.byKey(const ValueKey('seller-client-form-name')), 'Yusupov Jasur');
    await _attachPhoto(tester);
    await _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));
    expect(uploader.calls, hasLength(1));
    expect(uploader.calls.single.clientId, 'm9');
    expect(uploader.calls.single.name, 'Yusupov Jasur');
    expect(uploader.calls.single.files, ['Holat hujjati 1.jpg']);
    expect(find.text('result:saved:true'), findsOneWidget);
  });

  testWidgets('a document that did not upload waits in My files (outbox) and the sheet says where', (tester) async {
    final uploader = _Uploader(fail: true);
    final container = await _open(tester, [
      ...clientsOverrides(previewClientsApi(conflict: clearJson)),
      docPickerProvider.overrideWithValue(FakeDocPicker(galleryResult: _photo)),
      clientDocsUploaderProvider.overrideWithValue(uploader),
    ]);
    await tester.enterText(find.byKey(const ValueKey('seller-client-form-name')), 'Yusupov Jasur');
    await _attachPhoto(tester);
    await _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));
    expect(find.text(_l.sellerClientsDocsFailedTitle(1)), findsOneWidget);
    expect(find.text(_l.sellerClientsDocsFailedLead), findsOneWidget);
    expect(container.read(shareOutboxProvider)?.map((f) => f.name), ['Holat hujjati 1.jpg']);
    await _tap(tester, find.text(_l.sellerClientsDocsLater));
    expect(find.text('result:saved:true'), findsOneWidget, reason: 'the client is saved either way');
    expect(container.read(shareOutboxProvider), isNotNull, reason: 'the scan is not lost');
  });
}
