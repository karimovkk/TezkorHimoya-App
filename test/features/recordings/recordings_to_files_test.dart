// 28215 (2026-11-28): uchrashuv yozuvini advokat "Fayllarim"ga — mijoz papkasiga qo'yadi (u yerda mavjud
// `POST /workspace/files/upload` va «Matnga o'girish»). Yozuv chiquvchi qutiga (asl fayl o'chirilmaydi) va
// "Fayllarim" ochiladi. Mijozda va "Fayllarim" yopiq hisobda — bu amal yo'q.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/recordings_screen.dart';

import '../../../test_preview/fakes/recording_fakes.dart';

class _Session extends SessionController {
  _Session(this.role);

  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-rec', 'role': role, 'name': 'Salim Nazarov'}),
    seller: role == 'client'
        ? null
        : SellerAccess.fromJson({
            'limited_access': false,
            'available_actions': {'accept_orders': true, 'secure_chat': true},
          }),
  );
}

Future<ProviderContainer> _pump(WidgetTester tester, String role) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: Routes.recordings,
    routes: [
      GoRoute(path: Routes.recordings, builder: (_, _) => const RecordingsScreen()),
      GoRoute(
        path: Routes.sellerFiles,
        builder: (_, _) => const Scaffold(body: Text('FILES')),
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sessionProvider.overrideWith(() => _Session(role)),
      recordingsStoreProvider.overrideWithValue(MemRecordingsStore(recSamples())),
      recordingFilesProvider.overrideWithValue(FakeRecordingFiles()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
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
  return container;
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => RecordingsScreen.debugClock = () => recPreviewNow);
  tearDown(() => RecordingsScreen.debugClock = null);

  testWidgets('lawyer: «Fayllarimga yuklash» puts the recording in the outbox (kept) and opens My files', (
    tester,
  ) async {
    final container = await _pump(tester, 'advokat');
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    expect(find.text(l.recordingsToFilesHint), findsOneWidget);
    await tester.tap(find.text(l.recordingsToFiles));
    await tester.pumpAndSettle();
    expect(find.text('FILES'), findsOneWidget);
    final out = container.read(shareOutboxProvider)!;
    expect(out.single.path, '/fake/recordings/20261121-130500-a1b2.wav');
    expect(out.single.name, endsWith('.wav'));
    expect(out.single.temp, isFalse, reason: 'the original recording stays on the phone');
  });

  testWidgets('client: no «Fayllarimga yuklash»', (tester) async {
    await _pump(tester, 'client');
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    expect(find.text(l.recordingsPlay), findsOneWidget);
    expect(find.text(l.recordingsToFiles), findsNothing);
  });
}
