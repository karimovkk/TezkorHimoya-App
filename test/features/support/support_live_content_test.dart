import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_live_content.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));
  final created = DateTime.utc(2026, 11, 15, 9);
  final updated = DateTime.utc(2026, 11, 15, 10, 30);

  // Mavzu, tavsif va oxirgi xabar ataylab shaxsiy — ekran qulfiga chiqmasligi kerak.
  const subject = 'Kartam 8600 1234 bloklandi';
  const description = 'Pasport AA1234567, kartadan pul yechildi';
  const lastMessage = 'Mening raqamim +998 90 123 45 67';

  SupportTicket ticket(String status, {String operator = 'Nodira Karimova', int unread = 0, String workId = 'SUP-0012'}) =>
      SupportTicket(
        id: 't1',
        workId: workId,
        title: subject,
        description: description,
        lastMessage: lastMessage,
        status: status,
        operatorName: operator,
        unreadCount: unread,
        createdAt: created,
        updatedAt: updated,
      );

  LiveContent content(String status, {String operator = 'Nodira Karimova', int unread = 0, String workId = 'SUP-0012'}) =>
      supportLiveContent(l, ticket(status, operator: operator, unread: unread, workId: workId));

  test('header: kind, ticket id, app name, steps and the chat route', () {
    final h = supportLiveHeader(l, 't 1');
    expect(h.kind, LiveKind.support);
    expect(h.refId, 't 1');
    expect(h.appName, 'Tezkor Himoya');
    expect(h.headline, 'Yordam');
    expect(h.steps, ['Yuborildi', 'Operator ulandi', 'Hal qilindi']);
    expect(h.route, '/support/t%201');

    final ru = supportLiveHeader(lookupAppLocalizations(const Locale('ru')), 't1');
    expect(ru.headline, 'Поддержка');
    expect(ru.steps, hasLength(3));
  });

  test('waiting for an operator: count-up from creation, first step', () {
    final c = content('waiting_operator', operator: '');
    expect(c.phase, SupportLivePhase.waiting);
    expect(c.title, 'Operator kutilmoqda');
    expect(c.subtitle, 'SUP-0012');
    expect(c.startedAt, created);
    expect(c.timerLabel, 'kutilmoqda');
    expect(c.step, 0);
    expect(c.person, '');
    expect(c.count, 0);
  });

  test('reopened: the timer starts at the last change, not at creation', () {
    final c = content('reopened', operator: '');
    expect(c.phase, SupportLivePhase.waiting);
    expect(c.title, 'Operator kutilmoqda');
    expect(c.startedAt, updated);
    expect(c.step, 0);
  });

  test('AI is answering: no timer, first step', () {
    final c = content('ai_handling', operator: '');
    expect(c.phase, SupportLivePhase.ai);
    expect(c.title, 'AI yordamchi javob bermoqda');
    expect(c.subtitle, 'SUP-0012');
    expect(c.startedAt, isNull);
    expect(c.step, 0);
  });

  test('claimed: operator initials and name, second step', () {
    final c = content('claimed');
    expect(c.phase, SupportLivePhase.claimed);
    expect(c.title, 'Operator ulandi');
    expect(c.subtitle, 'Nodira Karimova · SUP-0012');
    expect(c.person, 'Nodira Karimova');
    expect(c.startedAt, isNull);
    expect(c.step, 1);
    expect(c.count, 0);
  });

  test('unread operator replies → replied with the count', () {
    final c = content('claimed', unread: 2);
    expect(c.phase, SupportLivePhase.replied);
    expect(c.title, 'Operator javob berdi');
    expect(c.count, 2);
    expect(c.person, 'Nodira Karimova');
    expect(c.step, 1);
    // Ko'rsatiladigan son berilsa (ochiq suhbat) — o'sha.
    expect(supportLiveContent(l, ticket('claimed', unread: 2), unread: 0).phase, SupportLivePhase.claimed);
  });

  test('transferred: its own title; with unread replies → replied', () {
    final c = content('transferred', operator: 'Akmal Yusupov');
    expect(c.phase, SupportLivePhase.claimed);
    expect(c.title, "Boshqa operatorga o'tkazildi");
    expect(c.person, 'Akmal Yusupov');
    expect(c.step, 1);
    final r = content('transferred', operator: 'Akmal Yusupov', unread: 1);
    expect(r.phase, SupportLivePhase.replied);
    expect(r.count, 1);
  });

  test('waiting for the client to confirm: the resolution step', () {
    final c = content('waiting_client_confirm', unread: 1);
    expect(c.phase, SupportLivePhase.confirm);
    expect(c.title, 'Yechimni tasdiqlang');
    expect(c.person, 'Nodira Karimova');
    expect(c.subtitle, 'Nodira Karimova · SUP-0012');
    expect(c.count, 1);
    expect(c.step, 2);
  });

  test('closed, resolved and cancelled → closed, last step', () {
    for (final s in SupportTicket.closedStatuses) {
      final c = content(s, unread: 3);
      expect(c.phase, SupportLivePhase.closed, reason: s);
      expect(c.title, 'Murojaat yakunlandi', reason: s);
      expect(c.subtitle, 'Nodira Karimova · SUP-0012', reason: s);
      expect(c.step, 2, reason: s);
      expect(c.count, 0, reason: s);
      expect(c.startedAt, isNull, reason: s);
    }
  });

  test('no operator name: no initials, the ticket number alone; nothing known — empty subtitle', () {
    final c = content('claimed', operator: '');
    expect(c.person, '');
    expect(c.subtitle, 'SUP-0012');
    expect(content('claimed', operator: '', unread: 1).subtitle, 'SUP-0012');
    expect(content('waiting_operator', operator: '', workId: '').subtitle, '');
    expect(content('claimed', workId: '').subtitle, 'Nodira Karimova');
  });

  test('unknown active statuses: operator known → claimed, otherwise waiting', () {
    expect(content('in_progress').phase, SupportLivePhase.claimed);
    expect(content('in_progress', unread: 2).phase, SupportLivePhase.replied);
    expect(content('new', operator: '').phase, SupportLivePhase.waiting);
  });

  test('never shows the subject, description or message text', () {
    for (final s in [...SupportTicket.activeStatuses, ...SupportTicket.closedStatuses]) {
      for (final unread in [0, 2]) {
        final c = content(s, unread: unread);
        final a = supportLiveAlert(l, c);
        final shown = [c.title, c.subtitle, c.person, c.badge, c.timerLabel, a.title, a.body].join('\n');
        for (final secret in ['8600', 'AA1234567', '123 45 67', 'bloklandi', 'yechildi', 'raqamim']) {
          expect(shown, isNot(contains(secret)), reason: '$s/$unread');
        }
      }
    }
  });

  test('alert: the state itself; without a subtitle — the headline', () {
    final a = supportLiveAlert(l, content('claimed'));
    expect(a.title, 'Operator ulandi');
    expect(a.body, 'Nodira Karimova · SUP-0012');
    final bare = supportLiveAlert(l, content('claimed', operator: '', workId: ''));
    expect(bare.body, 'Yordam');
  });
}
