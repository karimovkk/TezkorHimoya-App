import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_prefs.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/telegram_link_start.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_repository.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/telegram_link_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notification_settings_screen.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../profile/account_test_kit.dart';
import 'notifications_fakes.dart';

// Telegram'ni ulash (2026-11-23, web `TelegramLinkCard`): havola faqat
// https/tg, 10 daqiqa sanoq, `/auth/me` tekshiruvi, 429 kutishi; sozlamalar
// sahifasida ulanmagan — «Ulash», jarayon paneli, ulangan — «Boshqa Telegram
// hisobini ulash". Joylashuv — haqiqiy shriftlar bilan, hech narsa kesilmaydi.

/// Oldindan berilgan holat (joylashuv testlari: taymersiz).
class _Preset extends TelegramLinkController {
  _Preset(this.preset);

  final TelegramLinkState preset;

  @override
  TelegramLinkState build() {
    super.build();
    return preset;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final t0 = DateTime.utc(2026, 11, 23, 10);

  group('TelegramLinkStart.fromResponse', () {
    test('takes the first https or tg link from the known keys', () {
      final a = TelegramLinkStart.fromResponse({'url': 'https://t.me/bot?start=x1'}, t0);
      expect(a.url, 'https://t.me/bot?start=x1');
      final b = TelegramLinkStart.fromResponse({
        'data': {'deep_link': 'tg://resolve?domain=bot&start=x2'},
      }, t0);
      expect(b.url, 'tg://resolve?domain=bot&start=x2');
      expect(TelegramLinkStart.fromResponse('https://t.me/bot?start=x3', t0).url, 'https://t.me/bot?start=x3');
    });

    test('never accepts other schemes (javascript:, http:)', () {
      final r = TelegramLinkStart.fromResponse({
        'url': 'javascript:alert(1)',
        'link': 'http://t.me/bot?start=x',
        'share_url': 'intent://x',
      }, t0);
      expect(r.url, isEmpty);
      expect(TelegramLinkStart.isTelegramUrl('HTTPS://t.me/a'), isTrue);
      expect(TelegramLinkStart.isTelegramUrl('file:///etc/passwd'), isFalse);
    });

    test('rebuilds the link from the bot name and the token', () {
      final r = TelegramLinkStart.fromResponse({'bot_username': '@tezkor_bot', 'token': 'ab c'}, t0);
      expect(r.url, 'https://t.me/tezkor_bot?start=ab+c');
      // Bot nomi so'z bo'lmasa — havola yasalmaydi.
      expect(TelegramLinkStart.fromResponse({'bot': 'bad name', 'token': 't'}, t0).url, isEmpty);
    });

    test('expiry is capped at 10 minutes; unknown or odd values fall back to 10 minutes', () {
      DateTime at(Map<String, dynamic> d) =>
          TelegramLinkStart.fromResponse({'url': 'https://t.me/b', ...d}, t0).expiresAt;
      expect(at({'expires_in': 300}), t0.add(const Duration(minutes: 5)));
      expect(at({'expires_in': 1800}), t0.add(const Duration(minutes: 10)));
      expect(at({'expires_at': '2026-11-23T10:03:00Z'}), t0.add(const Duration(minutes: 3)));
      expect(at({'expires_at': '2026-11-23T15:00:00Z'}), t0.add(const Duration(minutes: 10)), reason: '> 1 h');
      expect(at({'expires_at': '2026-11-23T09:00:00Z'}), t0.add(const Duration(minutes: 10)), reason: 'past');
      expect(at({}), t0.add(const Duration(minutes: 10)));
    });

    test('linked / already_linked flags', () {
      expect(TelegramLinkStart.fromResponse({'linked': true}, t0).linked, isTrue);
      expect(
        TelegramLinkStart.fromResponse({
          'data': {'already_linked': true},
        }, t0).linked,
        isTrue,
      );
      expect(TelegramLinkStart.fromResponse({'url': 'https://t.me/b'}, t0).linked, isFalse);
    });
  });

  group('telegramLinkedOf', () {
    AppUser user(Map<String, dynamic> j) => AppUser.fromJson({'id': 'u', 'role': 'advokat', ...j});
    test('true, false or unknown (the field is missing)', () {
      expect(telegramLinkedOf(user({'telegram_linked': true})), isTrue);
      expect(telegramLinkedOf(user({'telegram_chat_id': '12345'})), isTrue);
      expect(telegramLinkedOf(user({'telegram_chat_id': ''})), isFalse);
      expect(telegramLinkedOf(user({'telegram_linked': false})), isFalse);
      expect(telegramLinkedOf(user({'telegram': <String, dynamic>{}})), isFalse);
      expect(telegramLinkedOf(user({})), isNull);
      expect(telegramLinkedOf(null), isNull);
    });
  });

  group('TelegramLinkController', () {
    late FakeNotificationsRepository repo;
    late KitSession session;
    late DateTime now;

    ProviderContainer make({Map<String, dynamic> me = const {'telegram_linked': false}}) {
      repo = FakeNotificationsRepository();
      session = KitSession(role: 'advokat', extra: me);
      final c = ProviderContainer(
        overrides: [
          notificationsRepositoryProvider.overrideWithValue(repo),
          sessionProvider.overrideWith(() => session),
          telegramLinkClockProvider.overrideWithValue(() => now),
        ],
      );
      c.listen(telegramLinkProvider, (_, _) {});
      return c;
    }

    test('start → link; opened → /auth/me every 5 s; linked → done', () {
      fakeAsync((async) {
        now = t0;
        final c = make();
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        final link = c.read(telegramLinkProvider).link!;
        expect(link.url, 'https://t.me/tezkor_bot?start=abc123');
        expect(link.relink, isFalse);
        expect(link.expiresAt, t0.add(const Duration(minutes: 10)));

        // Ochilmaguncha tekshiruv yo'q.
        now = t0.add(const Duration(seconds: 6));
        async.elapse(const Duration(seconds: 6));
        expect(session.refreshes, 0);

        c.read(telegramLinkProvider.notifier).markOpened();
        expect(c.read(telegramLinkProvider).waiting, isTrue);
        now = t0.add(const Duration(seconds: 11));
        async.elapse(const Duration(seconds: 5));
        expect(session.refreshes, 1);

        session.nextMe = {'telegram_linked': true};
        now = t0.add(const Duration(seconds: 16));
        async.elapse(const Duration(seconds: 5));
        final s = c.read(telegramLinkProvider);
        expect(s.link, isNull, reason: 'linked — the link closes');
        expect(s.linkedSeq, 1);
        // Keyin so'rov yo'q.
        final before = session.refreshes;
        async.elapse(const Duration(seconds: 30));
        expect(session.refreshes, before);
        c.dispose();
      });
    });

    test('expiry: a last check, then "expired"; a new link restarts the countdown', () {
      fakeAsync((async) {
        now = t0;
        final c = make();
        repo.telegramAnswer = const {'url': 'https://t.me/b?start=x', 'expires_in': 60};
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        c.read(telegramLinkProvider.notifier).markOpened();
        now = t0.add(const Duration(seconds: 59));
        expect(c.read(telegramLinkProvider).showExpired(now), isFalse);
        now = t0.add(const Duration(seconds: 60));
        // Muddat o'tdi, lekin oxirgi tekshiruv hali qaytmagan — "tugadi" demaydi.
        expect(c.read(telegramLinkProvider).showExpired(now), isFalse);
        async.elapse(const Duration(seconds: 60));
        expect(c.read(telegramLinkProvider).finalChecked, isTrue);
        expect(c.read(telegramLinkProvider).showExpired(now), isTrue);

        repo.telegramAnswer = const {'url': 'https://t.me/b?start=y'};
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        expect(c.read(telegramLinkProvider).link!.url, 'https://t.me/b?start=y');
        expect(c.read(telegramLinkProvider).showExpired(now), isFalse);
        expect(repo.telegramStarts, 2);
        c.dispose();
      });
    });

    test('an unopened link expires without checks', () {
      fakeAsync((async) {
        now = t0;
        final c = make();
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        now = t0.add(const Duration(minutes: 10));
        async.elapse(const Duration(minutes: 10));
        expect(session.refreshes, 0);
        expect(c.read(telegramLinkProvider).showExpired(now), isTrue);
        c.dispose();
      });
    });

    test('a link issued while linked is a relink: no checks, "Done" closes it', () {
      fakeAsync((async) {
        now = t0;
        final c = make(me: const {'telegram_linked': true});
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        final link = c.read(telegramLinkProvider).link!;
        expect(link.relink, isTrue);
        c.read(telegramLinkProvider.notifier).markOpened();
        async.elapse(const Duration(seconds: 30));
        expect(session.refreshes, 0);
        c.read(telegramLinkProvider.notifier).cancel();
        expect(c.read(telegramLinkProvider).link, isNull);
        c.dispose();
      });
    });

    test('"already linked" without a link marks the account linked', () {
      fakeAsync((async) {
        now = t0;
        final c = make();
        repo.telegramAnswer = const {'already_linked': true};
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        expect(c.read(telegramLinkProvider).link, isNull);
        expect(c.read(telegramLinkProvider).linkedSeq, 1);
        expect(telegramLinkedOf(c.read(sessionProvider).user), isTrue);
        c.dispose();
      });
    });

    test('429 waits as long as the server says; no answer → a failure', () {
      fakeAsync((async) {
        now = t0;
        final c = make();
        repo.telegramError = ApiError(429, message: 'Juda tez', retryAfter: 30);
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        final s = c.read(telegramLinkProvider);
        expect(s.waitUntil, t0.add(const Duration(seconds: 30)));
        expect(s.error, isA<ApiError>());
        // Kutish paytida so'rov yuborilmaydi.
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        expect(repo.telegramStarts, 1);

        repo.telegramError = null;
        repo.telegramAnswer = const <String, dynamic>{};
        now = t0.add(const Duration(seconds: 31));
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        expect(c.read(telegramLinkProvider).error, isA<TelegramLinkFailure>());
        c.dispose();
      });
    });

    test('/auth/me without a telegram field stops the checks', () {
      fakeAsync((async) {
        now = t0;
        final c = make();
        c.read(telegramLinkProvider.notifier).start();
        async.flushMicrotasks();
        c.read(telegramLinkProvider.notifier).markOpened();
        // Javobda telegram maydoni yo'q — holat noma'lum.
        session.replaceMe = const {'id': 'me', 'role': 'advokat'};
        now = t0.add(const Duration(seconds: 5));
        async.elapse(const Duration(seconds: 5));
        expect(c.read(telegramLinkProvider).canPoll, isFalse);
        final before = session.refreshes;
        async.elapse(const Duration(seconds: 20));
        expect(session.refreshes, before);
        c.dispose();
      });
    });
  });

  group('settings screen', () {
    late FakeNotificationsRepository repo;

    List<Override> overrides({
      Map<String, dynamic> me = const {'telegram_linked': false},
      TelegramLinkState? preset,
      String role = 'client',
    }) => [
      sessionProvider.overrideWith(() => KitSession(role: role, extra: me)),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(FakeUserSocket()),
      notificationsRepositoryProvider.overrideWithValue(repo),
      telegramLinkClockProvider.overrideWithValue(() => t0),
      if (preset != null) telegramLinkProvider.overrideWith(() => _Preset(preset)),
    ];

    setUp(() {
      repo = FakeNotificationsRepository()..prefs = NotificationPrefs.fromJson(const {'push': true, 'telegram': true});
    });

    testWidgets('not linked: "Connect" instead of the switch; tap → link panel; cancel', (tester) async {
      final l = kitL10n('uz');
      await pumpAccount(tester, const NotificationSettingsScreen(), overrides: overrides(role: 'advokat'));
      expect(find.byType(Switch), findsNWidgets(NotificationPrefKey.values.length - 1));
      expect(find.text(l.notificationsTgHintSeller), findsOneWidget);
      await tester.tap(find.text(l.notificationsTgConnect));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(repo.telegramStarts, 1);
      expect(find.text(l.notificationsTgOpen), findsOneWidget);
      expect(find.text(l.notificationsTgTimeLeft('10:00')), findsOneWidget);
      await tester.ensureVisible(find.text(l.notificationsTgCancel));
      await tester.pump();
      await tester.tap(find.text(l.notificationsTgCancel));
      await tester.pump();
      expect(find.text(l.notificationsTgOpen), findsNothing);
      await closeAccount(tester);
    });

    testWidgets('linked: the switch stays and "link a different account" is offered', (tester) async {
      final l = kitL10n('uz');
      await pumpAccount(
        tester,
        const NotificationSettingsScreen(),
        overrides: overrides(me: const {'telegram_linked': true}),
      );
      expect(find.byType(Switch), findsNWidgets(NotificationPrefKey.values.length));
      expect(find.text(l.notificationsTgLinkedBadge), findsOneWidget);
      expect(find.text(l.notificationsTgRelink), findsOneWidget);
      expect(find.text(l.notificationsTgConnect), findsNothing);
      await closeAccount(tester);
    });

    testWidgets('unknown state (no telegram field in /auth/me): the switch stays, "Connect Telegram" is offered', (
      tester,
    ) async {
      final l = kitL10n('uz');
      await pumpAccount(tester, const NotificationSettingsScreen(), overrides: overrides(me: const {}));
      expect(find.byType(Switch), findsNWidgets(NotificationPrefKey.values.length));
      expect(find.text(l.notificationsTgConnectFull), findsOneWidget);
      await tester.tap(find.text(l.notificationsTgConnectFull));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(repo.telegramStarts, 1);
      expect(find.text(l.notificationsTgOpen), findsOneWidget);
      await closeAccount(tester);
    });

    testWidgets('a start error is shown under the channels', (tester) async {
      final l = kitL10n('uz');
      repo.telegramError = ApiError(503);
      await pumpAccount(tester, const NotificationSettingsScreen(), overrides: overrides());
      await tester.tap(find.text(l.notificationsTgConnect));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text(l.notificationsTgErrUnavailable), findsOneWidget);
      await closeAccount(tester);
    });

    group('layout', () {
      setUpAll(loadPreviewFonts);

      final active = TelegramLinkState(
        link: TelegramActiveLink(
          url: 'https://t.me/tezkor_himoya_bot?start=abc',
          expiresAt: t0.add(const Duration(minutes: 9, seconds: 41)),
          opened: true,
        ),
      );
      final expired = TelegramLinkState(
        link: TelegramActiveLink(url: 'https://t.me/tezkor_himoya_bot?start=abc', expiresAt: t0, opened: true),
        finalChecked: true,
        error: ApiError(503),
      );

      for (final width in kitWidths) {
        for (final lang in kitLangs) {
          for (final scale in kitScales) {
            testWidgets('nothing cut: not linked, link, expired ($width pt, $lang, ×$scale)', (tester) async {
              final height = 1400 * scale + 600;
              for (final (name, preset, role) in [
                ('not linked', null, 'advokat'),
                ('link', active, 'client'),
                ('expired', expired, 'yurist'),
              ]) {
                await pumpAccount(
                  tester,
                  const NotificationSettingsScreen(),
                  overrides: overrides(preset: preset, role: role),
                  width: width,
                  height: height,
                  lang: lang,
                  scale: scale,
                );
                expectNothingCut(tester, '$name $width $lang ×$scale');
                expectTapTargets(tester, name);
                await closeAccount(tester);
              }
            });
          }
        }
      }

      testWidgets('dark theme renders the panel', (tester) async {
        for (final preset in [active, expired]) {
          await pumpAccount(
            tester,
            const NotificationSettingsScreen(),
            overrides: overrides(preset: preset),
            dark: true,
            width: 320,
            height: 2400,
            scale: 1.3,
          );
          expectNothingCut(tester, 'dark');
          await closeAccount(tester);
        }
      });
    });
  });
}
