import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';

// FileOpener.openPath / sharePath (2026-11-21, uchrashuv yozuvlari): diskdagi
// fayl xotiraga o'qilmaydi — vaqtinchalik o'z papkasiga nusxa, tushunarli nom;
// ilova qulfi turganda hech narsa ochilmaydi.

const _paths = MethodChannel('plugins.flutter.io/path_provider');
const _share = MethodChannel('dev.fluttercommunity.plus/share');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final systemOpen = FileOpener.systemOpen;
  late Directory temp;
  late File source;
  late List<String> opened;
  late List<MethodCall> shared;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('file_opener_path_test');
    source = File('${temp.path}/store/20261121-130500-a1b2.wav')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(4096, 7));
    opened = [];
    shared = [];
    FileOpener.systemOpen = (path) async {
      opened.add(path);
      return true;
    };
    messenger
      ..setMockMethodCallHandler(_paths, (call) async => '${temp.path}/tmp')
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

  test('openPath copies into its own temp folder with the friendly name and opens it', () async {
    expect(await FileOpener.openPath(source.path, name: 'TezkorHimoya-Aziz-2026-11-21-18-05.wav'), isTrue);
    final path = opened.single;
    expect(path, startsWith('${temp.path}/tmp/downloads/'));
    expect(path, endsWith('/TezkorHimoya-Aziz-2026-11-21-18-05.wav'));
    expect(File(path).lengthSync(), 4096);
    expect(source.existsSync(), isTrue, reason: 'the original stays');
  });

  test('openPath reuses its copy for the same recording; dropPathCopies removes it at once', () async {
    expect(await FileOpener.openPath(source.path, name: 'Ish.wav'), isTrue);
    expect(await FileOpener.openPath(source.path, name: 'Ish.wav'), isTrue);
    expect(opened, hasLength(2));
    expect(opened.toSet(), hasLength(1), reason: 'no second 100 MB copy');
    await FileOpener.dropPathCopies();
    expect(File(opened.first).existsSync(), isFalse);
    expect(File(opened.first).parent.existsSync(), isFalse);
    expect(source.existsSync(), isTrue);
    expect(await FileOpener.openPath(source.path, name: 'Ish.wav'), isTrue);
    expect(File(opened.last).existsSync(), isTrue, reason: 'a fresh copy after the drop');
    await FileOpener.dropPathCopies();
  });

  test('sharePath shares a copy with the mime type; unsafe names are cleaned', () async {
    expect(await FileOpener.sharePath(source.path, name: '../../x/Ish: 1.wav', mime: 'audio/wav'), isTrue);
    final args = shared.single.arguments as Map;
    final paths = (args['paths'] as List).cast<String>();
    expect(paths.single, startsWith('${temp.path}/tmp/downloads/'));
    expect(paths.single, endsWith('/Ish_ 1.wav'));
    expect((args['mimeTypes'] as List).single, 'audio/wav');
  });

  test('a missing file opens nothing; no name → the file own name', () async {
    expect(await FileOpener.openPath('${temp.path}/none.wav'), isFalse);
    expect(await FileOpener.sharePath(''), isFalse);
    expect(opened, isEmpty);
    expect(shared, isEmpty);
    expect(await FileOpener.openPath(source.path), isTrue);
    expect(opened.single, endsWith('/20261121-130500-a1b2.wav'));
  });

  test('nothing opens over the app lock', () async {
    final undo = AppLockTrip.registerBlocking(() => true);
    addTearDown(undo);
    expect(await FileOpener.openPath(source.path, name: 'a.wav'), isFalse);
    expect(await FileOpener.sharePath(source.path, name: 'a.wav'), isFalse);
    expect(opened, isEmpty);
    expect(shared, isEmpty);
  });
}
