import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';
import 'package:tezkor_himoya_app/core/widgets/screen_privacy_scope.dart';

import 'docx_fixture.dart';

// FileOpener.open: PDF va Word — ilova ichidagi hujjat ko'ruvchisi (ildiz
// navigatorida); boshqalari va navigator hali yo'q — tizim ilovasi (OpenFilex).

const _paths = MethodChannel('plugins.flutter.io/path_provider');
const _share = MethodChannel('dev.fluttercommunity.plus/share');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temp;
  late List<String> system;
  late List<MethodCall> shared;
  final systemOpen = FileOpener.systemOpen;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('file_opener_test');
    PdfPageImages.tempDirectory = () async => temp;
    system = [];
    shared = [];
    // Tizim ilovasi o'rniga (kompyuterda OpenFilex faylni haqiqiy ilovada ochardi).
    FileOpener.systemOpen = (path) async {
      system.add(path);
      return true;
    };
    messenger
      ..setMockMethodCallHandler(_paths, (call) async => temp.path)
      ..setMockMethodCallHandler(_share, (call) async {
        shared.add(call);
        return 'dev.fluttercommunity.plus/share/success';
      });
  });

  tearDown(() {
    FileOpener.systemOpen = systemOpen;
    messenger
      ..setMockMethodCallHandler(_paths, null)
      ..setMockMethodCallHandler(_share, null);
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  /// Ilovadagidek: GoRouter ildiz navigatori `rootNavigatorKey`, ko'ruvchi yo'li `Routes.docViewer`.
  Future<void> pumpApp(WidgetTester tester) async {
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: Routes.docViewer,
          builder: (_, s) => DocViewerScreen(args: s.extra is DocViewerArgs ? s.extra! as DocViewerArgs : null),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> realWait(WidgetTester tester, [int ms = 300]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Word opens in the in-app viewer: readable title, "Word hujjati · N bet", share; not protected', (
    tester,
  ) async {
    await pumpApp(tester);
    final file = DownloadedFile(bytes: docxPreviewSample(), fileName: 'Ijara_shartnomasi.docx');
    expect(await FileOpener.open(file), isTrue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(find.text('Ijara shartnomasi'), findsOneWidget);
    expect(find.textContaining('Word hujjati'), findsOneWidget);
    expect(find.text('Ulashish'), findsOneWidget);
    expect(find.byType(ScreenPrivacyScope), findsNothing);
    // Fonda (isolate) o'qiladi — haqiqiy vaqt kerak.
    final counted = find.textContaining(RegExp(r'^Word hujjati · \d+ bet$'));
    for (var i = 0; i < 20 && counted.evaluate().isEmpty; i++) {
      await realWait(tester, 200);
    }
    expect(counted, findsOneWidget, reason: 'parsed in the background, laid out');
    expect(system, isEmpty, reason: 'the system viewer is not used');

    // "Ulashish" — tizimning ulashish oynasi (fayl vaqtinchalik papkadan).
    await tester.tap(find.text('Ulashish'));
    for (var i = 0; i < 10 && shared.isEmpty; i++) {
      await realWait(tester, 100);
    }
    expect(shared, hasLength(1));
    expect((shared.single.arguments as Map)['paths'].toString(), contains('Ijara_shartnomasi.docx'));

    // Orqaga — ilova.
    await tester.tap(find.byIcon(AppIcons.back));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('PDF (by content type, no name) opens in the viewer with "PDF"', (tester) async {
    await pumpApp(tester);
    final file = DownloadedFile(bytes: '%PDF-1.7\n'.codeUnits, fileName: '', contentType: 'application/pdf');
    expect(await FileOpener.open(file, fallbackName: 'contract.pdf'), isTrue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(find.text('contract'), findsOneWidget);
    expect(find.textContaining('PDF'), findsOneWidget);
    expect(system, isEmpty);
  });

  testWidgets('images and old .doc still open in the system app', (tester) async {
    await pumpApp(tester);
    const png = DownloadedFile(bytes: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A], fileName: 'rasm.png');
    late bool ok;
    await tester.runAsync(() async => ok = await FileOpener.open(png));
    expect(ok, isTrue);
    expect(system, hasLength(1));
    // Har nusxa o'z papkasida (nomlar to'qnashmaydi, o'chirish oson).
    expect(system.single, matches(RegExp(r'/downloads/[0-9a-f]{16}/rasm\.png$')));
    const doc = DownloadedFile(bytes: [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1], fileName: 'eski.doc');
    await tester.runAsync(() async => ok = await FileOpener.open(doc));
    expect(system, hasLength(2));
    await tester.pump();
    expect(find.byType(DocViewerScreen), findsNothing);
  });

  testWidgets('no app (navigator not built yet): PDF falls back to the system app', (tester) async {
    await tester.pumpWidget(const SizedBox());
    expect(rootNavigatorKey.currentContext, isNull);
    late bool ok;
    await tester.runAsync(
      () async => ok = await FileOpener.open(DownloadedFile(bytes: '%PDF-1.4'.codeUnits, fileName: 'shartnoma.pdf')),
    );
    expect(ok, isTrue);
    expect(system.single, endsWith('/shartnoma.pdf'));
    expect(system.single, contains('/downloads/'));
  });

  testWidgets('temporary copies older than an hour are swept on the next file action', (tester) async {
    final root = Directory('${temp.path}/downloads')..createSync(recursive: true);
    final old = Directory('${root.path}/0123456789abcdef')..createSync();
    final oldFile = File('${old.path}/eski_shartnoma.pdf')..writeAsBytesSync([1, 2, 3]);
    final flat = File('${root.path}/avvalgi_versiya.pdf')..writeAsBytesSync([1]);
    final past = DateTime.now().subtract(FileOpener.keepFor + const Duration(minutes: 5));
    oldFile.setLastModifiedSync(past);
    flat.setLastModifiedSync(past);
    // Papkaning o'z vaqti ham eski.
    await tester.runAsync(() async {
      await Process.run('touch', ['-t', _touchStamp(past), old.path]);
    });
    final fresh = Directory('${root.path}/fedcba9876543210')..createSync();
    File('${fresh.path}/yangi.pdf').writeAsBytesSync([1]);

    late File saved;
    await tester.runAsync(
      () async => saved = await FileOpener.save(const DownloadedFile(bytes: [7], fileName: 'a.png')),
    );
    expect(saved.existsSync(), isTrue);
    expect(old.existsSync(), isFalse, reason: 'an old copy is deleted');
    expect(flat.existsSync(), isFalse, reason: 'flat files from earlier versions too');
    expect(fresh.existsSync(), isTrue, reason: 'a recent copy stays (another app may still read it)');
  });
}

/// `touch -t` vaqti: YYYYMMDDhhmm.
String _touchStamp(DateTime t) => '${t.year}${_pad2(t.month)}${_pad2(t.day)}${_pad2(t.hour)}${_pad2(t.minute)}';

String _pad2(int v) => v.toString().padLeft(2, '0');
