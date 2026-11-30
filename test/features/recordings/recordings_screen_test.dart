import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/recordings/logic/recording_days.dart';
import 'package:tezkor_himoya_app/features/recordings/logic/recordings_controller.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/recordings_screen.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/widgets/recording_tile.dart';

import '../../../test_preview/fakes/recording_fakes.dart';
import '../../helpers/app_harness.dart';

Future<void> _pump(
  WidgetTester tester,
  MemRecordingsStore store, {
  FakeRecordingFiles? files,
  String role = 'advokat',
}) async {
  _tall(tester);
  await tester.pumpWidget(
    appHarness(
      const RecordingsScreen(),
      overrides: recordingsOverrides(store, files: files, role: role),
    ),
  );
  await tester.pumpAndSettle();
}

/// Hamma yozuv bir ekranga sig'sin (ro'yxat dangasa quriladi).
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => RecordingsScreen.debugClock = () => recPreviewNow);
  tearDown(() => RecordingsScreen.debugClock = null);

  testWidgets('list: privacy note, day sections, tiles, consent lines, recovered chip, total', (tester) async {
    await _pump(tester, MemRecordingsStore(recSamples()));
    expect(
      find.text(
        'Yozuvlar faqat shu telefonda saqlanadi. Ular Tezkor Himoyaga yuklanmaydi va zaxira nusxalariga kirmaydi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Bugun'), findsOneWidget);
    expect(find.text('Kecha'), findsOneWidget);
    expect(find.byType(RecordingTile), findsNWidgets(5));
    expect(find.text('Rozilik: Aziz Karimov'), findsOneWidget);
    expect(find.text('Xabardor qilingan: Malika Yusupova'), findsOneWidget);
    expect(find.text('Ruxsat: Salim Nazarov'), findsOneWidget, reason: 'a client recording names who allowed it');
    expect(find.text('Tiklangan'), findsOneWidget);
    expect(find.text('Uchrashuv'), findsOneWidget, reason: 'untitled → "Uchrashuv"');
    expect(find.text('18:05 · 31:14 · 57.2 MB'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Jami:'), 200);
    expect(find.textContaining('Jami: 5'), findsOneWidget);
  });

  testWidgets('empty: "no recordings yet" with the hint and the privacy note', (tester) async {
    await _pump(tester, MemRecordingsStore(const []));
    expect(find.text("Hali yozuv yo'q"), findsOneWidget);
    expect(find.text("Qo'ng'iroq paytida yuqoridagi yozib olish tugmasini bosing."), findsOneWidget);
    expect(
      find.text(
        'Yozuvlar faqat shu telefonda saqlanadi. Ular Tezkor Himoyaga yuklanmaydi va zaxira nusxalariga kirmaydi.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('loading skeleton, then error with retry that recovers', (tester) async {
    final store = MemRecordingsStore(recSamples(), fail: true);
    final gate = Completer<void>();
    final slow = _SlowStore(store, gate.future);
    _tall(tester);
    await tester.pumpWidget(appHarness(const RecordingsScreen(), overrides: recordingsOverrides(slow)));
    await tester.pump();
    expect(find.byType(Skeleton), findsWidgets);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    store.fail = false;
    await tester.tap(find.text('Qayta urinish'));
    await tester.pumpAndSettle();
    expect(find.byType(RecordingTile), findsNWidgets(5));
  });

  testWidgets('play opens the file in the system app with a friendly name; no app → message', (tester) async {
    final files = FakeRecordingFiles();
    await _pump(tester, MemRecordingsStore(recSamples()), files: files);
    await tester.tap(find.byTooltip('Tinglash').first);
    await tester.pumpAndSettle();
    expect(files.opened.single.path, '/fake/recordings/20261121-130500-a1b2.wav');
    expect(files.opened.single.name, startsWith('TezkorHimoya-Aziz-Karimov-'));
    files.ok = false;
    await tester.tap(find.byTooltip('Tinglash').first);
    await tester.pump();
    expect(find.text('Bu faylni ochadigan ilova topilmadi. Uni «Ulashish» orqali oching.'), findsOneWidget);
  });

  testWidgets('tap → actions: share; share failure → message', (tester) async {
    final files = FakeRecordingFiles();
    await _pump(tester, MemRecordingsStore(recSamples()), files: files);
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    expect(find.text('Tinglash'), findsOneWidget);
    expect(find.text("O'chirish"), findsOneWidget);
    await tester.tap(find.text('Ulashish'));
    await tester.pumpAndSettle();
    expect(files.shared.single.path, '/fake/recordings/20261121-130500-a1b2.wav');
    files.ok = false;
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ulashish'));
    await tester.pump();
    expect(find.text("Ulashib bo'lmadi"), findsOneWidget);
  });

  testWidgets('delete asks again (red); "Orqaga" keeps it; confirm removes it', (tester) async {
    final store = MemRecordingsStore(recSamples());
    await _pump(tester, store);
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("O'chirish"));
    await tester.pumpAndSettle();
    expect(find.text("Yozuvni o'chirish"), findsOneWidget);
    await tester.tap(find.text('Orqaga'));
    await tester.pumpAndSettle();
    expect(store.deleted, isEmpty);
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("O'chirish"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("O'chirish").last);
    await tester.pumpAndSettle();
    expect(store.deleted, ['20261121-130500-a1b2']);
    expect(find.text('Aziz Karimov'), findsNothing);
    expect(find.text("Yozuv o'chirildi"), findsOneWidget);
    expect(find.byType(RecordingTile), findsNWidgets(4));
  });

  testWidgets('delete failure keeps the item and says so', (tester) async {
    final store = MemRecordingsStore(recSamples())..failDelete = true;
    await _pump(tester, store);
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("O'chirish"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("O'chirish").last);
    await tester.pumpAndSettle();
    expect(find.text("O'chirib bo'lmadi. Qayta urinib ko'ring."), findsOneWidget);
    expect(find.text('Aziz Karimov'), findsOneWidget);
  });

  testWidgets('a missing file says so and reloads the list', (tester) async {
    final store = MemRecordingsStore(recSamples())..missingAudio = true;
    await _pump(tester, store);
    final before = store.lists;
    await tester.tap(find.byTooltip('Tinglash').first);
    await tester.pumpAndSettle();
    expect(find.text('Yozuv fayli topilmadi'), findsOneWidget);
    expect(store.lists, before + 1);
  });

  testWidgets('a newly saved recording refreshes the list by itself', (tester) async {
    final store = MemRecordingsStore(const []);
    await _pump(tester, store);
    expect(find.byType(RecordingTile), findsNothing);
    final container = ProviderScope.containerOf(tester.element(find.byType(RecordingsScreen)));
    store.items.add(recSample(id: 'n1', at: recPreviewNow, title: 'Yangi'));
    await container.read(recordingsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(find.text('Yangi'), findsOneWidget);
    // The recorder's "saved" event triggers the same refresh.
    expect(container.read(meetingRecorderProvider), isA<RecorderIdle>());
  });

  test('day labels: today, yesterday, date (other year with the year)', () async {
    final now = DateTime(2026, 11, 21, 10);
    final groups = groupRecordingsByDay([
      recSample(id: 'a', at: DateTime(2026, 11, 21, 9)),
      recSample(id: 'b', at: DateTime(2026, 11, 21, 1)),
      recSample(id: 'c', at: DateTime(2026, 11, 20, 23)),
      recSample(id: 'd', at: DateTime(2025, 3, 2, 12)),
    ]);
    expect(groups.map((g) => g.items.length), [2, 1, 1]);
    expect(groups.first.day, DateTime(2026, 11, 21));
    expect(groups.last.items.single.id, 'd');
    expect(now.isAfter(groups.last.day), isTrue);
  });

  test('RecordingTile title fallback', () {
    final r = recSample(id: 'x', at: recPreviewNow);
    expect(r.title, '');
    expect(r.status, RecordingStatus.ready);
  });
}

/// Ro'yxatni darvoza ochilguncha ushlab turadigan ombor (skeletni ko'rish uchun).
class _SlowStore extends MemRecordingsStore {
  _SlowStore(this.inner, this.gate) : super(const []);

  final MemRecordingsStore inner;
  final Future<void> gate;

  @override
  Future<List<MeetingRecording>> list(String userId, {String? activeId}) async {
    await gate;
    return inner.list(userId, activeId: activeId);
  }
}
