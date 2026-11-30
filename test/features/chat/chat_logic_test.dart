import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_file.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_text.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_timeline.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_upload_rules.dart';
import 'package:tezkor_himoya_app/features/chat/logic/upload_problem.dart';

MessageEntry pending(String key, String content, {int order = 0, String type = 'text', String file = ''}) => MessageEntry(
      key: key,
      order: order,
      state: ChatSendState.pending,
      message: SecureMessage(
        id: key,
        senderId: 'me',
        content: content,
        messageType: type,
        createdAt: DateTime.utc(2026, 11, 12, 10, order),
        file: file.isEmpty ? null : SecureFile.local(fileName: file, size: 10),
      ),
    );

void main() {
  group('pendingIndexFor', () {
    final entries = <ChatEntry>[
      pending('tmp-1', 'Birinchi', order: 1),
      pending('tmp-2', 'Ikkinchi', order: 2),
      pending('tmp-3', '', order: 3, type: 'file', file: 'a.pdf'),
    ];

    test('prefers the bubble with the same text, else the first of the type', () {
      expect(pendingIndexFor(entries, const SecureMessage(id: 'm', senderId: 'me', content: 'Ikkinchi')), 1);
      expect(pendingIndexFor(entries, const SecureMessage(id: 'm', senderId: 'me', content: 'filtrlangan')), 0);
      expect(
        pendingIndexFor(entries, const SecureMessage(id: 'm', senderId: 'me', content: 'filtrlangan'), exactOnly: true),
        -1,
      );
    });

    test('files match by type and name', () {
      final echo = SecureMessage(
        id: 'm',
        senderId: 'me',
        content: '',
        messageType: 'file',
        file: const SecureFile.local(fileName: 'a.pdf', size: 10),
      );
      expect(pendingIndexFor(entries, echo), 2);
    });
  });

  test('sortEntries orders by time then insertion and hides legacy reactions', () {
    final a = MessageEntry(
      key: 'a',
      order: 2,
      message: SecureMessage(id: 'a', senderId: 'x', content: 'A', createdAt: DateTime.utc(2026, 1, 1, 10)),
    );
    final b = MessageEntry(
      key: 'b',
      order: 1,
      message: SecureMessage(id: 'b', senderId: 'x', content: 'B', createdAt: DateTime.utc(2026, 1, 1, 10)),
    );
    final c = MessageEntry(
      key: 'c',
      order: 0,
      message: SecureMessage(id: 'c', senderId: 'x', content: 'C', createdAt: DateTime.utc(2026, 1, 1, 9)),
    );
    final r = MessageEntry(
      key: 'r',
      order: 3,
      message: SecureMessage(id: 'r', senderId: 'x', content: '👍', messageType: 'reaction', createdAt: DateTime.utc(2026)),
    );
    final line = CallLineEntry(key: 'call', at: DateTime.utc(2026, 1, 1, 9, 30), order: 4, kind: CallLineKind.started, video: true);
    expect(sortEntries([a, b, c, r, line]).map((e) => e.key), ['c', 'call', 'b', 'a']);
  });

  group('chat text helpers', () {
    test('machine file names', () {
      expect(isMachineFileName('96B3381C-1A2B-4C5D-8E9F-0123456789AB.heic'), isTrue);
      expect(isMachineFileName('voice-1730000000000.m4a'), isTrue);
      expect(isMachineFileName('1730000000000.jpg'), isTrue);
      expect(isMachineFileName('.pdf'), isTrue);
      expect(isMachineFileName('Ijara_shartnomasi.pdf'), isFalse);
    });

    test('bubble body skips voice notes and repeated file names', () {
      const voice = SecureMessage(id: 'v', senderId: 'x', content: 'voice.m4a', messageType: 'voice');
      expect(bodyTextOf(voice), '');
      const named = SecureMessage(
        id: 'f',
        senderId: 'x',
        content: 'a.pdf',
        messageType: 'file',
        file: SecureFile.local(fileName: 'a.pdf', size: 1),
      );
      expect(bodyTextOf(named), '');
      expect(bodyTextOf(const SecureMessage(id: 't', senderId: 'x', content: 'Salom')), 'Salom');
    });

    test('call links and file sizes', () {
      expect(hasCallLink('Qo‘shiling: https://us02web.zoom.us/j/123'), isTrue);
      expect(hasCallLink('/secure-chats/r1/join'), isTrue);
      expect(hasCallLink('Salom'), isFalse);
      expect(formatFileSize(0), '');
      expect(formatFileSize(512), '512 B');
      expect(formatFileSize(52344), '51 KB');
      expect(formatFileSize(5 * 1024 * 1024), '5.0 MB');
    });
  });

  group('upload rules', () {
    test('extension and size are checked before sending', () {
      expect(uploadProblem('ariza.pdf', 1024), isNull);
      expect(uploadProblem('rasm.GIF', 10)!.kind, UploadProblemKind.type);
      expect(uploadProblem('noext', 10)!.kind, UploadProblemKind.type);
      final big = uploadProblem('scan.pdf', 51 * 1024 * 1024)!;
      expect(big.kind, UploadProblemKind.size);
      expect(big.mb, 50);
      expect(uploadProblem('video.MOV', 150 * 1024 * 1024), isNull);
      expect(uploadProblem('video.webm', 60 * 1024 * 1024)!.mb, 50);
    });

    test('server refusals', () {
      expect(uploadRefusal(ApiError(415), 'a.exe')!.kind, UploadProblemKind.type);
      expect(uploadRefusal(ApiError(422), 'a.zip')!.kind, UploadProblemKind.broken);
      final quota = uploadRefusal(
        ApiError.fromResponse(413, {
          'detail': {'quota_bytes': 1073741824, 'used_bytes': 1073000000},
        }),
        'a.pdf',
      )!;
      expect(quota.kind, UploadProblemKind.quota);
      expect(quota.quotaBytes, 1073741824);
      expect(quota.usedBytes, 1073000000);
      final size = uploadRefusal(ApiError(413), 'clip.mp4')!;
      expect(size.kind, UploadProblemKind.size);
      expect(size.mb, 200);
      final blocked = ApiError.fromResponse(422, {
        'detail': {'code': 'platform_contact_blocked', 'message': 'Kontakt', 'filtered_preview': '•••'},
      });
      expect(uploadRefusal(blocked, 'a.pdf'), isNull);
      expect(uploadRefusal(ApiError(500), 'a.pdf'), isNull);
      expect(uploadRefusal('not an api error', 'a.pdf'), isNull);
    });
  });
}
