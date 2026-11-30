import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_route.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_text.dart';

// `transcription.ready` / `transcription.failed` (backend STT 2026-11-23, §5):
// qo'ng'iroq yozuvi — o'sha chat va ustida qo'ng'iroq matni (`?transcript=`),
// fayl — "Fayllar" (`?file=`); sarlavha va matn ilova tilida, matnning o'zi
// bildirishnomada yo'q.

NotificationItem _item(String event, Map<String, dynamic> data, {String title = '', String body = ''}) =>
    NotificationItem.fromJson({
      'id': 'n1',
      'kind': 'in_app',
      'title': title,
      'body': body,
      'data': {'event': event, ...data},
    });

const _open = RolePolicyState.off();

String? _seller(NotificationItem n, {bool chat = true}) =>
    notificationRouteFor(n, isSeller: true, chatAllowed: chat, policy: _open);

String? _client(NotificationItem n) => notificationRouteFor(n, isSeller: false, chatAllowed: true, policy: _open);

void main() {
  const call = {'source_type': 'call_recording', 'call_id': 'c 1', 'room_id': 'r1', 'job_id': 'j2'};
  const file = {'source_type': 'workspace_file', 'file_id': 'f/1', 'job_id': 'j1'};

  test('call recording → the chat with the call transcript on top', () {
    for (final event in ['transcription.ready', 'transcription.failed']) {
      expect(_seller(_item(event, call)), '${Routes.sellerChat('r1')}?transcript=c+1', reason: event);
    }
    expect(_seller(_item('transcription.ready', call), chat: false), isNull, reason: 'chat yopiq');
    expect(_seller(_item('transcription.ready', {...call, 'room_id': ''})), isNull);
    expect(_client(_item('transcription.ready', call)), isNull, reason: 'mijozga — yo\'q');
  });

  test('workspace file → Files with the file', () {
    expect(_seller(_item('transcription.ready', file)), '${Routes.sellerFiles}?file=f%2F1');
    expect(_seller(_item('transcription.failed', {'source_type': 'workspace_file'})), Routes.sellerFiles);
    expect(_seller(_item('transcription.ready', {'source_type': 'mystery'})), isNull);
  });

  test('titles and bodies in the app language (the server title is Uzbek only)', () {
    final uz = lookupAppLocalizations(const Locale('uz'));
    final ru = lookupAppLocalizations(const Locale('ru'));
    final en = lookupAppLocalizations(const Locale('en'));
    final callReady = _item('transcription.ready', call, title: "Qo'ng'iroq matni tayyor");
    expect(notificationText(uz, callReady).title, "Qo'ng'iroq matni tayyor");
    expect(notificationText(ru, callReady).title, 'Текст звонка готов');
    expect(notificationText(en, callReady).body, en.notificationsEvTranscriptionCallReadyBody);
    final fileReady = _item('transcription.ready', file, title: 'Fayl matni tayyor');
    expect(notificationText(uz, fileReady).title, 'Fayl matni tayyor');
    expect(notificationText(ru, fileReady).title, 'Текст файла готов');
    final failed = _item('transcription.failed', call);
    expect(notificationText(uz, failed).title, uz.notificationsEvTranscriptionCallFailedTitle);
    expect(notificationText(uz, failed).body, uz.notificationsEvTranscriptionFailedBody);
    expect(
      notificationText(en, _item('transcription.failed', file)).title,
      en.notificationsEvTranscriptionFileFailedTitle,
    );
  });
}
