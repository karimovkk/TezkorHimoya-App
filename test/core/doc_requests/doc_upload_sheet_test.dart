import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_upload_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'doc_requests_fakes.dart';
import 'doc_requests_test_app.dart';

const _list = 'GET /workspace/document-requests';

final _request = DocRequest.fromJson(drJson('r1', message: 'Ikkala tomoni ham'));

Future<void> _settle(WidgetTester tester, [int frames = 6]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppLocalizations, List<Object?>)> _open(WidgetTester tester, DrFakeApi api, FakeDocPicker picker) async {
  await tester.binding.setSurfaceSize(const Size(400, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final results = <Object?>[];
  await tester.pumpWidget(
    drRouterApp(
      DrSheetHost(results: results, open: (context) => showDocUploadSheet(context, _request)),
      overrides: drOverrides(api, picker: picker),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('open'));
  await _settle(tester);
  return (AppLocalizations.of(tester.element(find.byType(DocUploadSheet))), results);
}

void main() {
  late Directory tmp;
  late PickedDocFile pdf;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dr_upload');
    final f = File('${tmp.path}/scan.pdf')..writeAsBytesSync([0x25, 0x50, 0x44, 0x46, 0x2D, 1, 2, 3]);
    pdf = PickedDocFile(path: f.path, name: 'Pasport nusxasi.pdf', size: 1992294, source: DocPickSource.scan, pages: 2);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  testWidgets('no scanner → no "Skanerlash" row; with a scanner — it is first', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('r1')],
    });
    var (l, _) = await _open(tester, api, FakeDocPicker());
    expect(find.text(l.docRequestsSourceScan), findsNothing);
    expect(find.text(l.docRequestsSourceGallery), findsOneWidget);
    expect(find.text(l.docRequestsSourceFiles), findsOneWidget);
    expect(find.text(l.docRequestsSourceFilesHint(50)), findsOneWidget);
    expect(find.text('Ikkala tomoni ham'), findsOneWidget, reason: 'the lawyer\'s note is quoted');

    await tester.pumpWidget(const SizedBox());
    (l, _) = await _open(tester, api, FakeDocPicker(scanner: true));
    expect(find.text(l.docRequestsSourceScan), findsOneWidget);
    expect(find.text(l.docRequestsSourceScanHint), findsOneWidget);
  });

  testWidgets('scan → preview → send → progress → success; the temp copy is deleted', (tester) async {
    var sent = false;
    final api = DrFakeApi({
      _list: (_) => [drJson('r1', status: sent ? 'fulfilled' : 'requested')],
    });
    final gate = Completer<void>();
    api.onUpload = (_, onProgress, _) async {
      onProgress?.call(0.45);
      await gate.future;
      sent = true;
      return drJson('r1', status: 'fulfilled', file: drFile());
    };
    final picker = FakeDocPicker(scanner: true, scanResult: pdf);
    final (l, results) = await _open(tester, api, picker);
    await tester.tap(find.text(l.docRequestsSourceScan));
    await _settle(tester, 3);
    expect(picker.calls, ['scan:Pasport nusxasi']);
    expect(find.text(l.docRequestsPreview), findsOneWidget);
    expect(find.text(l.docRequestsPickAnother), findsOneWidget);
    expect(find.textContaining('PDF · 1.9 MB · '), findsOneWidget);
    expect(find.text(l.docRequestsSendCheck), findsOneWidget);

    await tester.tap(find.widgetWithText(WideButton, l.docRequestsSendFile));
    await _settle(tester, 2);
    expect(find.text(l.docRequestsUploading(45)), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // Yuklanayotganda oyna yopilmaydi.
    await tester.state<NavigatorState>(find.byType(Navigator).last).maybePop();
    await _settle(tester, 2);
    expect(find.byType(DocUploadSheet), findsOneWidget);

    gate.complete();
    await _settle(tester, 3);
    expect(find.byType(ProcessBadge), findsOneWidget);
    expect(find.text(l.docRequestsUploaded), findsOneWidget);
    expect(api.uploads.single.files, {'file': 'Pasport nusxasi.pdf'});
    expect(picker.discarded, [pdf.path]);
    await tester.pump(const Duration(milliseconds: 1300));
    await _settle(tester, 4);
    expect(results, [true]);
  });

  testWidgets('wrong type and too big: inline text, nothing is sent, the copy is dropped', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('r1')],
    });
    final exe = PickedDocFile(path: '${tmp.path}/a.exe', name: 'a.exe', size: 10, source: DocPickSource.files);
    final big = PickedDocFile(path: pdf.path, name: 'big.pdf', size: 60 * 1024 * 1024, source: DocPickSource.files);
    final picker = FakeDocPicker(filesResult: exe);
    final (l, _) = await _open(tester, api, picker);
    await tester.tap(find.text(l.docRequestsSourceFiles));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsErrType), findsOneWidget);
    expect(picker.lastExtensions, ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'webp']);
    picker.filesResult = big;
    await tester.tap(find.text(l.docRequestsSourceFiles));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsErrTooBig(50)), findsOneWidget);
    expect(picker.discarded, [exe.path, big.path]);
    expect(api.uploads, isEmpty);
  });

  testWidgets('cancel while uploading: back to the file, no error, the row is unchanged', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('r1')],
    });
    api.onUpload = (_, onProgress, cancel) async {
      onProgress?.call(0.3);
      await cancel!.whenCancel;
      throw ApiError.aborted();
    };
    final (l, _) = await _open(tester, api, FakeDocPicker(galleryResult: pdf));
    await tester.tap(find.text(l.docRequestsSourceGallery));
    await _settle(tester, 3);
    await tester.tap(find.widgetWithText(WideButton, l.docRequestsSendFile));
    await _settle(tester, 2);
    await tester.tap(find.widgetWithText(WideButton, l.commonCancel));
    await _settle(tester, 3);
    expect(find.widgetWithText(WideButton, l.docRequestsSendFile), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text(l.commonOffline), findsNothing);
  });

  testWidgets('409: "already sent" and only "Yopish"', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('r1')],
    });
    api.onUpload = (_, _, _) async => throw ApiError(409);
    final (l, results) = await _open(tester, api, FakeDocPicker(filesResult: pdf));
    await tester.tap(find.text(l.docRequestsSourceFiles));
    await _settle(tester, 3);
    await tester.tap(find.widgetWithText(WideButton, l.docRequestsSendFile));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsErrAlreadySent), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.docRequestsSendFile), findsNothing);
    await tester.tap(find.widgetWithText(WideButton, l.commonClose));
    await _settle(tester, 4);
    expect(results, [false]);
  });

  testWidgets('scanner says "unavailable": the row disappears with an explanation', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('r1')],
    });
    final picker = FakeDocPicker(scanner: true, error: const DocScanException('unavailable'));
    final (l, _) = await _open(tester, api, picker);
    await tester.tap(find.text(l.docRequestsSourceScan));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsErrNoScanner), findsOneWidget);
    expect(find.text(l.docRequestsSourceScan), findsNothing);
  });

  testWidgets('app lock on screen: no system picker is opened', (tester) async {
    final undo = AppLockTrip.registerBlocking(() => true);
    addTearDown(undo);
    final api = DrFakeApi({
      _list: (_) => [drJson('r1')],
    });
    final picker = FakeDocPicker(filesResult: pdf, galleryResult: pdf);
    final (l, _) = await _open(tester, api, picker);
    await tester.tap(find.text(l.docRequestsSourceFiles));
    await tester.tap(find.text(l.docRequestsSourceGallery));
    await _settle(tester, 3);
    expect(picker.calls, isEmpty);
  });

  testWidgets('closing the sheet drops the picked copy', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('r1')],
    });
    final picker = FakeDocPicker(filesResult: pdf);
    final (l, results) = await _open(tester, api, picker);
    await tester.tap(find.text(l.docRequestsSourceFiles));
    await _settle(tester, 3);
    await tester.tap(find.widgetWithText(WideButton, l.commonBack));
    await _settle(tester, 4);
    expect(results, [false]);
    expect(picker.discarded, [pdf.path]);
  });
}
