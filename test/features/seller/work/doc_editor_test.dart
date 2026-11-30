import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_editor_panel.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

const _record = '/lawyers/me/document-requests/lr-1';

Map<String, dynamic> _claimed() => {
  'id': 'lr-1',
  'status': 'claimed',
  'meeting_url': '$_record/meeting',
  'client': {'name': 'Olimova S.'},
};

/// Muharrir sessiyasi ([editor] — `GET …/editor` javobi), qoralama va yakunlash.
FakeWorkApi _editorApi(Map<String, dynamic> editor, {WorkRoute? draft}) => FakeWorkApi({
  'GET $_record/editor': (_, _) => editor,
  'PUT $_record/editor/draft': draft ?? (_, _) => const <String, dynamic>{},
  'POST $_record/editor/finalize': (_, _) => {
    'request': {'status': 'file_ready'},
    'lawyer_request': {'status': 'completed'},
  },
  'GET $_record': (_, _) => _claimed(),
});

Future<AppLocalizations> _pumpPanel(WidgetTester tester, FakeWorkApi api) async {
  await tester.binding.setSurfaceSize(const Size(400, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    appHarness(
      Scaffold(
        body: ListView(children: const [DocEditorPanel(recordId: 'lr-1')]),
      ),
      overrides: workOverrides(api),
    ),
  );
  await tester.pumpAndSettle();
  return AppLocalizations.of(tester.element(find.byType(DocEditorPanel)));
}

/// "Muharrirdagi hujjatni yuborish" → tasdiq pastki oynada (Material dialog emas) → "Ha, yuborish".
Future<void> _sendToClient(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(find.widgetWithText(OutlinedButton, l.sellerWorkV3DocEditorSend));
  await tester.pumpAndSettle();
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.byType(BottomSheet), findsOneWidget);
  expect(find.text(l.sellerWorkDocFinalizeConfirmText), findsOneWidget);
  await tester.tap(find.text(l.sellerWorkDocFinalizeConfirmYes));
  await tester.pumpAndSettle();
}

void main() {
  group('DocEditorPanel', () {
    testWidgets('muharrir ulanmagan: saqlanmagan qoralama yuborishdan oldin saqlanadi', (tester) async {
      final api = _editorApi(const {});
      final l = await _pumpPanel(tester, api);
      expect(find.text(l.sellerWorkV3DocEditorDraftText), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, l.sellerWorkV3Draft), 'Ijara shartnomasi matni');
      await _sendToClient(tester, l);

      final draft = 'PUT $_record/editor/draft';
      final finalize = 'POST $_record/editor/finalize';
      expect(api.calls.indexOf(draft), greaterThanOrEqualTo(0));
      expect(api.calls.indexOf(draft), lessThan(api.calls.indexOf(finalize)));
      expect(api.bodies[draft], {'content_text': 'Ijara shartnomasi matni'});
    });

    testWidgets('qoralama saqlanmasa hujjat yuborilmaydi', (tester) async {
      final api = _editorApi(
        const {},
        draft: (_, _) => throw ApiError.fromResponse(422, {
          'detail': [
            {
              'loc': ['body', 'content_text'],
              'msg': 'Matn juda uzun',
            },
          ],
        }),
      );
      final l = await _pumpPanel(tester, api);
      await tester.enterText(find.widgetWithText(TextField, l.sellerWorkV3Draft), 'Matn');
      await _sendToClient(tester, l);

      expect(api.count('POST $_record/editor/finalize'), 0);
      expect(find.text('Matn juda uzun'), findsOneWidget);
    });

    testWidgets('2026-11-23: saqlangan qoralama (draft) qayta ochilganda maydonda, vaqti bilan', (tester) async {
      final api = _editorApi({
        'record_id': 'lr-1',
        'session_id': 's-1',
        'draft': {
          'content_html': '<p>Eski</p>',
          'content_text': 'Ijara shartnomasi qoralamasi',
          'document_json': {'type': 'doc'},
          'saved_at': DateTime.now().toUtc().toIso8601String(),
        },
        'last_saved_at': DateTime.now().toUtc().toIso8601String(),
      });
      final l = await _pumpPanel(tester, api);
      final field = tester.widget<TextField>(find.widgetWithText(TextField, l.sellerWorkV3Draft));
      expect(field.controller?.text, 'Ijara shartnomasi qoralamasi');
      expect(find.textContaining(l.sellerWorkDocDraftSavedAt('').trim()), findsOneWidget);

      // Tiklangan qoralama o'zgarmagan: yuborishdan oldin qayta saqlanmaydi.
      await _sendToClient(tester, l);
      expect(api.calls, isNot(contains('PUT $_record/editor/draft')));
      expect(api.calls, contains('POST $_record/editor/finalize'));
    });

    testWidgets('2026-11-23: faqat HTML qoralama bo\'lsa — oddiy matn bo\'lib tiklanadi', (tester) async {
      final api = _editorApi({
        'record_id': 'lr-1',
        'draft': {'content_html': '<h1>Shartnoma</h1><p>1. Taraflar &amp; maqsad</p><p>2. Muddat<br>30 kun</p>'},
      });
      final l = await _pumpPanel(tester, api);
      final field = tester.widget<TextField>(find.widgetWithText(TextField, l.sellerWorkV3Draft));
      expect(field.controller?.text, 'Shartnoma\n1. Taraflar & maqsad\n2. Muddat\n30 kun');
    });

    testWidgets('OnlyOffice ulangan: qoralama maydoni va "ulanmagan" yozuvi yo\'q', (tester) async {
      final api = _editorApi(const {
        'onlyoffice': {'configured': true},
      });
      final l = await _pumpPanel(tester, api);
      expect(find.text(l.sellerWorkV3DocEditorWebText), findsOneWidget);
      expect(find.text(l.sellerWorkV3DocEditorDraftText), findsNothing);
      expect(find.text(l.sellerWorkV3Draft), findsNothing);
      expect(find.text(l.sellerWorkDocSaveDraft), findsNothing);

      await _sendToClient(tester, l);
      expect(api.count('PUT $_record/editor/draft'), 0);
      expect(api.count('POST $_record/editor/finalize'), 1);
    });
  });

  test('uchrashuv: ochig\'iga qayta qo\'shiladi, tugagach yangisi boshlanadi', () async {
    var ended = false;
    final api = FakeWorkApi({
      'GET $_record': (_, _) => _claimed(),
      'POST $_record/meeting': (_, _) => {
        'id': 'call-1',
        'room_id': 'room-1',
        'livekit_url': 'https://lk.example',
        'livekit_token': 'host',
        'livekit_room': 'doc-room',
      },
      'POST /secure-chats/room-1/calls/call-1/join': (_, _) => ended
          ? throw ApiError(409, message: 'Meeting status: ended')
          : {'livekit_url': 'https://lk.example', 'livekit_token': 'again', 'livekit_room': 'doc-room'},
    });
    final c = workContainer(api);
    c.listen(docRecordProvider('lr-1'), (_, _) {});
    await c.read(docRecordProvider('lr-1').future);
    final n = c.read(docRecordProvider('lr-1').notifier);

    final first = (await n.openMeeting(title: 'Uchrashuv'))!;
    expect(first.token, 'host');
    expect(first.isCaller, isTrue);

    final again = (await n.openMeeting(title: 'Uchrashuv'))!;
    expect(again.token, 'again');
    expect(again.sessionId, 'call-1');
    expect(again.roomId, 'room-1');
    expect(again.url, 'wss://lk.example');
    expect(again.isVideo, isTrue);
    expect(api.count('POST $_record/meeting'), 1, reason: 'ikkinchi uchrashuv va taklif yo\'q');

    ended = true;
    final next = (await n.openMeeting(title: 'Uchrashuv'))!;
    expect(next.token, 'host');
    expect(api.count('POST $_record/meeting'), 2);
  });
}
