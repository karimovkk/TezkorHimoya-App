import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_logo.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/ui/login_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/register_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/staff_use_web_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/welcome_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/language_switch.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/welcome_orbit.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'auth_fakes.dart';

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

class _Legal implements LegalRepository {
  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => const [];

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async => const [];

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async =>
      const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);

  @override
  Future<ConsentDoc> getDoc(String id, String lang) => throw UnimplementedError();

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) => throw UnimplementedError();
}

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

/// Halqa cheksiz aylanadi — `pumpAndSettle` o'rniga aniq vaqt.
Future<void> _wait(WidgetTester tester, [int ms = 900]) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms ~/ 2));
  await tester.pump(Duration(milliseconds: ms ~/ 2));
}

int _drawn = 0;
bool _counting = false;

/// 16 ms qadamlar bilan [d] o'tkazadi va shu vaqtda nechta kadr so'ralganini
/// qaytaradi (test binding'i kadrni faqat so'ralganda chizadi).
Future<int> _framesFor(WidgetTester tester, Duration d) async {
  if (!_counting) {
    _counting = true;
    SchedulerBinding.instance.addPersistentFrameCallback((_) => _drawn++);
  }
  final start = _drawn;
  const frame = Duration(milliseconds: 16);
  for (var t = Duration.zero; t < d; t += frame) {
    await tester.pump(frame);
  }
  return _drawn - start;
}

/// Halqalarning hozirgi burchagi (kod bilan chiziladigan halqalar).
double _turnOf(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(WelcomeOrbit),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_OrbitPainter'),
    ),
  );
  // ignore: avoid_dynamic_calls
  return (paint.painter! as dynamic).turn as double;
}

/// Bir soniyadagi burilish.
final _perSecond = 2 * math.pi / WelcomeOrbit.spinPeriod.inSeconds;

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(loadPreviewFonts);

  late Prefs prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
  });

  /// Ilovaning haqiqiy routeri: kirmagan foydalanuvchi, kirish animatsiyasi tugagan.
  Future<FakeSession> pumpApp(WidgetTester tester) async {
    final session = FakeSession();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(() => session),
          introDoneProvider.overrideWith(_IntroDone.new),
          prefsProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          legalRepositoryProvider.overrideWithValue(_Legal()),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('uz'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: _delegates,
            routerConfig: ref.watch(routerProvider),
          ),
        ),
      ),
    );
    await _wait(tester);
    return session;
  }

  testWidgets('signed out: after the intro the welcome page opens with both actions', (tester) async {
    _size(tester, const Size(393, 852));
    await pumpApp(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text(l.authWelcomeTitle), findsOneWidget);
    expect(find.text(l.authWelcomeSubtitle), findsOneWidget);
    // Asosiy — "Hisob yaratish" (to'ldirilgan), ikkinchisi — "Kirish".
    expect(find.widgetWithText(FilledButton, l.authCreateAccount), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, l.authGoLogin), findsOneWidget);
    expect(find.byType(LanguageSwitch), findsOneWidget);
    // Logo va yozuv — splash'dan uchib keladigan Hero'lar.
    expect(find.byWidgetPredicate((w) => w is Hero && w.tag == BrandHero.mark), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Hero && w.tag == BrandHero.wordmark), findsOneWidget);
    expect(find.byType(WelcomeOrbit), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('create account and log in open above welcome; back (button or system) returns to it', (tester) async {
    _size(tester, const Size(393, 852));
    await pumpApp(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    // Hisob yaratish → ro'yxatdan o'tish formasi ("Advokat yoki yuristmisiz?" joyi
    // bilan); bo'sh formadagi "orqaga" — xush kelibsiz.
    await tester.tap(find.text(l.authCreateAccount));
    await _wait(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text(l.authProEntryTitle), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await _wait(tester);
    expect(find.byType(RegisterScreen), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);

    // Kirish → kirish sahifasi; tepada "orqaga".
    await tester.tap(find.text(l.authGoLogin));
    await _wait(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await _wait(tester);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);

    // Tizim "orqaga"si ham (Android).
    await tester.tap(find.text(l.authGoLogin));
    await _wait(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await _wait(tester);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('login ↔ register links never stack up; back always lands on welcome', (tester) async {
    _size(tester, const Size(393, 852));
    await pumpApp(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    await tester.tap(find.text(l.authGoLogin));
    await _wait(tester);
    // Kirish sahifasidagi "Hisob yaratish" → ro'yxatdan o'tish.
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, l.authCreateAccount));
    await tester.tap(find.widgetWithText(OutlinedButton, l.authCreateAccount));
    await _wait(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    // "Hisobingiz bormi? Kirish" → kirish (orqaga qaytish emas).
    await tester.tap(find.widgetWithText(TextButton, l.authGoLogin));
    await _wait(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
    await tester.tap(find.byType(BackButton));
    await _wait(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('once signed in, the welcome page is left (staff → "use the website")', (tester) async {
    _size(tester, const Size(393, 852));
    final session = await pumpApp(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    session.set(
      SessionState(
        status: AuthStatus.signedIn,
        user: AppUser.fromJson({'id': 'u1', 'role': 'call_center', 'phone': '+998901234567'}),
      ),
    );
    await _wait(tester);
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(StaffUseWebScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  group('layout: 320–430 pt × uz/ru/en × text ×1 / ×1.3 / ×2, light and dark — nothing overflows', () {
    for (final width in [320.0, 375.0, 393.0, 430.0]) {
      for (final lang in ['uz', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('$width pt, $lang, ×$scale', (tester) async {
            final height = width == 320 ? 568.0 : (width == 375 ? 667.0 : (width == 393 ? 852.0 : 932.0));
            _size(tester, Size(width, height));
            final l = await AppLocalizations.delegate.load(Locale(lang));
            for (final dark in [false, true]) {
              await tester.pumpWidget(
                ProviderScope(
                  key: UniqueKey(),
                  overrides: [prefsProvider.overrideWithValue(prefs)],
                  child: MaterialApp(
                    theme: dark ? AppTheme.dark() : AppTheme.light(),
                    locale: Locale(lang),
                    supportedLocales: AppLocalizations.supportedLocales,
                    localizationsDelegates: _delegates,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!,
                    ),
                    home: const WelcomeScreen(),
                  ),
                ),
              );
              await _wait(tester, 1600);
              expect(tester.takeException(), isNull);
              // Tugmalar har doim ko'rinadi va nomi to'liq ("…" bilan kesilmaydi).
              for (final label in [l.authCreateAccount, l.authGoLogin]) {
                final text = tester.renderObject<RenderParagraph>(find.text(label));
                expect(text.didExceedMaxLines, isFalse);
                final box = tester.getRect(find.text(label));
                expect(box.bottom, lessThanOrEqualTo(height));
                expect(box.left, greaterThanOrEqualTo(0));
                expect(box.right, lessThanOrEqualTo(width));
              }
              // Sarlavhada so'z o'rtasidan bo'linish yo'q (FitText).
              final title = tester.renderObject<RenderParagraph>(find.text(l.authWelcomeTitle));
              final words = l.authWelcomeTitle.split(RegExp(r'[\s ]+'));
              final painter = TextPainter(
                text: TextSpan(text: words.reduce((a, b) => a.length >= b.length ? a : b), style: title.text.style),
                textDirection: TextDirection.ltr,
                textScaler: title.textScaler,
              )..layout();
              expect(painter.width, lessThanOrEqualTo(title.size.width + 0.5));
              painter.dispose();
            }
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  });

  testWidgets('reduce motion: the orbit is drawn at once and does not spin', (tester) async {
    _size(tester, const Size(393, 852));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: _delegates,
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
          home: const WelcomeScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(WelcomeOrbit), findsOneWidget);
    // Hech qanday animatsiya qolmagan: sahifa darhol "tinchiydi".
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  /// Faqat xush kelibsiz sahifasi ([iosReduce] — iOS "Reduce Motion", faqat `reduceMotion`).
  Future<void> pumpWelcome(WidgetTester tester, {bool iosReduce = false}) async {
    _size(tester, const Size(393, 852));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: _delegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(reduceMotion: iosReduce),
            child: child!,
          ),
          home: const WelcomeScreen(),
        ),
      ),
    );
  }

  testWidgets('after the entrance the rings keep turning slowly (90 s a turn) at no more than 20 frames a second', (
    tester,
  ) async {
    await pumpWelcome(tester);
    await _framesFor(tester, const Duration(seconds: 2));
    final a = _turnOf(tester);
    final frames = await _framesFor(tester, const Duration(seconds: 5));
    expect(frames, inInclusiveRange(90, 101), reason: '20 frames a second (was 60/120)');
    expect(_turnOf(tester) - a, closeTo(5 * _perSecond, 0.01), reason: 'the same speed as before');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a sheet over it (like the language one): the rings stop, then go on from the same angle', (
    tester,
  ) async {
    await pumpWelcome(tester);
    await _framesFor(tester, const Duration(seconds: 2));
    unawaited(
      showModalBottomSheet<void>(
        context: tester.element(find.byType(WelcomeOrbit)),
        builder: (_) => const SizedBox(height: 200, child: Center(child: Text('sheet'))),
      ),
    );
    await _framesFor(tester, const Duration(milliseconds: 600)); // oynaning kirishi
    final a = _turnOf(tester);
    expect(await _framesFor(tester, const Duration(seconds: 4)), 0, reason: 'nothing turns under the sheet');
    expect(_turnOf(tester), a);

    Navigator.of(tester.element(find.text('sheet'))).pop();
    await _framesFor(tester, const Duration(milliseconds: 600)); // oynaning chiqishi
    final b = _turnOf(tester);
    expect(b - a, inInclusiveRange(0.0, 0.7 * _perSecond), reason: 'goes on where it stopped — no jump');
    await _framesFor(tester, const Duration(seconds: 2));
    expect(_turnOf(tester) - b, closeTo(2 * _perSecond, 0.01));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('in the background the rings stop and come back where they were', (tester) async {
    await pumpWelcome(tester);
    await _framesFor(tester, const Duration(seconds: 2));
    final binding = tester.binding;
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    final a = _turnOf(tester);
    await _framesFor(tester, const Duration(seconds: 10));
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await _framesFor(tester, const Duration(milliseconds: 200));
    expect(_turnOf(tester) - a, inInclusiveRange(0.0, 0.4 * _perSecond), reason: 'no jump after 10 s away');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('iOS reduce motion (reduceMotion only): drawn at once and still — no frames, no turning', (tester) async {
    await pumpWelcome(tester, iosReduce: true);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    final a = _turnOf(tester);
    expect(await _framesFor(tester, const Duration(seconds: 3)), 0);
    expect(_turnOf(tester), a);
    await tester.pumpWidget(const SizedBox());
  });
}
