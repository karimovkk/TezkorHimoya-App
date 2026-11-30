import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_controller.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/calendar_fakes.dart';
import 'calendar_test_harness.dart';

void main() {
  final now = DateTime(2026, 11, 23, 15);

  ProviderContainer container(PreviewCalendarRepository repo, {SessionController Function()? session}) {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(session ?? PreviewSellerSession.new),
        ...calendarPreviewOverrides(repo: repo, now: now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('oy: varaq oralig\'i bilan so\'raladi, oraliqdan tashqarisi tashlanadi, vaqt tartibida', () async {
    final repo = PreviewCalendarRepository(now: now);
    final c = container(repo);
    const month = CalendarMonth(2026, 11);
    final sub = c.listen(calendarMonthProvider(month), (_, _) {});
    addTearDown(sub.close);
    final list = await c.read(calendarMonthProvider(month).future);
    final range = CalendarDays.pageRange(month);
    expect(repo.listCalls.single.from, range.from);
    expect(repo.listCalls.single.to, range.to);
    expect(list.map((e) => e.id), isNot(contains('ev-later')), reason: '34 kundan keyin — boshqa oy');
    for (var i = 1; i < list.length; i++) {
      expect(list[i].startsAt!.isBefore(list[i - 1].startsAt!), isFalse);
    }
  });

  test('kun tartibi: bugundan bir yil (soat almashtiriladi)', () async {
    final repo = PreviewCalendarRepository(now: now);
    final c = container(repo);
    final sub = c.listen(calendarAgendaProvider, (_, _) {});
    addTearDown(sub.close);
    final list = await c.read(calendarAgendaProvider.future);
    expect(repo.listCalls.single.from, DateTime(2026, 11, 23));
    expect(list.map((e) => e.id), contains('ev-later'));
    expect(list.map((e) => e.id), isNot(contains('ev-past')), reason: 'kechagi voqea yo\'q');
  });

  test('drop va put: darhol ko\'rinadi; oraliqdan tashqarisi qo\'shilmaydi', () async {
    final repo = PreviewCalendarRepository(now: now);
    final c = container(repo);
    const month = CalendarMonth(2026, 11);
    final sub = c.listen(calendarMonthProvider(month), (_, _) {});
    addTearDown(sub.close);
    final before = await c.read(calendarMonthProvider(month).future);
    final hearing = before.firstWhere((e) => e.id == 'ev-hearing');
    final ctl = c.read(calendarMonthProvider(month).notifier)..drop('ev-hearing');
    expect(c.read(calendarMonthProvider(month)).value!.map((e) => e.id), isNot(contains('ev-hearing')));
    ctl.put(hearing);
    expect(c.read(calendarMonthProvider(month)).value!.map((e) => e.id), contains('ev-hearing'));
    ctl.put(CalendarEvent(id: 'far', type: 'meeting', title: 'X', startsAt: DateTime.utc(2027, 5, 1)));
    expect(c.read(calendarMonthProvider(month)).value!.map((e) => e.id), isNot(contains('far')));
  });

  test('yangilash xatosi: ro\'yxat bor bo\'lsa — xato tashlanadi, eski ro\'yxat qoladi', () async {
    final repo = PreviewCalendarRepository(now: now);
    final c = container(repo);
    final sub = c.listen(calendarAgendaProvider, (_, _) {});
    addTearDown(sub.close);
    final first = await c.read(calendarAgendaProvider.future);
    repo.failList = true;
    await expectLater(c.read(calendarAgendaProvider.notifier).refresh(), throwsA(anything));
    expect(c.read(calendarAgendaProvider).value, first);
  });

  test('ishlar: "Mening ishlarim" yopiq bo\'lsa — so\'rovsiz bo\'sh', () async {
    final repo = PreviewCalendarRepository(now: now);
    final plain = container(repo, session: PlainSellerSession.new);
    expect(await plain.read(calendarCasesProvider.future), isEmpty);
    expect(repo.casesCalls, 0);
    final full = container(repo);
    final cases = await full.read(calendarCasesProvider.future);
    expect(cases.map((c) => c.id), ['case-court', 'case-fraud', 'case-divorce']);
    expect(repo.casesCalls, 1);
  });

  test('kirish qoidalari', () {
    final seller = PreviewSellerSession().build();
    expect(calendarOpen(seller), isTrue);
    expect(calendarCasesOpen(seller), isTrue);
    expect(calendarOpen(PendingSellerSession().build()), isFalse, reason: 'tasdiqlanmagan');
    expect(calendarCasesOpen(PlainSellerSession().build()), isFalse);
    expect(calendarOpen(PlainSellerSession().build()), isTrue);
    expect(calendarOpen(PreviewClientSession().build()), isFalse, reason: 'mijoz');
  });
}
