import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/sos/data/models/sos_request.dart';
import 'package:tezkor_himoya_app/features/sos/data/sos_repository.dart';
import 'package:tezkor_himoya_app/features/sos/logic/sos_history_controller.dart';
import 'package:tezkor_himoya_app/features/sos/ui/widgets/sos_history_tile.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'sos_fakes.dart';

// "Murojaatlarim" (2026-11-23): `GET /sos/me`, faqat o'qish. Tarmoq yo'q —
// hamma so'rov FakeSosApi da.

const _active = {
  'id': 'sos-3',
  'status': 'on_the_way',
  'category': 'arrest',
  'chat_room_id': 'room-sos-3',
  'operator': {'name': 'Dilshod Karimov'},
  'created_at': '2026-11-23T09:05:00Z',
};
const _ringing = {
  'id': 'sos-2',
  'status': 'operator_ringing',
  'category': 'police',
  'created_at': '2026-11-23T08:40:00Z',
};
const _done = {
  'id': 'sos-1',
  'status': 'completed',
  'category': 'contract',
  'chat_room_id': 'room-sos-1',
  'created_at': '2026-11-20T14:10:00Z',
};

/// [ok] bajarilguncha kutadi (ko'pi bilan 5 s): parallel testlarda taymer kechikishi mumkin.
Future<void> _until(bool Function() ok) async {
  for (var i = 0; i < 100 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void _phone(WidgetTester tester, {double width = 393, double height = 852}) {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  late AppLocalizations l;

  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  group('data', () {
    test('the list is read newest first; an old backend without the route is an empty list', () async {
      final api = FakeSosApi()..history = [_active, _ringing, _done];
      final page = await SosRepository(api).mine();
      expect(page.items.map((r) => r.id), ['sos-3', 'sos-2', 'sos-1']);
      final r = page.items.first;
      expect((r.status, r.category, r.roomId, r.dutyName), ('on_the_way', 'arrest', 'room-sos-3', 'Dilshod Karimov'));
      expect(r.isFinished, isFalse);
      expect(page.items.last.isFinished, isTrue);

      final old = FakeSosApi()..historyError = ApiError(404);
      expect((await SosRepository(old).mine()).items, isEmpty);
      final down = FakeSosApi()..historyError = ApiError(502);
      await expectLater(SosRepository(down).mine(), throwsA(isA<ApiError>()));
    });

    test('finished statuses: completed, cancelled, expired…', () {
      for (final s in ['completed', 'resolved', 'closed', 'cancelled', 'expired', 'missed']) {
        expect(SosRequest.fromJson({'id': 'x', 'status': s}).isFinished, isTrue, reason: s);
      }
      for (final s in ['operator_ringing', 'assigned', 'on_the_way', 'arrived', 'something_new']) {
        expect(SosRequest.fromJson({'id': 'x', 'status': s}).isFinished, isFalse, reason: s);
      }
    });
  });

  group('controller', () {
    test('SOS socket events (direct or inside notification.created) reload the list', () async {
      final api = FakeSosApi()..history = [_ringing];
      final socket = FakeSosSocket();
      final c = ProviderContainer(
        overrides: sosOverrides(api, socket: socket),
        retry: (_, _) => null,
      );
      addTearDown(c.dispose);
      final sub = c.listen(sosHistoryProvider, (_, _) {});
      addTearDown(sub.close);
      expect((await c.read(sosHistoryProvider.future)).single.status, 'operator_ringing');
      expect(api.historyReads, 1);

      api.history = [
        {..._ringing, 'status': 'assigned'},
      ];
      socket.emit({'event': 'sos.status_updated', 'sos_id': 'sos-2'});
      await _until(() => api.historyReads == 2 && c.read(sosHistoryProvider).value!.single.status == 'assigned');
      expect(api.historyReads, 2);
      expect(c.read(sosHistoryProvider).value!.single.status, 'assigned');

      socket.emit({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'sos.operator_call'},
        },
      });
      await _until(() => api.historyReads == 3);
      expect(api.historyReads, 3);

      // Boshqa hodisa — so'rov yo'q.
      socket.emit({'event': 'secure_chat.message_created'});
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(api.historyReads, 3);
    });
  });

  group('screen', () {
    Future<FakeSosApi> open(
      WidgetTester tester, {
      List<Map<String, dynamic>> history = const [_active, _ringing, _done],
      Locale locale = const Locale('uz'),
      double textScale = 1,
    }) async {
      final api = FakeSosApi()..history = [...history];
      await tester.pumpWidget(sosTestApp(api, locale: locale, textScale: textScale));
      await tester.pumpAndSettle();
      return api;
    }

    Finder historyButton() => find.widgetWithIcon(IconButton, AppIcons.history);

    testWidgets('no requests — no "My requests" button in the header', (tester) async {
      _phone(tester);
      await open(tester, history: const []);
      expect(historyButton(), findsNothing);
    });

    testWidgets('the header button shows the unfinished count and opens the list', (tester) async {
      _phone(tester);
      await open(tester);
      expect(historyButton(), findsOneWidget);
      expect(find.descendant(of: historyButton(), matching: find.text('2')), findsOneWidget);
      await tester.tap(historyButton());
      await tester.pumpAndSettle();
      expect(find.text(l.sosHistoryTitle), findsOneWidget);
      expect(find.byType(SosHistoryTile), findsNWidgets(3));
      expect(find.descendant(of: find.byType(SosHistoryTile), matching: find.text(l.sosCatArrest)), findsOneWidget);
      expect(find.textContaining(l.sosStatusOnTheWay), findsOneWidget);
      expect(find.textContaining(l.sosStatusRinging), findsOneWidget);
      expect(find.textContaining(l.sosStatusDone), findsOneWidget);
      expect(find.text(l.sosHistoryLawyer('Dilshod Karimov')), findsOneWidget);
      // Chat — xonasi bor ikkitasida; faqat o'qish — bekor qilish tugmasi yo'q.
      expect(find.text(l.sosOpenChat), findsNWidgets(2));
      expect(find.byType(TextButton), findsNothing);

      await tester.tap(find.text(l.sosOpenChat).first);
      await tester.pumpAndSettle();
      expect(find.text('chat:room-sos-3'), findsOneWidget);
    });

    for (final width in [320.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('the list fits ${width.round()} pt: $lang, text ×$scale', (tester) async {
            _phone(tester, width: width, height: width < 360 ? 640 : 932);
            final parts = lang.split('_');
            final locale = parts.length > 1
                ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1])
                : Locale(lang);
            final t = await AppLocalizations.delegate.load(locale);
            await open(tester, locale: locale, textScale: scale);
            expect(tester.takeException(), isNull);
            await tester.tap(historyButton());
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text(t.sosHistoryTitle), findsOneWidget);
            // Oxirgi qatorgacha suriladi — hech narsa toshib ketmaydi.
            await tester.scrollUntilVisible(
              find.byKey(const ValueKey('sos-history-sos-1')),
              120,
              scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).last,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
