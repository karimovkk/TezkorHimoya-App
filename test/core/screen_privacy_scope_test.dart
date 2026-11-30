import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/protected_content.dart';
import 'package:tezkor_himoya_app/core/widgets/screen_privacy_scope.dart';

import '../helpers/screen_privacy_fake.dart';

final l = lookupAppLocalizations(const Locale('uz'));

const _secret = 'MAXFIY NAMUNA MATNI';

final _secretFinder = find.text(_secret);

/// Ilova: bosh sahifa → "open" tugmasi himoyalangan sahifani ochadi.
Widget _app(ProviderContainer c, {Widget Function(BuildContext)? protectedBody, double textScale = 1}) {
  return UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('uz'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (ctx) => _ProtectedPage(body: protectedBody))),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Himoyalangan sahifa. [body] berilsa — u o'zi hududni belgilaydi (sahifa
/// darajasidagi `ScreenPrivacyScope` qo'yilmaydi).
class _ProtectedPage extends StatelessWidget {
  const _ProtectedPage({this.body});

  final Widget Function(BuildContext)? body;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('protected')),
    body:
        body?.call(context) ??
        ScreenPrivacyScope(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('ochiq sarlavha'),
              const ProtectedContent(child: Text(_secret)),
              Builder(
                builder: (ctx) => TextButton(
                  onPressed: () =>
                      Navigator.of(ctx)
                          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('cover page')))),
                  child: const Text('cover'),
                ),
              ),
            ],
          ),
        ),
  );
}

ProviderContainer _container(FakeScreenPrivacy fake) {
  final c = ProviderContainer(overrides: [fake.override]);
  addTearDown(c.dispose);
  return c;
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  await flushPrivacy(tester);
}

/// Oxirgi egasi ketgach himoya o'chadigan vaqt o'tsin.
Future<void> _afterRelease(WidgetTester tester) async {
  await tester.pump(ScreenPrivacyController.releaseDelay);
  await flushPrivacy(tester);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('opening a protected page turns protection on; the text waits for the confirmation', (tester) async {
    final fake = FakeScreenPrivacy(tester)..gate = Completer<void>();
    final c = _container(fake);
    await tester.pumpWidget(_app(c));
    expect(fake.calls, isEmpty);

    await tester.tap(find.text('open'));
    await tester.pump();
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    // Native hali tasdiqlamagan: matn joyini egallaydi, lekin chizilmaydi va bosilmaydi.
    await tester.pumpAndSettle();
    expect(_secretFinder, findsOneWidget);
    expect(_secretFinder.hitTestable(), findsNothing);
    expect(find.text('ochiq sarlavha').hitTestable(), findsOneWidget);
    final hiddenSize = tester.getSize(_secretFinder);

    fake.gate!.complete();
    fake.gate = null;
    await flushPrivacy(tester);
    expect(_secretFinder.hitTestable(), findsOneWidget);
    // Joylashuv sakramaydi.
    expect(tester.getSize(_secretFinder), hiddenSize);
    await _close(tester);
  });

  testWidgets('a dialog or a bottom sheet over the page keeps protection on', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    await tester.pumpWidget(_app(c));
    await _open(tester);
    expect(fake.calls, [true]);

    final context = tester.element(find.text('ochiq sarlavha'));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(content: Text('dialog')),
      ),
    );
    await tester.pumpAndSettle();
    await _afterRelease(tester);
    expect(fake.calls, [true]);
    expect(c.read(screenPrivacyProvider).active, isTrue);
    Navigator.of(tester.element(find.text('dialog'))).pop();
    await tester.pumpAndSettle();

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => const SizedBox(height: 200, child: Text('sheet')),
      ),
    );
    await tester.pumpAndSettle();
    await _afterRelease(tester);
    expect(fake.calls, [true]);
    expect(_secretFinder, findsOneWidget);
    Navigator.of(tester.element(find.text('sheet'))).pop();
    await tester.pumpAndSettle();
    await _afterRelease(tester);
    expect(fake.calls, [true]);
    await _close(tester);
  });

  testWidgets('an opaque page over it turns protection off; coming back turns it on again', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    await tester.pumpWidget(_app(c));
    await _open(tester);
    expect(fake.calls, [true]);

    await tester.tap(find.text('cover'));
    // O'tish paytida himoyalangan sahifa hali ko'rinib turadi.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    await tester.pumpAndSettle();
    await _afterRelease(tester);
    expect(find.text('cover page'), findsOneWidget);
    expect(fake.calls, [true, false]);

    // Orqaga: qaytish o'tishi boshlanishi bilan yoqiladi.
    Navigator.of(tester.element(find.text('cover page'))).pop();
    await tester.pump();
    await flushPrivacy(tester);
    expect(fake.calls, [true, false, true]);
    await tester.pumpAndSettle();
    expect(_secretFinder.hitTestable(), findsOneWidget);

    // Himoyalangan sahifa yopildi: 300 ms dan keyin o'chadi.
    Navigator.of(tester.element(find.text('ochiq sarlavha'))).pop();
    await tester.pumpAndSettle();
    expect(fake.calls, [true, false, true]);
    await _afterRelease(tester);
    expect(fake.calls, [true, false, true, false]);
    expect(c.read(screenPrivacyProvider).active, isFalse);
    await _close(tester);
  });

  testWidgets('an offstage subtree (another tab) is not protected', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);
    await tester.pumpWidget(
      _app(
        c,
        protectedBody: (_) => ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (_, on, child) => TickerMode(enabled: on, child: child!),
          child: const ScreenPrivacyScope(child: ProtectedContent(child: Text(_secret))),
        ),
      ),
    );
    await _open(tester);
    expect(fake.calls, [true]);

    visible.value = false;
    await tester.pump();
    await _afterRelease(tester);
    expect(fake.calls, [true, false]);

    visible.value = true;
    await tester.pump();
    await flushPrivacy(tester);
    expect(fake.calls, [true, false, true]);
    await _close(tester);
  });

  testWidgets('a screenshot shows one short message (repeats within 2 s are skipped)', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    await tester.pumpWidget(_app(c));
    await _open(tester);

    await fake.send('screenshot');
    await tester.pump();
    expect(find.text(l.screenPrivacyScreenshot), findsOneWidget);
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).removeCurrentSnackBar();
    await tester.pump();
    expect(find.text(l.screenPrivacyScreenshot), findsNothing);

    await fake.send('screenshot');
    await tester.pump();
    expect(find.text(l.screenPrivacyScreenshot), findsNothing);
    await _close(tester);
  });

  testWidgets('screen recording hides the text behind a calm notice, and stopping brings it back', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    await tester.pumpWidget(_app(c));
    await _open(tester);
    expect(_secretFinder.hitTestable(), findsOneWidget);

    await fake.send('captured', {'captured': true});
    await tester.pump();
    expect(find.text(l.screenPrivacyCapturedTitle), findsOneWidget);
    expect(find.text(l.screenPrivacyCapturedText), findsOneWidget);
    expect(_secretFinder.hitTestable(), findsNothing);

    await fake.send('captured', {'captured': false});
    await tester.pumpAndSettle();
    expect(find.text(l.screenPrivacyCapturedTitle), findsNothing);
    expect(_secretFinder.hitTestable(), findsOneWidget);
    await _close(tester);
  });

  testWidgets('if protection cannot be turned on, the text stays hidden and retry works', (tester) async {
    final fake = FakeScreenPrivacy(tester)..error = PlatformException(code: 'failed');
    final c = _container(fake);
    await tester.pumpWidget(_app(c));
    await _open(tester);
    expect(find.text(l.screenPrivacyFailedTitle), findsOneWidget);
    expect(_secretFinder.hitTestable(), findsNothing);

    fake.error = null;
    await tester.tap(find.text(l.commonRetry));
    await tester.pump();
    await flushPrivacy(tester);
    expect(fake.calls, [true, true]);
    await tester.pumpAndSettle();
    expect(find.text(l.screenPrivacyFailedTitle), findsNothing);
    expect(_secretFinder.hitTestable(), findsOneWidget);
    await _close(tester);
  });

  testWidgets('go_router tabs: switching away from a protected tab turns it off, coming back turns it on', (
    tester,
  ) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    final router = GoRouter(
      initialLocation: '/a',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: Row(
              children: [
                TextButton(onPressed: () => shell.goBranch(0), child: const Text('tab A')),
                TextButton(onPressed: () => shell.goBranch(1), child: const Text('tab B')),
              ],
            ),
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/a',
                  builder: (_, _) => const ScreenPrivacyScope(child: ProtectedContent(child: Text(_secret))),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [GoRoute(path: '/b', builder: (_, _) => const Text('ochiq tab'))],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    expect(_secretFinder.hitTestable(), findsOneWidget);

    await tester.tap(find.text('tab B'));
    await tester.pumpAndSettle();
    await _afterRelease(tester);
    expect(find.text('ochiq tab'), findsOneWidget);
    expect(fake.calls, [true, false]);

    await tester.tap(find.text('tab A'));
    await tester.pumpAndSettle();
    await flushPrivacy(tester);
    expect(fake.calls, [true, false, true]);
    expect(_secretFinder.hitTestable(), findsOneWidget);
    await _close(tester);
  });

  for (final captured in [true, false]) {
    testWidgets('320 pt with text x2: the ${captured ? 'recording' : 'failure'} notice does not overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final fake = FakeScreenPrivacy(tester)
        ..captured = captured
        ..error = captured ? null : PlatformException(code: 'failed');
      final c = _container(fake);
      await tester.pumpWidget(_app(c, textScale: 2));
      await _open(tester);
      expect(find.text(captured ? l.screenPrivacyCapturedTitle : l.screenPrivacyFailedTitle), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }
}
