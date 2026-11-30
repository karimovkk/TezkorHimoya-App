import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_api.dart';
import 'package:tezkor_himoya_app/core/workspace/client_chat_files.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/ws_chat_files_screen.dart';

import '../../helpers/app_harness.dart';

class _Transcripts extends TranscriptApi {
  _Transcripts() : super(ApiClient(tokens: SecureStore()));

  final requested = <String>[];

  @override
  Future<Transcript> fetchVoice(String roomId, String messageId) async => messageId == 'v1'
      ? const Transcript(status: TranscriptStatus.ready, text: 'Pasportni ertaga olib kelaman')
      : const Transcript();

  @override
  Future<Transcript> requestVoice(String roomId, String messageId, {required String lang}) async {
    requested.add('$messageId:$lang');
    return const Transcript(status: TranscriptStatus.processing);
  }
}

void main() {
  test('server list item (MD 2026-11-26 §2): type, sender, size', () {
    final f = ChatFileItem.fromServer({
      'room_id': 'r9',
      'message_id': 'm9',
      'file_name': 'document.pdf',
      'mime_type': 'application/pdf',
      'size': 24576,
      'download_url': '/secure-chats/r9/messages/m9/file',
      'created_at': '2026-11-26T12:00:00Z',
      'sender_user_id': 'client-1',
      'message_type': 'file',
      'type': 'document',
    }, me: 'lawyer-1')!;
    expect(f.roomId, 'r9');
    expect(f.kind, ChatFileKind.document);
    expect(f.size, 24576);
    expect(f.fromClient, isTrue);
    expect(
      ChatFileItem.fromServer({
        'type': 'voice',
        'download_url': '/x',
        'sender_user_id': 'lawyer-1',
      }, me: 'lawyer-1')!.kind,
      ChatFileKind.voice,
    );
    expect(ChatFileItem.fromServer({'file_name': 'x'}, me: 'a'), isNull);
  });

  test('file messages are read from meta; text messages are skipped; client vs me', () {
    final doc = ChatFileItem.fromMessage('r1', {
      'id': 'm1',
      'sender_id': 'client-1',
      'message_type': 'file',
      'created_at': '2026-11-20T10:00:00Z',
      'meta': {'file_name': 'Pasport.pdf', 'download_url': '/secure-chats/r1/files/m1', 'mime_type': 'application/pdf'},
    }, me: 'lawyer-1')!;
    expect(doc.kind, ChatFileKind.document);
    expect(doc.fromClient, isTrue);
    final voice = ChatFileItem.fromMessage('r1', {
      'id': 'v1',
      'sender_id': 'lawyer-1',
      'message_type': 'voice',
      'meta': {'download_url': '/x/v1.m4a', 'mime_type': 'audio/mp4'},
    }, me: 'lawyer-1')!;
    expect(voice.kind, ChatFileKind.voice);
    expect(voice.fromClient, isFalse);
    expect(ChatFileItem.fromMessage('r1', {'id': 't', 'content': 'salom'}, me: 'x'), isNull);
  });

  testWidgets('filters by type; a voice note shows its text, or "To text" asks for it', (tester) async {
    final transcripts = _Transcripts();
    final files = [
      ChatFileItem(
        roomId: 'r1',
        messageId: 'm1',
        name: 'Pasport.pdf',
        url: '/a',
        kind: ChatFileKind.document,
        fromClient: true,
      ),
      ChatFileItem(roomId: 'r1', messageId: 'p1', name: 'rasm.jpg', url: '/b', kind: ChatFileKind.image),
      ChatFileItem(roomId: 'r1', messageId: 'v1', name: 'v1.m4a', url: '/c', kind: ChatFileKind.voice),
      ChatFileItem(roomId: 'r1', messageId: 'v2', name: 'v2.m4a', url: '/d', kind: ChatFileKind.voice),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clientChatFilesProvider('c1').overrideWith((ref) async => files),
          transcriptApiProvider.overrideWithValue(transcripts),
        ],
        child: appHarness(const WsChatFilesScreen(clientId: 'c1', title: 'Karimova Dilfuza · TH-1')),
      ),
    );
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(WsChatFilesScreen)));
    expect(find.text('Pasport.pdf'), findsOneWidget);
    expect(find.text('Pasportni ertaga olib kelaman'), findsOneWidget);
    await tester.tap(find.text(l.workspaceChatDocs));
    await tester.pumpAndSettle();
    expect(find.text('rasm.jpg'), findsNothing);
    expect(find.text('Pasport.pdf'), findsOneWidget);
    final voices = find.descendant(
      of: find.byKey(const ValueKey('ws-chat-files-filter')),
      matching: find.text(l.workspaceChatVoicesTab),
    );
    await tester.ensureVisible(voices);
    await tester.pumpAndSettle();
    await tester.tap(voices);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ws-chat-voice-text-v2')));
    await tester.pump();
    expect(transcripts.requested, ['v2:uz']);
    expect(find.text(l.workspaceChatTranscribing), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
