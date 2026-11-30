import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/case_ai_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/case_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_status_entry.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/case_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/case_ai_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/cases_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/case_detail_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cases_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_job_card.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

/// Telefondagi tasdiqlangan natijalar — xotirada (Keychain'siz).
class _MemoryStore implements CaseAiStore {
  final items = <String, CaseAiApproved>{};
  bool failWrite = false;

  @override
  Future<CaseAiApproved?> read(String userId, String caseId, CaseAiTool tool) async =>
      items[CaseAiStore.key(userId, caseId, tool)];

  @override
  Future<CaseAiApproved> write(String userId, String caseId, CaseAiTool tool, String text, DateTime at) async {
    if (failWrite) throw StateError('keychain');
    return items[CaseAiStore.key(userId, caseId, tool)] = CaseAiApproved(text: text, at: at);
  }

  @override
  Future<void> wipe({String keep = ''}) async =>
      items.removeWhere((k, _) => keep.isEmpty || !k.startsWith('case_ai.$keep.'));
}

Map<String, dynamic> _case(String id, String status, {String client = '', String next = '', String type = ''}) => {
  'id': id,
  'case_type': type.isEmpty ? 'Ish $id' : type,
  'status': status,
  'case_number': 'CASE-$id',
  'client_user_id': client,
  'next_action': next,
};

FakeWorkApi _casesApi({Map<String, WorkRoute> extra = const {}}) => FakeWorkApi({
  'GET /lawyers/me/cases': (_, _) => {
    'items': [
      _case('c1', 'court', client: 'u1', next: 'Guvohlarni tayyorlash', type: 'Mehnat nizosi'),
      _case('c2', 'investigation', client: 'u2', type: 'Firibgarlik'),
      _case('c3', 'appeal', type: 'Ajrim'),
      _case('c4', 'completed', type: 'Kvartira nizosi'),
    ],
  },
  'GET /lawyers/me/clients': (_, _) => {
    'items': [
      {'id': 'u1', 'name': 'Aziz Karimov'},
      {'id': 'u2', 'name': 'Rustam Nazarov'},
    ],
  },
  ...extra,
});

Future<void> _frames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<AppLocalizations> _pumpCases(WidgetTester tester, Widget screen, FakeWorkApi api, _MemoryStore store) async {
  await tester.binding.setSurfaceSize(const Size(400, 2600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    appHarness(screen, overrides: [...workOverrides(api), caseAiStoreProvider.overrideWithValue(store)]),
  );
  await _frames(tester);
  return AppLocalizations.of(tester.element(find.byType(screen.runtimeType)));
}

void main() {
  test('SellerCase.fromJson: zaxira kalitlari', () {
    final c = SellerCase.fromJson({
      'id': 'case-1',
      'work_id': 'CASE-9M36Z',
      'case_type': 'Jinoiy ish',
      'stage': 'Tergov',
      'status': 'investigation',
      'nextAction': 'Guvohlarni so\'roq qilish',
      'deadlineAt': '2026-12-01T09:00:00Z',
      'description': 'Tavsif',
      'client_user_id': 'u-1',
      'order_id': 'o-1',
    });
    expect(c.caseNumber, 'CASE-9M36Z', reason: 'case_number bo\'lmasa work_id');
    expect(c.caseType, 'Jinoiy ish');
    expect(c.title, 'Jinoiy ish');
    expect(c.nextAction, "Guvohlarni so'roq qilish");
    expect(c.deadlineAt, DateTime.utc(2026, 12, 1, 9));
    expect(c.clientUserId, 'u-1');
    expect(c.orderId, 'o-1');
    final next = c.copyWith(status: 'court');
    expect(next.status, 'court');
    expect(next.stage, 'Tergov');
  });

  test('CaseClient va OrderStatusEntry', () {
    final cl = CaseClient.fromJson({'id': 'u-1', 'name': 'Mijoz', 'phone': '+998'});
    expect(cl.name, 'Mijoz');
    final e = OrderStatusEntry.fromJson({'stage': 'in_progress', 'note': 'n', 'at': '2026-11-13T10:00:00Z'});
    expect(e.status, 'in_progress');
    expect(e.at, DateTime.utc(2026, 11, 13, 10));
  });

  test('CasesState: mijoz ismi va qidiruv', () {
    final s = CasesState(
      cases: [
        SellerCase.fromJson({'id': 'a', 'client_user_id': 'u-1'}),
        SellerCase.fromJson({'id': 'b'}),
      ],
      clientNames: const {'u-1': 'Ali'},
    );
    expect(s.clientOf(s.cases.first), 'Ali');
    expect(s.clientOf(s.cases.last), isEmpty);
    expect(s.byId('b')!.id, 'b');
    expect(s.byId('z'), isNull);
  });

  test('CaseRules: holatlar va advokat o\'tishlari', () {
    expect(CaseRules.statuses, contains('appeal'));
    expect(CaseRules.sellerNextStatuses('paid'), ['started', 'in_progress']);
    expect(CaseRules.sellerNextStatuses('in_progress'), ['result_ready', 'delivered']);
    expect(CaseRules.sellerNextStatuses('NEW'), ['waiting_info', 'waiting_docs']);
    expect(CaseRules.sellerNextStatuses('completed'), isEmpty);
    expect(CaseRules.sellerNextStatuses('unknown'), isEmpty);
  });

  test('CaseRules: yopilgan, muddati o\'tgan va tartib (2026-11-21)', () {
    final now = DateTime.utc(2026, 11, 21, 12);
    SellerCase c(String id, String status, [Duration? due]) => SellerCase.fromJson({
      'id': id,
      'status': status,
      if (due != null) 'deadline_at': now.add(due).toIso8601String(),
    });
    expect(CaseRules.closed(c('a', 'completed')), isTrue);
    expect(CaseRules.closed(c('a', ' Archived ')), isTrue);
    expect(CaseRules.closed(c('a', 'court')), isFalse);
    expect(CaseRules.overdue(c('a', 'court', const Duration(hours: -1)), now), isTrue);
    expect(CaseRules.overdue(c('a', 'completed', const Duration(hours: -1)), now), isFalse, reason: 'closed');
    expect(CaseRules.overdue(c('a', 'court', const Duration(hours: 1)), now), isFalse);
    expect(CaseRules.overdue(c('a', 'court'), now), isFalse);

    final sorted = CaseRules.sorted([
      c('free-1', 'active'),
      c('done', 'completed', const Duration(days: -5)),
      c('later', 'court', const Duration(days: 9)),
      c('free-2', 'new'),
      c('late', 'active', const Duration(days: -1)),
      c('soon', 'appeal', const Duration(hours: 3)),
      c('archived', 'archived'),
    ]);
    // Ochiqlari muddat bo'yicha (o'tib ketgani birinchi), keyin muddatsizlar, oxirida yopilganlar —
    // har guruh ichida server tartibi.
    expect(sorted.map((e) => e.id), ['late', 'soon', 'later', 'free-1', 'free-2', 'done', 'archived']);
  });

  group('work search and period (web searchText, inPeriod)', () {
    test('normalized: lower case, Cyrillic to Latin, apostrophes dropped', () {
      expect(workSearchText("  O'zbekiston, ISH-42!  "), 'ozbekiston ish 42');
      expect(workSearchText('Шартнома ҳақида'), 'shartnoma haqida');
      expect(workSearchText('Ғалаба'), 'galaba');
      expect(workMatches('Ijara shartnomasi · Gulnora', 'gulnora ijara'), isTrue, reason: 'every word, any order');
      expect(workMatches('Ijara shartnomasi', 'ижара'), isTrue);
      expect(workMatches('Ijara shartnomasi', 'ijara aliment'), isFalse);
      expect(workMatches('nima bo\'lsa', '   '), isTrue);
    });

    test('periods: today from local midnight, 7 and 30 days; unknown time only in "all"', () {
      final now = DateTime(2026, 11, 23, 15);
      expect(workInPeriod(DateTime(2026, 11, 23, 0, 30), WorkPeriod.today, now: now), isTrue);
      expect(workInPeriod(DateTime(2026, 11, 22, 23), WorkPeriod.today, now: now), isFalse);
      expect(workInPeriod(DateTime(2026, 11, 17), WorkPeriod.week, now: now), isTrue);
      expect(workInPeriod(DateTime(2026, 11, 10), WorkPeriod.week, now: now), isFalse);
      expect(workInPeriod(DateTime(2026, 10, 30), WorkPeriod.month, now: now), isTrue);
      expect(workInPeriod(null, WorkPeriod.month, now: now), isFalse);
      expect(workInPeriod(null, WorkPeriod.all, now: now), isTrue);
      expect(WorkPeriod.of('week'), WorkPeriod.week);
      expect(WorkPeriod.of('x'), WorkPeriod.all);
    });

    test('sorted by creation: newest / oldest; attention keeps the order', () {
      final rows = [(1, DateTime(2026, 1, 2)), (2, DateTime(2026, 1, 3)), (3, null), (4, DateTime(2026, 1, 1))];
      List<int> ids(WorkSort s) => workSorted(rows, s, (r) => r.$2).map((r) => r.$1).toList();
      expect(ids(WorkSort.newest), [2, 1, 4, 3]);
      expect(ids(WorkSort.oldest), [3, 4, 1, 2]);
      expect(ids(WorkSort.attention), [1, 2, 3, 4]);
    });
  });

  test('CaseRules: search by client, type, number, next step; the status filter', () {
    final c = SellerCase.fromJson(_case('c1', 'court', next: 'Guvohlarni tayyorlash', type: 'Mehnat nizosi'));
    expect(CaseRules.matches(c, 'Aziz Karimov', 'aziz'), isTrue);
    expect(CaseRules.matches(c, '', 'mehnat'), isTrue);
    expect(CaseRules.matches(c, '', 'CASE-c1'), isTrue);
    expect(CaseRules.matches(c, '', 'guvohlarni'), isTrue);
    expect(CaseRules.matches(c, '', 'firibgarlik'), isFalse);
    expect(CaseRules.hasStatus(c, ''), isTrue);
    expect(CaseRules.hasStatus(c, 'court'), isTrue);
    expect(CaseRules.hasStatus(c, 'appeal'), isFalse);
  });

  group('case AI tools (POST /ai/cases/{id}/tools)', () {
    ProviderContainer make(FakeWorkApi api, _MemoryStore store) {
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [...workOverrides(api), caseAiStoreProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      final sub = c.listen(caseAiProvider('c1'), (_, _) {});
      addTearDown(sub.close);
      return c;
    }

    test('a tool: the body, the result kept unapproved; approve keeps it on the phone', () async {
      final api = FakeWorkApi({
        'POST /ai/cases/c1/tools': (_, _) => {'id': 'r1', 'result': 'Qisqa xulosa'},
      });
      final store = _MemoryStore();
      final c = make(api, store);
      final ai = c.read(caseAiProvider('c1').notifier);
      final text = await ai.run(CaseAiTool.missingDocs);
      expect(text, 'Qisqa xulosa');
      expect(api.bodies['POST /ai/cases/c1/tools'], {'tool': 'missing_docs', 'file_version_ids': <String>[]});
      expect(c.read(caseAiProvider('c1')).textOf(CaseAiTool.missingDocs), 'Qisqa xulosa');
      await ai.approve(CaseAiTool.missingDocs, '  Tahrirlangan  ');
      final s = c.read(caseAiProvider('c1'));
      expect(s.results, isEmpty, reason: 'the approved version replaces the draft');
      expect(s.approved[CaseAiTool.missingDocs]!.text, 'Tahrirlangan');
      expect(store.items[CaseAiStore.key('u-adv', 'c1', CaseAiTool.missingDocs)]!.text, 'Tahrirlangan');
    });

    test('402 / 403 / 429 / offline map to their own messages; 403 locks the tools', () async {
      Object? error;
      final api = FakeWorkApi({'POST /ai/cases/c1/tools': (_, _) => throw error!});
      final c = make(api, _MemoryStore());
      final ai = c.read(caseAiProvider('c1').notifier);
      for (final (e, kind) in [
        (ApiError(402), CaseAiFailure.quota),
        (ApiError(429), CaseAiFailure.rate),
        (ApiError.network(), CaseAiFailure.offline),
        (ApiError(500), CaseAiFailure.other),
        (ApiError(403), CaseAiFailure.denied),
      ]) {
        error = e;
        expect(await ai.run(CaseAiTool.summary), isNull);
        expect(c.read(caseAiProvider('c1')).failure, kind, reason: '$e');
      }
      expect(c.read(caseAiProvider('c1')).denied, isTrue);
      expect(await ai.run(CaseAiTool.summary), isNull);
      expect(api.count('POST /ai/cases/c1/tools'), 5, reason: 'nothing is sent once denied');
    });

    test('approved results are read back for this user and case', () async {
      final store = _MemoryStore()
        ..items[CaseAiStore.key('u-adv', 'c1', CaseAiTool.chronology)] = CaseAiApproved(
          text: 'Saqlangan',
          at: DateTime(2026, 11, 22),
        )
        ..items[CaseAiStore.key('other', 'c1', CaseAiTool.summary)] = CaseAiApproved(text: 'X', at: DateTime(2026));
      final c = make(FakeWorkApi({}), store);
      await Future<void>.delayed(Duration.zero);
      final s = c.read(caseAiProvider('c1'));
      expect(s.approved.keys, [CaseAiTool.chronology]);
      expect(s.textOf(CaseAiTool.chronology), 'Saqlangan');
    });
  });

  group('approved results on the phone: only the signed-in account keeps them', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({
        'access_token': 'tok',
        CaseAiStore.key('u-a', 'c1', CaseAiTool.summary): '{"t":"A","at":"2026-11-23T08:00:00Z"}',
        CaseAiStore.key('u-old', 'c9', CaseAiTool.chronology): '{"t":"Old","at":"2026-11-20T08:00:00Z"}',
      });
    });

    Future<Map<String, String>> stored() => const FlutterSecureStorage().readAll();

    test('an account drops the others on its first use; tokens and other keys stay; wipe() drops all', () async {
      final store = CaseAiStore();
      expect((await store.read('u-a', 'c1', CaseAiTool.summary))!.text, 'A');
      expect(
        (await stored()).keys,
        unorderedEquals(['access_token', CaseAiStore.key('u-a', 'c1', CaseAiTool.summary)]),
      );

      await store.write('u-a', 'c2', CaseAiTool.questions, 'Q', DateTime.utc(2026, 11, 23));
      expect(await store.read('u-b', 'c1', CaseAiTool.summary), isNull, reason: 'another account: nothing to see');
      expect((await stored()).keys, ['access_token'], reason: 'and the first account results are gone');

      await store.write('u-b', 'c3', CaseAiTool.summary, 'B', DateTime.utc(2026, 11, 23));
      expect((await store.read('u-b', 'c3', CaseAiTool.summary))!.text, 'B', reason: 'own results stay');
      await store.wipe();
      expect((await stored()).keys, ['access_token'], reason: 'sign-out wipe');
    });
  });

  group('screens (2026-11-23)', () {
    testWidgets('list: search and the status sheet narrow the cards; counts follow', (tester) async {
      final l = await _pumpCases(tester, const CasesScreen(), _casesApi(), _MemoryStore());
      expect(find.byType(CaseJobCard), findsNWidgets(3));
      expect(find.byType(CaseCompactCard), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'rustam');
      await _frames(tester, 4);
      expect(find.byType(CaseJobCard), findsOneWidget);
      expect(find.text('Firibgarlik'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '');
      await _frames(tester, 4);
      await tester.tap(find.byIcon(AppIcons.filters));
      await _frames(tester, 6);
      expect(find.text(l.aiWorkCaseStatus), findsOneWidget);
      await tester.tap(find.text(l.sellerWorkStatusAppeal).last);
      await _frames(tester, 2);
      await tester.tap(find.text(l.aiWorkFilterShow));
      await _frames(tester, 6);
      expect(find.byType(CaseJobCard), findsOneWidget);
      expect(find.text('Ajrim'), findsOneWidget);
      expect(find.byType(CaseCompactCard), findsNothing);
    });

    testWidgets('case page: AI tools capsule — prepare, edit, approve; the TH AI entry', (tester) async {
      final api = _casesApi(
        extra: {
          'POST /ai/cases/c1/tools': (_, _) => {'id': 'r1', 'result': 'Ish xulosasi matni'},
        },
      );
      final store = _MemoryStore();
      final l = await _pumpCases(tester, const CaseDetailScreen(caseId: 'c1'), api, store);
      expect(find.bySemanticsLabel(l.aiWorkAskAi), findsOneWidget, reason: 'TH AI in the app bar');
      final capsule = find.widgetWithText(InfoCapsule, l.aiWorkCaseTools);
      await tester.ensureVisible(capsule);
      await tester.tap(find.text(l.aiWorkCaseTools));
      await _frames(tester, 6);
      expect(find.text(l.aiWorkCaseToolsLead), findsOneWidget);
      expect(find.text(l.aiWorkAskAi), findsOneWidget);
      await tester.ensureVisible(find.text(l.aiWorkCaseToolSummary));
      await tester.tap(find.text(l.aiWorkCaseToolSummary));
      await _frames(tester, 8);
      expect(api.bodies['POST /ai/cases/c1/tools'], {'tool': 'summary', 'file_version_ids': <String>[]});
      expect(find.text(l.aiWorkCaseEditHint), findsOneWidget);
      expect(find.text(l.aiWorkAiMade), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Advokat tahrir qildi');
      await tester.tap(find.text(l.aiWorkCaseApprove));
      await _frames(tester, 8);
      expect(store.items.values.single.text, 'Advokat tahrir qildi');
      expect(find.text(l.aiWorkCaseSaved), findsOneWidget);
      // Qatorda "Tasdiqlangan · sana".
      expect(find.textContaining(l.aiWorkCaseToolApproved('').split('·').first.trim()), findsOneWidget);
    });

    testWidgets('case page: 402 offers a plan, 403 shows the lock text inside the capsule', (tester) async {
      var status = 402;
      final api = _casesApi(extra: {'POST /ai/cases/c1/tools': (_, _) => throw ApiError(status)});
      final l = await _pumpCases(tester, const CaseDetailScreen(caseId: 'c1'), api, _MemoryStore());
      await tester.ensureVisible(find.text(l.aiWorkCaseTools));
      await tester.tap(find.text(l.aiWorkCaseTools));
      await _frames(tester, 6);
      await tester.ensureVisible(find.text(l.aiWorkCaseToolChronology));
      await tester.tap(find.text(l.aiWorkCaseToolChronology));
      await _frames(tester, 6);
      expect(find.text(l.commonFeatureUnavailable), findsOneWidget);
      status = 403;
      await tester.tap(find.text(l.aiWorkCaseToolSummary));
      await _frames(tester, 6);
      expect(find.text(l.aiWorkCaseErrDenied), findsOneWidget);
      expect(find.text(l.commonRetry), findsNothing);
    });
  });
}
