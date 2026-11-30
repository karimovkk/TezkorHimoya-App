// 📎 oynasi — Telegram'dagidek (2026-11-28, egasi): tepada × va albom ("So'nggilar ▾"), galereya to'ri (birinchi
// katak — Kamera, tanlanganlar raqamlanadi), pastda Galereya · Fayl · Skaner (skaner bo'lsa) · Hujjat so'rash
// (advokat, buyurtma xonasi). Galereyadan «Yuborish · N» — darhol yuboriladi; kamera surati va skan PDF'i
// navbatga tushadi. Ruxsat yo'q — tushuntirish va "Sozlamalarni ochish"; iOS cheklangan ruxsat — "Boshqa rasmlarni
// tanlash"; galereyasiz (Android) — "Galereyani ochish". Kamera ruxsati rad etilsa — "Sozlamalarni ochish" oynasi.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_gallery.dart';
import 'package:tezkor_himoya_app/features/chat/logic/picked_chat_file.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_attach_menu.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_attach_sheet.dart';

import '../../core/voice_note/fake_voice_platform.dart';
import '../../helpers/app_harness.dart';

class FakeCamera implements ChatCamera {
  PickedChatFile? shot;
  String? error;
  int opened = 0;

  @override
  Future<PickedChatFile?> takePhoto() async {
    opened++;
    final e = error;
    if (e != null) throw ChatCameraException(e);
    return shot;
  }
}

class FakeDocPicker implements DocPicker {
  FakeDocPicker({this.available = true});

  bool available;
  PickedDocFile? scanned;
  final titles = <String>[];

  @override
  Future<bool> scannerAvailable() async => available;

  @override
  Future<PickedDocFile?> scan({required String title}) async {
    titles.add(title);
    return scanned;
  }

  @override
  Future<PickedDocFile?> gallery({required String title}) async => null;

  @override
  Future<PickedDocFile?> files({required List<String> extensions}) async => null;

  @override
  Future<void> discard(PickedDocFile file) async {}
}

/// Soxta galereya: albomlar va rasmlar xotirada, fayl — vaqtinchalik papkada.
class FakeGallery implements ChatGallery {
  FakeGallery(this.dir);

  final Directory dir;
  GalleryAccess access = GalleryAccess.unsupported;
  Map<String, List<GalleryItem>> albumItems = {};
  List<GalleryAlbum> albumList = const [];
  int settingsOpened = 0;
  int moreAccessOpened = 0;
  final pages = <String>[];

  void photos(int n, {String album = 'all', bool video = false}) {
    albumList = [
      GalleryAlbum(id: 'all', name: 'Recents', count: n, all: true),
      const GalleryAlbum(id: 'selfie', name: 'Selfi', count: 1),
    ];
    albumItems = {
      'all': [
        for (var i = 0; i < n; i++)
          GalleryItem(
            id: 'p$i',
            video: video && i == 0,
            duration: video && i == 0 ? const Duration(seconds: 75) : .zero,
          ),
      ],
      'selfie': [const GalleryItem(id: 's0')],
    };
  }

  @override
  bool get supported => access != GalleryAccess.unsupported;

  @override
  Future<GalleryAccess> request() async => access;

  @override
  Future<List<GalleryAlbum>> albums() async => albumList;

  @override
  Future<List<GalleryItem>> page(String album, {required int page, int size = 60}) async {
    pages.add('$album:$page');
    final all = albumItems[album] ?? const [];
    final from = page * size;
    if (from >= all.length) return const [];
    return all.sublist(from, (from + size).clamp(0, all.length));
  }

  @override
  Future<Uint8List?> thumbnail(GalleryItem item) async => null;

  @override
  Future<PickedChatFile?> fileOf(GalleryItem item) async {
    final f = File('${dir.path}/${item.id}.jpg')..writeAsBytesSync(List.filled(2048, 7));
    return PickedChatFile(path: f.path, name: 'IMG_${item.id}.jpg', size: 2048);
  }

  @override
  Future<void> moreAccess() async {
    moreAccessOpened++;
    photos(4);
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// 📎 tugmasi: natija [picked] ga.
class _Attach extends ConsumerWidget {
  const _Attach({required this.onPicked, this.docAsk});

  final ValueChanged<ChatAttachPicked> onPicked;
  final ({String id, String name})? docAsk;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async => onPicked(await pickChatAttachments(context, ref, docAsk: docAsk)),
        child: const Text('plus'),
      ),
    ),
  );
}

void main() {
  late FakeCamera camera;
  late FakeDocPicker picker;
  late FakeVoicePlatform platform;
  late FakeGallery gallery;
  late Directory dir;
  ChatAttachPicked? picked;

  setUp(() {
    camera = FakeCamera();
    picker = FakeDocPicker();
    platform = FakeVoicePlatform();
    dir = Directory.systemTemp.createTempSync('chat_attach');
    gallery = FakeGallery(dir);
    picked = null;
  });
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester, [int frames = 8]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, {({String id, String name})? docAsk}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appHarness(
        _Attach(onPicked: (v) => picked = v, docAsk: docAsk),
        overrides: [
          ...voiceOverrides(platform),
          chatCameraProvider.overrideWithValue(camera),
          docPickerProvider.overrideWithValue(picker),
          chatGalleryProvider.overrideWithValue(gallery),
        ],
      ),
    );
    await tester.tap(find.text('plus'));
    await settle(tester);
  }

  testWidgets('Telegram order: Kamera first, bottom bar Galereya · Fayl · Skaner · Hujjat so\'rash', (tester) async {
    gallery
      ..access = GalleryAccess.full
      ..photos(3);
    await open(tester, docAsk: (id: 'c-1', name: 'Aziz Karimov'));
    expect(find.text("So'nggilar"), findsOneWidget, reason: 'album title on top');
    expect(find.byKey(ChatAttachSheet.cameraKey), findsOneWidget);
    final tabs = ['Galereya', 'Fayl', 'Skaner', "Hujjat so'rash"];
    for (var i = 0; i < tabs.length; i++) {
      expect(find.text(tabs[i]), findsOneWidget, reason: tabs[i]);
      if (i > 0) {
        expect(
          tester.getCenter(find.text(tabs[i])).dx,
          greaterThan(tester.getCenter(find.text(tabs[i - 1])).dx),
          reason: '${tabs[i - 1]} left of ${tabs[i]}',
        );
      }
    }
    // Panel — ekran pastida, to'r ustida.
    expect(tester.getCenter(find.text('Fayl')).dy, greaterThan(700));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no scanner (simulator, no Play services) and a client: no Skaner, no Hujjat so\'rash', (tester) async {
    picker.available = false;
    await open(tester);
    expect(find.text('Skaner'), findsNothing);
    expect(find.text("Hujjat so'rash"), findsNothing);
    expect(find.text('Galereya'), findsOneWidget);
    expect(find.text('Fayl'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('without a gallery (Android): Kamera and "Galereyani ochish" cells', (tester) async {
    await open(tester);
    expect(find.byKey(ChatAttachSheet.cameraKey), findsOneWidget);
    expect(find.text('Galereyani ochish'), findsOneWidget);
    expect(find.text('Galereyaga ruxsat berilmagan'), findsNothing);
    expect(find.text('Fayl biriktirish'), findsOneWidget, reason: 'no "So\'nggilar" without a gallery');
    // Ikki katak — bitta to'la qator.
    expect(
      tester.getCenter(find.text('Galereyani ochish')).dy,
      moreOrLessEquals(tester.getCenter(find.byKey(ChatAttachSheet.cameraKey)).dy, epsilon: 24),
    );
    await tester.tap(find.text('Galereyani ochish'));
    await settle(tester);
    expect(find.byType(ChatAttachSheet), findsNothing, reason: 'the system picker takes over');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('iPhone grid: pick two → numbered 1, 2 in pick order; «Yuborish · 2» sends both at once', (tester) async {
    gallery
      ..access = GalleryAccess.full
      ..photos(5, video: true);
    await open(tester);
    expect(find.byKey(const ValueKey('attach-p0')), findsOneWidget);
    expect(find.text('1:15'), findsOneWidget, reason: 'video length on the cell');
    await tester.tap(find.byKey(const ValueKey('attach-p2')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const ValueKey('attach-p1')));
    await settle(tester, 4);
    expect(find.descendant(of: find.byKey(const ValueKey('attach-p2')), matching: find.text('1')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('attach-p1')), matching: find.text('2')), findsOneWidget);
    expect(find.text('Yuborish · 2'), findsOneWidget);
    expect(find.text('Fayl'), findsNothing, reason: 'the bar gives way to the send button');
    // Bekor qilish va qayta tanlash.
    await tester.tap(find.byKey(const ValueKey('attach-p2')));
    await settle(tester, 3);
    expect(find.text('Yuborish · 1'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('attach-p1')), matching: find.text('1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('attach-p3')));
    await settle(tester, 3);
    await tester.tap(find.byKey(ChatAttachSheet.sendKey));
    await settle(tester);
    expect(picked?.send, isTrue);
    expect(picked?.files.map((f) => f.name), ['IMG_p1.jpg', 'IMG_p3.jpg']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('more than 10: the 11th is not picked, a short note says why', (tester) async {
    gallery
      ..access = GalleryAccess.full
      ..photos(14);
    await open(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await settle(tester, 3);
    for (var i = 0; i < 11; i++) {
      final cell = find.byKey(ValueKey('attach-p$i'));
      await tester.ensureVisible(cell);
      await tester.pump();
      await tester.tap(cell, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await settle(tester, 3);
    expect(find.text('Yuborish · 10'), findsOneWidget);
    expect(find.text('Bir yuborishda ko\'pi bilan 10 ta'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('albums: "So\'nggilar ▾" lists albums; another album loads its own photos', (tester) async {
    gallery
      ..access = GalleryAccess.full
      ..photos(3);
    await open(tester);
    await tester.tap(find.text("So'nggilar"));
    await settle(tester);
    await tester.tap(find.text('Selfi'));
    await settle(tester);
    expect(find.byKey(const ValueKey('attach-s0')), findsOneWidget);
    expect(find.byKey(const ValueKey('attach-p0')), findsNothing);
    expect(gallery.pages, contains('selfie:0'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('denied: an explanation and "Sozlamalarni ochish"; the camera still works', (tester) async {
    gallery.access = GalleryAccess.denied;
    await open(tester);
    expect(find.text('Galereyaga ruxsat berilmagan'), findsOneWidget);
    await tester.tap(find.text('Sozlamalarni ochish'));
    await settle(tester, 2);
    expect(gallery.settingsOpened, 1);
    expect(find.byKey(ChatAttachSheet.cameraKey), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('limited (iOS «selected photos»): "Boshqa rasmlarni tanlash" asks for more and reloads', (tester) async {
    gallery
      ..access = GalleryAccess.limited
      ..photos(1);
    await open(tester);
    expect(find.byKey(const ValueKey('attach-p1')), findsNothing);
    await tester.tap(find.text('Boshqa rasmlarni tanlash'));
    await settle(tester);
    expect(gallery.moreAccessOpened, 1);
    expect(find.byKey(const ValueKey('attach-p3')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('camera: the photo goes to the tray (temp, deleted after sending), not sent at once', (tester) async {
    final f = File('${dir.path}/photo.jpg')..writeAsBytesSync(List.filled(4096, 1));
    camera.shot = PickedChatFile(path: f.path, name: 'photo-1732.jpg', size: 4096, temp: true);
    await open(tester);
    await tester.tap(find.byKey(ChatAttachSheet.cameraKey));
    await settle(tester);
    expect(camera.opened, 1);
    expect(picked?.files.single.name, 'photo-1732.jpg');
    expect(picked?.files.single.temp, isTrue);
    expect(picked?.send, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('camera denied → "Kameraga ruxsat yo\'q" with "Sozlamalarni ochish"; no camera → a short note', (
    tester,
  ) async {
    camera.error = 'camera_access_denied';
    await open(tester);
    await tester.tap(find.byKey(ChatAttachSheet.cameraKey));
    await settle(tester);
    expect(find.text("Kameraga ruxsat yo'q"), findsOneWidget);
    await tester.tap(find.text('Sozlamalarni ochish'));
    await settle(tester);
    expect(platform.settingsOpened, 1);
    expect(picked?.files, isEmpty);

    camera.error = 'no_available_camera';
    await tester.tap(find.text('plus'));
    await settle(tester);
    await tester.tap(find.byKey(ChatAttachSheet.cameraKey));
    await settle(tester);
    expect(find.text('Bu telefonda kamera topilmadi'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('scan → one PDF in the tray, named "Hujjat skani HH-MM.pdf"', (tester) async {
    final f = File('${dir.path}/scan.pdf')..writeAsBytesSync(List.filled(2048, 2));
    picker.scanned = PickedDocFile(
      path: f.path,
      name: 'Hujjat skani 14-05.pdf',
      size: 2048,
      source: DocPickSource.scan,
    );
    await open(tester);
    await tester.tap(find.text('Skaner'));
    await settle(tester);
    expect(picker.titles.single, matches(RegExp(r'^Hujjat skani \d\d-\d\d$')));
    expect(picked?.files.single.name, 'Hujjat skani 14-05.pdf');
    expect(picked?.files.single.temp, isTrue);
    expect(picked?.send, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a file the server would refuse is not added (short note why)', (tester) async {
    final f = File('${dir.path}/big.jpg')..writeAsBytesSync([1]);
    camera.shot = PickedChatFile(path: f.path, name: 'photo-1.jpg', size: 60 * 1024 * 1024, temp: true);
    await open(tester);
    await tester.tap(find.byKey(ChatAttachSheet.cameraKey));
    await settle(tester);
    expect(picked?.files, isEmpty);
    expect(find.textContaining('50 MB'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('× closes without picking anything', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(ChatAttachSheet.closeKey));
    await settle(tester);
    expect(find.byType(ChatAttachSheet), findsNothing);
    expect(picked?.files, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
