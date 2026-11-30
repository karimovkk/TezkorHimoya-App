import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_content.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_names.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';

final l = lookupAppLocalizations(const Locale('uz'));

/// Sinov vaqti (mahalliy) — test mintaqasidan qat'i nazar bir xil.
final _now = DateTime(2026, 11, 15, 10, 0);
final _created = DateTime(2026, 11, 15, 9, 40);

String _iso(DateTime local) => local.toUtc().toIso8601String();

const _lawyer = {'id': 'u-adv', 'name': 'Dilshod Rahimov', 'phone': '+998907654321'};
const _need = 'Hibsga olishdi, yordam kerak, raqamim +998 90 123 45 67';

/// `/me` qatori: odamlar top-level'da, qolgani `payload` da (production shakli).
Map<String, dynamic> _rec(
  String status, {
  Map<String, dynamic> top = const {},
  Map<String, dynamic> payload = const {},
}) =>
    {
      'id': 'rec-1',
      'work_id': 'LGT-20261115-ABCD1234',
      'service_kind': 'video_consultation',
      'title': 'Videokonsultatsiya (backend nomi)',
      'status': status,
      'client': {'id': 'u-client', 'name': 'Aziz Karimov', 'phone': '+998901234567'},
      'created_at': _iso(_created),
      ...top,
      'payload': {'need': _need, 'assignment_mode': 'callcenter_pool', ...payload},
    };

LiveContent _content(
  String status, {
  Map<String, dynamic> top = const {},
  Map<String, dynamic> payload = const {},
  bool onDuty = false,
  AppLocalizations? loc,
}) =>
    urgentLiveContent(loc ?? l, UrgentRequest.fromJson(_rec(status, top: top, payload: payload)),
        now: _now, onDuty: onDuty);

void main() {
  test('header: urgent kind, request id, app name, headline, 4 steps and the detail route', () {
    final h = urgentLiveHeader(l, 'rec-1');
    expect(h.kind, LiveKind.urgent);
    expect(h.refId, 'rec-1');
    expect(h.appName, l.commonAppName);
    expect(h.headline, l.urgentLiveHeadline);
    expect(h.steps, [l.urgentStepSent, l.urgentStepAccepted, l.urgentStepConsult, l.urgentStepDone]);
    expect(h.route, Routes.urgentRequest('rec-1'));
    expect(h.route, '/c/urgent/requests/rec-1');
  });

  group('urgentLiveContent', () {
    test('open_pool (pool): searching, counting up from creation, translated service name', () {
      final c = _content('open_pool');
      expect(c.phase, UrgentLivePhase.searching);
      expect(c.title, l.urgentLiveSearching);
      // Ilova tarjimasi, backend nomi emas.
      expect(c.subtitle, l.urgentKindVideo);
      expect(c.startedAt!.isAtSameMomentAs(_created), isTrue);
      expect(c.endsAt, isNull);
      expect(c.timerLabel, l.urgentLiveWaiting);
      expect(c.step, 0);
      expect(c.person, '');
    });

    test('open_pool direct on-duty call (express/YTH): queued', () {
      final c = _content('open_pool', payload: {'assignment_mode': 'direct_on_duty_call', 'immediate_call': true});
      expect(c.phase, UrgentLivePhase.queued);
      expect(c.title, l.urgentLiveQueued);
      expect(c.startedAt!.isAtSameMomentAs(_created), isTrue);
      expect(c.timerLabel, l.urgentLiveWaiting);
      expect(c.step, 0);
    });

    test('open_pool queued: payload immediate_call alone, or the create-answer hint, is enough', () {
      expect(_content('open_pool', payload: {'assignment_mode': '', 'immediate_call': true}).phase, UrgentLivePhase.queued);
      expect(_content('open_pool', onDuty: true).phase, UrgentLivePhase.queued);
    });

    test('open_pool without created_at: no timer and no timer caption', () {
      final c = _content('open_pool', top: {'created_at': null});
      expect(c.startedAt, isNull);
      expect(c.timerLabel, '');
    });

    test('claimed: assigned, lawyer initials and "will contact you soon", no timer', () {
      final c = _content('claimed', top: {'assigned_lawyer': _lawyer});
      expect(c.phase, UrgentLivePhase.assigned);
      expect(c.title, l.urgentLiveAssigned);
      expect(c.person, 'Dilshod Rahimov');
      expect(c.subtitle, l.urgentLiveContactSoon('Dilshod Rahimov'));
      expect(c.startedAt, isNull);
      expect(c.endsAt, isNull);
      expect(c.step, 1);
    });

    test('claimed without an assigned name: service name, no avatar', () {
      final c = _content('claimed');
      expect(c.phase, UrgentLivePhase.assigned);
      expect(c.person, '');
      expect(c.subtitle, l.urgentKindVideo);
    });

    test('a phone number in place of the name never reaches the lock screen', () {
      final c = _content('claimed', top: {
        'assigned_lawyer': {'id': 'u-adv', 'name': '+998 90 765 43 21'},
      });
      expect(c.person, '');
      expect(c.subtitle, l.urgentKindVideo);
    });

    test('scheduled today, in the future: time in the title, count-down "left"', () {
      final at = DateTime(2026, 11, 15, 14, 30);
      final c = _content('scheduled', top: {'scheduled_at': _iso(at), 'assigned_lawyer': _lawyer});
      expect(c.phase, UrgentLivePhase.scheduled);
      expect(c.title, l.urgentLiveScheduledAt('14:30'));
      expect(c.endsAt!.isAtSameMomentAs(at), isTrue);
      expect(c.startedAt, isNull);
      expect(c.timerLabel, l.urgentLiveLeft);
      expect(c.person, 'Dilshod Rahimov');
      expect(c.subtitle, l.urgentKindVideo);
      expect(c.step, 1);
    });

    test('scheduled in the past: no timer at all', () {
      final at = DateTime(2026, 11, 15, 9, 30);
      final c = _content('scheduled', top: {'scheduled_at': _iso(at)});
      expect(c.title, l.urgentLiveScheduledAt('09:30'));
      expect(c.endsAt, isNull);
      expect(c.startedAt, isNull);
      expect(c.timerLabel, '');
    });

    test('scheduled on another day: the date is in the title', () {
      final at = DateTime(2026, 11, 16, 14, 30);
      final c = _content('scheduled', top: {'scheduled_at': _iso(at)});
      expect(c.title, l.urgentLiveScheduledAt(formatDateTime(at)));
      expect(c.title, contains('16.11.2026'));
      expect(c.endsAt!.isAtSameMomentAs(at), isTrue);
    });

    test('scheduled without a time: generic title, no timer', () {
      final c = _content('scheduled');
      expect(c.title, l.urgentLiveScheduled);
      expect(c.endsAt, isNull);
    });

    test('in_progress: live, counting up from the latest entry of the current status', () {
      final c = _content('in_progress', top: {
        'assigned_lawyer': _lawyer,
      }, payload: {
        'status_history': [
          {'to': 'open_pool', 'changed_at': _iso(_created)},
          {'to': 'in_progress', 'changed_at': _iso(DateTime(2026, 11, 15, 9, 45))},
          {'to': 'claimed', 'changed_at': _iso(DateTime(2026, 11, 15, 9, 47))},
          {'to': 'in_progress', 'changed_at': _iso(DateTime(2026, 11, 15, 9, 50))},
        ],
      });
      expect(c.phase, UrgentLivePhase.live);
      expect(c.title, l.urgentLiveInProgress);
      expect(c.person, 'Dilshod Rahimov');
      expect(c.subtitle, l.urgentKindVideo);
      expect(c.startedAt!.isAtSameMomentAs(DateTime(2026, 11, 15, 9, 50)), isTrue);
      expect(c.endsAt, isNull);
      expect(c.step, 2);
    });

    test('meeting_active without a history entry for it: live, no timer', () {
      final c = _content('meeting_active', payload: {
        'status_history': [
          {'to': 'in_progress', 'changed_at': _iso(DateTime(2026, 11, 15, 9, 45))},
        ],
      });
      expect(c.phase, UrgentLivePhase.live);
      expect(c.startedAt, isNull);
      expect(c.step, 2);
    });

    test('completed: done, rating reminder, all steps, no avatar and no timer', () {
      final c = _content('completed', top: {'assigned_lawyer': _lawyer});
      expect(c.phase, UrgentLivePhase.done);
      expect(c.title, l.urgentLiveDone);
      expect(c.subtitle, l.urgentLiveRateHint);
      expect(c.person, '');
      expect(c.startedAt, isNull);
      expect(c.endsAt, isNull);
      expect(c.step, 3);
    });

    test('completed and already rated: no reminder', () {
      final c = _content('completed', top: {
        'rating': {'available': false, 'submitted': true, 'value': 5},
      });
      expect(c.subtitle, l.urgentKindVideo);
    });

    test('cancelled and expired: cancelled phase without steps', () {
      final cancelled = _content('cancelled');
      expect(cancelled.phase, UrgentLivePhase.cancelled);
      expect(cancelled.title, l.urgentLiveCancelled);
      expect(cancelled.subtitle, l.urgentKindVideo);
      expect(cancelled.step, -1);

      final expired = _content('expired');
      expect(expired.phase, UrgentLivePhase.cancelled);
      expect(expired.title, l.urgentLiveExpired);
      expect(expired.step, -1);
      expect(expired.startedAt, isNull);
    });

    test('unknown statuses: final (by lifecycle) closes like cancelled, active waits like open_pool', () {
      final closed = _content('rejected', top: {
        'lifecycle': {
          'final_statuses': ['completed', 'cancelled', 'expired', 'rejected'],
        },
      });
      expect(closed.phase, UrgentLivePhase.cancelled);
      expect(closed.step, -1);
      expect(UrgentLivePhase.isFinal(closed.phase), isTrue);

      final waiting = _content('on_hold');
      expect(waiting.phase, UrgentLivePhase.searching);
      expect(waiting.step, 0);
    });

    test('privacy: the client text, the client and any phone never get into the activity', () {
      for (final s in const [
        'open_pool',
        'claimed',
        'scheduled',
        'in_progress',
        'meeting_active',
        'completed',
        'cancelled',
        'expired',
      ]) {
        final c = _content(s, top: {
          'assigned_lawyer': _lawyer,
          'scheduled_at': _iso(DateTime(2026, 11, 15, 14, 30)),
        });
        final text = c.toMap().values.whereType<String>().join(' | ');
        expect(text, isNot(contains('Hibsga')), reason: s);
        expect(text, isNot(contains('998')), reason: s);
        expect(text, isNot(contains('Aziz')), reason: s);
        expect(text, isNot(contains('LGT-')), reason: s);
      }
    });

    test('other languages: the service name is translated; an unknown kind keeps the backend title', () {
      final ru = lookupAppLocalizations(const Locale('ru'));
      final c = _content('open_pool', loc: ru);
      expect(c.title, ru.urgentLiveSearching);
      expect(c.subtitle, ru.urgentKindVideo);

      final unknown = urgentLiveContent(
        ru,
        UrgentRequest.fromJson({
          ..._rec('open_pool'),
          'service_kind': 'brand_new_kind',
        }),
        now: _now,
      );
      expect(unknown.subtitle, 'Videokonsultatsiya (backend nomi)');
    });
  });

  group('urgentLiveAlert', () {
    LiveContent c(String phase) => LiveContent(phase: phase, title: 'T $phase', subtitle: 'S $phase');

    test('only a forward move alerts, with the new title and subtitle', () {
      final a = urgentLiveAlert(UrgentLivePhase.searching, c(UrgentLivePhase.assigned))!;
      expect(a.title, 'T assigned');
      expect(a.body, 'S assigned');
      expect(urgentLiveAlert(UrgentLivePhase.assigned, c(UrgentLivePhase.scheduled)), isNotNull);
      expect(urgentLiveAlert(UrgentLivePhase.scheduled, c(UrgentLivePhase.live)), isNotNull);
      expect(urgentLiveAlert(UrgentLivePhase.queued, c(UrgentLivePhase.live)), isNotNull);
      expect(urgentLiveAlert(UrgentLivePhase.live, c(UrgentLivePhase.done)), isNotNull);
    });

    test('no alert on first show, repeats, backward moves, waiting phases or cancellation', () {
      expect(urgentLiveAlert(null, c(UrgentLivePhase.assigned)), isNull);
      expect(urgentLiveAlert(null, c(UrgentLivePhase.done)), isNull);
      expect(urgentLiveAlert(UrgentLivePhase.assigned, c(UrgentLivePhase.assigned)), isNull);
      expect(urgentLiveAlert(UrgentLivePhase.live, c(UrgentLivePhase.scheduled)), isNull);
      expect(urgentLiveAlert(UrgentLivePhase.searching, c(UrgentLivePhase.queued)), isNull);
      expect(urgentLiveAlert(UrgentLivePhase.live, c(UrgentLivePhase.cancelled)), isNull);
    });
  });

  test('UrgentNames.step keeps the old 1–4 mapping and the UI labels delegate to it', () {
    const statuses = {
      'open_pool': 1,
      'claimed': 2,
      'scheduled': 2,
      'in_progress': 3,
      'meeting_active': 3,
      'completed': 4,
      'cancelled': 0,
      'expired': 0,
      'something_new': 1,
    };
    statuses.forEach((s, step) {
      expect(UrgentNames.step(s), step, reason: s);
      expect(UrgentLabels.step(s), step, reason: s);
    });
    expect(UrgentLabels.kind(l, 'express_video_consultation'), l.urgentKindExpress);
    expect(UrgentLabels.kind(l, 'brand_new', 'Backend'), 'Backend');
    expect(UrgentLabels.humanize('second_opinion-x'), 'Second opinion x');
  });
}
