import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/activity_entry.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/ui/security_events_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/security_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/activity_entry_tile.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart' show appLockTestOverrides;
import '../../../test_preview/fakes/profile_fakes.dart' show previewSecurityEvents;
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'account_test_kit.dart';
import 'fake_api.dart';

// Xavfsizlik jurnali (2026-11-23, web `AccountAudit`): «Xavfsizlik hodisalari»
// (`GET /auth/security-events`). IP — faqat egasiga (o'z jurnali). Joylashuv —
// haqiqiy shriftlar.

void main() {
  group('ActivityEntry.fromJson', () {
    test('reads the main and fallback keys', () {
      final a = ActivityEntry.fromJson({
        'id': 'a1',
        'type': 'login',
        'description': 'Parol bilan',
        'title_uz': 'Kirish',
        'description_uz': 'Telefon va parol',
        'ip_address': '1.2.3.4',
        'user_agent': 'iPhone',
        'timestamp': '2026-11-20T08:00:00Z',
      });
      expect(a.action, 'login');
      expect(a.detail, 'Parol bilan');
      expect(a.titleUz, 'Kirish');
      expect(a.descriptionUz, 'Telefon va parol');
      expect(a.ip, '1.2.3.4');
      expect(a.device, 'iPhone');
      expect(a.createdAt, DateTime.utc(2026, 11, 20, 8));
      final b = ActivityEntry.fromJson({
        'event': 'otp_failed',
        'details': 'x',
        'meta': {'ip': '5.6.7.8'},
      });
      expect(b.action, 'otp_failed');
      expect(b.detail, 'x');
      expect(b.ip, '5.6.7.8');
      expect(
        ActivityEntry.fromJson({
          'details': {'a': 1},
        }).detail,
        isEmpty,
      );
    });

    test('lists come as items, data, logs, events or a bare array', () {
      for (final body in [
        {'items': previewSecurityEvents()},
        {'data': previewSecurityEvents()},
        {'logs': previewSecurityEvents()},
        {'events': previewSecurityEvents()},
        previewSecurityEvents(),
      ]) {
        expect(ActivityEntry.listFromBody(body), hasLength(previewSecurityEvents().length));
      }
    });
  });

  group('labels', () {
    test('labels: known types translated, unknown humanized', () {
      final l = kitL10n('en');
      expect(activityLabel(l, 'new_ip_login'), l.profileLogNewIpLogin);
      expect(activityLabel(l, 'login_failed'), l.profileLogFailedLogin);
      expect(activityLabel(l, 'case.archived'), 'Case archived');
      expect(activityLabel(l, ''), '—');
    });
  });

  group('screens', () {
    late FakeApi api;
    Object? securityError;

    Object? reply(String method, String path, Object? body) {
      if (path == '/auth/security-events') {
        if (securityError != null) throw securityError!;
        return {'items': previewSecurityEvents()};
      }
      return <String, dynamic>{};
    }

    List<Override> overrides() => [
      sessionProvider.overrideWith(() => KitSession()),
      profileRepositoryProvider.overrideWithValue(ProfileRepository(ProfileApi(api))),
      ...appLockTestOverrides(),
    ];

    setUp(() {
      securityError = null;
      api = FakeApi(reply);
    });

    testWidgets('security page has no «Hisob tarixi» (owner, 2026-11-28: umuman ko\'rinmasin)', (tester) async {
      final l = kitL10n('uz');
      await pumpAccount(tester, const SecurityScreen(), overrides: overrides(), height: 1800);
      expect(find.text('Hisob tarixi'), findsNothing);
      expect(find.text(l.profileSecurityEventsTitle), findsNothing);
      expect(api.calls.map((c) => c.path), isNot(contains('/auth/security-events')));
      await closeAccount(tester);
    });

    testWidgets('security events: error with retry, then empty', (tester) async {
      final l = kitL10n('uz');
      securityError = ApiError.network();
      await pumpAccount(tester, const SecurityEventsScreen(), overrides: overrides());
      expect(find.byType(ErrorView), findsOneWidget);
      securityError = null;
      api = FakeApi((m, p, b) => p == '/auth/security-events' ? <Object>[] : <String, dynamic>{});
      await closeAccount(tester);
      await pumpAccount(tester, const SecurityEventsScreen(), overrides: overrides());
      expect(find.text(l.profileSecurityEventsEmpty), findsOneWidget);
      await closeAccount(tester);
    });

    testWidgets('security events: one row per event', (tester) async {
      await pumpAccount(tester, const SecurityEventsScreen(), overrides: overrides(), height: 1600);
      expect(find.byType(ActivityEntryTile), findsNWidgets(previewSecurityEvents().length));
      await closeAccount(tester);
    });

    group('layout', () {
      setUpAll(loadPreviewFonts);
      for (final width in kitWidths) {
        for (final lang in kitLangs) {
          for (final scale in kitScales) {
            testWidgets('journals are whole ($width pt, $lang, ×$scale)', (tester) async {
              final height = 2000 * scale + 600;
              for (final screen in const [SecurityEventsScreen()]) {
                await pumpAccount(
                  tester,
                  screen,
                  overrides: overrides(),
                  width: width,
                  height: height,
                  lang: lang,
                  scale: scale,
                );
                expectNothingCut(tester, '${screen.runtimeType} $width $lang ×$scale');
                expectTapTargets(tester, '${screen.runtimeType}');
                await closeAccount(tester);
              }
            });
          }
        }
      }

      testWidgets('dark theme', (tester) async {
        for (final screen in const [SecurityEventsScreen()]) {
          await pumpAccount(tester, screen, overrides: overrides(), dark: true, width: 320, height: 2400, scale: 1.3);
          expectNothingCut(tester, 'dark ${screen.runtimeType}');
          await closeAccount(tester);
        }
      });
    });
  });
}
