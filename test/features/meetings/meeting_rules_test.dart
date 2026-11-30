import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';

import 'meetings_fakes.dart';

/// Uchrashuvlar qoidalari (web `MeetingLauncher.tsx`: guruhlar, `joinState`,
/// `mineRow`, avtomatik nom; `IncomingCallWatcher` qaytish kartasi).
void main() {
  final now = meetingsNow;

  group('groups', () {
    test('active · scheduled · past; removed, kicked and declined are hidden', () {
      final all = [
        meeting('a1'),
        meeting('a2', status: 'declined'),
        meeting('s1', callStatus: 'scheduled', startedAt: now.add(const Duration(hours: 2))),
        meeting('s0', callStatus: 'scheduled', startedAt: now.add(const Duration(minutes: 30))),
        meeting('p1', callStatus: 'ended', endedAt: now.subtract(const Duration(hours: 3))),
        meeting('p2', callStatus: 'cancelled', status: 'invited', endedAt: now.subtract(const Duration(hours: 1))),
        meeting('p3', callStatus: 'ended', status: 'removed'),
        meeting('p4', callStatus: 'expired', status: 'kicked'),
      ];
      expect(MeetingRules.group(all, MeetingFilter.active).map((m) => m.callId), ['call-a1']);
      expect(MeetingRules.group(all, MeetingFilter.scheduled).map((m) => m.callId), [
        'call-s0',
        'call-s1',
      ], reason: 'soonest first');
      expect(MeetingRules.group(all, MeetingFilter.past).map((m) => m.callId), [
        'call-p2',
        'call-p1',
      ], reason: 'newest first, out-of-meeting rows hidden');
      // 2026-11-24: sahifa kirishda «Hammasi» — guruhlar birga ko'rinadigan uchrashuvlarning hammasini qoplaydi.
      final grouped = [for (final f in MeetingFilter.values) ...MeetingRules.group(all, f)];
      expect(grouped.length, all.where(MeetingRules.visible).length);
    });
  });

  group('card state and join button', () {
    test('live meeting: joinable; host or a returning participant rejoins', () {
      final mine = meeting('a');
      expect(MeetingRules.stateOf(mine, now), MeetingState.live);
      expect(MeetingRules.join(mine, now), (show: true, ok: true, state: MeetingState.live));
      expect(MeetingRules.rejoin(mine, meMeetings), isTrue);
      final invited = meeting('b', status: 'invited', caller: 'u-op');
      expect(MeetingRules.rejoin(invited, meMeetings), isFalse);
      expect(MeetingRules.rejoin(meeting('c', status: 'left', caller: 'u-op'), meMeetings), isTrue);
      final myScheduled = meeting('s', callStatus: 'scheduled', status: 'invited');
      expect(MeetingRules.rejoin(myScheduled, meMeetings), isFalse, reason: 'the host opens it with Join');
      expect(MeetingRules.mine(invited, meMeetings), isFalse);
      expect(MeetingRules.mine(mine, ''), isFalse);
    });

    test('scheduled in the future: "opens at", button disabled', () {
      final m = meeting('s', callStatus: 'scheduled', startedAt: now.add(const Duration(minutes: 40)));
      expect(MeetingRules.stateOf(m, now), MeetingState.opensLater);
      expect(MeetingRules.join(m, now), (show: true, ok: false, state: MeetingState.opensLater));
      // Shu daqiqaning ichida — vaqti keldi (web: daqiqa aniqligida).
      final same = meeting('t', callStatus: 'scheduled', startedAt: now.add(const Duration(seconds: 30)));
      expect(MeetingRules.join(same, now).ok, isTrue);
      expect(MeetingRules.stateOf(same, now), MeetingState.ready);
    });

    test('can_start_now false: "you can\'t join right now"', () {
      final live = meeting('a', canStartNow: false);
      expect(MeetingRules.stateOf(live, now), MeetingState.closedNow);
      expect(MeetingRules.join(live, now), (show: true, ok: false, state: MeetingState.closedNow));
      final due = meeting('s', callStatus: 'scheduled', startedAt: now, canStartNow: false);
      expect(MeetingRules.join(due, now).ok, isFalse);
      expect(meeting('n', canStartNow: null).canStartNow, isNull);
    });

    test('past: ended (with duration), cancelled, expired, missed — no button', () {
      expect(MeetingRules.stateOf(meeting('e', callStatus: 'ended', duration: 300), now), MeetingState.ended);
      expect(MeetingRules.stateOf(meeting('c', callStatus: 'cancelled'), now), MeetingState.cancelled);
      expect(MeetingRules.stateOf(meeting('x', callStatus: 'expired'), now), MeetingState.expired);
      expect(
        MeetingRules.stateOf(meeting('m', callStatus: 'ended', status: 'invited', caller: 'u-op'), now),
        MeetingState.missed,
      );
      expect(MeetingRules.join(meeting('e', callStatus: 'ended'), now).show, isFalse);
      expect(MeetingRules.join(meeting('d', status: 'declined'), now).show, isFalse, reason: 'declined: no button');
      expect(MeetingRules.join(meeting('r', status: 'removed'), now).show, isFalse);
    });
  });

  test('resume card: a live meeting I left (or an interrupted call of mine), never the one I am in', () {
    final left = meeting('l', status: 'left', caller: 'u-op');
    final joined = meeting('j', status: 'joined', caller: 'u-op');
    expect(MeetingRules.resumable([joined, left])?.callId, 'call-l');
    expect(MeetingRules.resumable([joined, left], currentCallId: 'call-l'), isNull);
    expect(MeetingRules.resumable([joined]), isNull);
    expect(MeetingRules.resumable([joined], recordCallId: 'call-j')?.callId, 'call-j');
    expect(MeetingRules.resumable([meeting('e', status: 'left', callStatus: 'ended')]), isNull);
    expect(MeetingRules.resumable([meeting('k', status: 'left', canStartNow: false)]), isNull);
    expect(MeetingRules.resumable([meeting('d', status: 'declined')], recordCallId: 'call-d'), isNull);
  });

  test('recheck: the nearest scheduled start within 24 h, plus 1.5 s', () {
    final soon = meeting('s', callStatus: 'scheduled', startedAt: now.add(const Duration(minutes: 10)));
    final later = meeting('t', callStatus: 'scheduled', startedAt: now.add(const Duration(hours: 3)));
    expect(MeetingRules.nextRecheck([later, soon], now), now.add(const Duration(minutes: 10, milliseconds: 1500)));
    final far = meeting('f', callStatus: 'scheduled', startedAt: now.add(const Duration(hours: 25)));
    expect(MeetingRules.nextRecheck([far], now), isNull);
    final past = meeting('p', callStatus: 'scheduled', startedAt: now.subtract(const Duration(minutes: 1)));
    expect(MeetingRules.nextRecheck([past, meeting('a')], now), isNull);
    final declined = meeting('d', callStatus: 'scheduled', status: 'declined', startedAt: soon.startedAt);
    expect(MeetingRules.nextRecheck([declined], now), isNull);
  });

  test('call log kinds: live, outgoing, answered, declined, missed; scheduled ones are not calls yet', () {
    expect(MeetingRules.logKind(meeting('o', callStatus: 'ended'), meMeetings), CallLogKind.outgoing);
    expect(MeetingRules.logKind(meeting('l'), meMeetings), CallLogKind.live, reason: 'my live meeting');
    expect(
      MeetingRules.logKind(meeting('a', caller: 'u-op', status: 'left', callStatus: 'ended'), meMeetings),
      CallLogKind.answered,
    );
    expect(
      MeetingRules.logKind(meeting('r', caller: 'u-op', status: 'removed', callStatus: 'ended'), meMeetings),
      CallLogKind.answered,
    );
    expect(MeetingRules.logKind(meeting('d', caller: 'u-op', status: 'declined'), meMeetings), CallLogKind.declined);
    expect(
      MeetingRules.logKind(meeting('m', caller: 'u-op', status: 'invited', callStatus: 'ended'), meMeetings),
      CallLogKind.missed,
    );
    expect(
      MeetingRules.logKind(meeting('g', caller: 'u-op', status: 'invited', callStatus: 'active'), meMeetings),
      CallLogKind.live,
    );
    final history = MeetingRules.history([
      meeting('old', callStatus: 'ended', endedAt: now.subtract(const Duration(days: 2))),
      meeting('soon', callStatus: 'scheduled', startedAt: now.add(const Duration(hours: 1))),
      meeting('new', callStatus: 'ended', endedAt: now.subtract(const Duration(hours: 1))),
    ]);
    expect(history.map((m) => m.callId), ['call-new', 'call-old']);
  });

  test('auto title: one person, several, no name', () {
    String one(String n) => '$n bilan video uchrashuv';
    String many(String n, int more) => '$n va yana $more kishi bilan video uchrashuv';
    const none = 'Video uchrashuv';
    expect(
      MeetingRules.autoTitle(['Aziz Karimov'], one: one, many: many, none: none),
      'Aziz Karimov bilan video uchrashuv',
    );
    expect(
      MeetingRules.autoTitle(['Aziz Karimov', 'Malika', 'Olim'], one: one, many: many, none: none),
      'Aziz Karimov va yana 2 kishi bilan video uchrashuv',
    );
    expect(MeetingRules.autoTitle(const [], one: one, many: many, none: none), none);
    expect(MeetingRules.autoTitle([' '], one: one, many: many, none: none), none);
  });
}
