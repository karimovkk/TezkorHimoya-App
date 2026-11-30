import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';

/// Sekin yuklangan hujjat qulf o'rnatilgandan keyin tugasa — tizim ko'ruvchisi
/// (QuickLook / tashqi ilova) va ulashish oynasi qulf paneli ustida ochilmaydi.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const openFile = MethodChannel('open_file');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final channelCalls = <MethodCall>[];

  setUp(() {
    channelCalls.clear();
    messenger.setMockMethodCallHandler(openFile, (call) async {
      channelCalls.add(call);
      return '{"type":0,"message":"done"}';
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(openFile, null));

  const file = DownloadedFile(bytes: [1, 2, 3], fileName: 'shartnoma.pdf', contentType: 'application/pdf');

  testWidgets('the lock engages while a download is pending: nothing opens over it', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(RecordingSession.new),
        ...appLockTestOverrides(config: fakeLockConfig()),
      ],
    );
    addTearDown(c.dispose);
    c.read(appLockProvider);
    await tester.pump();
    expect(AppLockTrip.blocking, isTrue, reason: 'locked at start');
    expect(await c.read(appLockProvider.notifier).submitPin(Uint8List.fromList(const [1, 3, 5, 7])), isA<PinOk>());
    expect(AppLockTrip.blocking, isFalse);

    // Foydalanuvchi hujjatni bosdi — yuklash davom etmoqda.
    final download = Completer<DownloadedFile>();
    final opening = download.future.then(FileOpener.open);
    final sharing = download.future.then(FileOpener.share);

    // Ilova fonga o'tib qaytdi ("Darhol") — qulflandi.
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(c.read(appLockProvider).phase, AppLockPhase.locked);
    expect(AppLockTrip.blocking, isTrue);

    download.complete(file);
    expect(await opening, isFalse, reason: 'callers show "could not open"');
    expect(await sharing, isFalse);
    expect(channelCalls, isEmpty, reason: 'OpenFilex is never asked to present a viewer');
  });

  test('no lock controller: never blocking', () {
    expect(AppLockTrip.blocking, isFalse);
  });
}
