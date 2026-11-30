import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/chat/data/models/secure_file_preview.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_reply.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_sender.dart';

void main() {
  group('SecureMessage.fromJson', () {
    test('reads a file message with sender, reply and preview', () {
      final m = SecureMessage.fromJson({
        'id': 'm-10',
        'sender_user_id': 'u-adv',
        'sender': {'id': 'u-adv', 'lexgo_id': 'LG-0042', 'role': 'advokat', 'name': 'Dilnoza Rahimova'},
        'message_type': 'file',
        'content': 'xom matn',
        'filtered_content': 'Shartnoma loyihasi',
        'is_blocked': false,
        'block_reason': null,
        'created_at': '2026-11-12T10:05:00',
        'reply_to_message_id': null,
        'reply_to': {
          'id': 'm-9',
          'sender': {'id': 'u-client', 'name': 'Aziz Karimov', 'role': 'client'},
          'message_type': 'text',
          'filtered_content': 'Loyihani yuboring',
          'is_blocked': false,
        },
        'meta': {
          'file_name': 'shartnoma.pdf',
          'download_url': '/secure-chats/r1/messages/m-10/file',
          'mime_type': 'application/pdf',
          'size': 52344,
          'reply_to_message_id': 'm-9',
          'preview': {
            'kind': 'pdf',
            'inline_url': '/secure-chats/r1/messages/m-10/file?disposition=inline',
            'supported': true,
            'viewer': 'browser_inline',
            'open_mode': 'modal_preview',
          },
        },
      });
      expect(m.id, 'm-10');
      expect(m.senderId, 'u-adv');
      expect(m.sender!.lexgoId, 'LG-0042');
      expect(m.sender!.role, 'advokat');
      expect(m.content, 'Shartnoma loyihasi');
      expect(m.isBlocked, isFalse);
      expect(m.blockReason, '');
      expect(m.createdAt, DateTime.utc(2026, 11, 12, 10, 5));
      expect(m.messageType, 'file');
      expect(m.replyToId, 'm-9');
      expect(m.replyTo!.id, 'm-9');
      expect(m.replyTo!.sender!.name, 'Aziz Karimov');
      expect(m.replyTo!.content, 'Loyihani yuboring');
      final f = m.file!;
      expect(f.fileName, 'shartnoma.pdf');
      expect(f.mimeType, 'application/pdf');
      expect(f.size, 52344);
      expect(f.downloadUrl, '/secure-chats/r1/messages/m-10/file');
      expect(f.inlineUrl, '/secure-chats/r1/messages/m-10/file?disposition=inline');
      expect(f.isImage, isFalse);
      expect(f.preview!.kind, 'pdf');
      expect(f.preview!.supported, isTrue);
      expect(m.meta['size'], 52344);
    });

    test('falls back to sender_id, content and derives the preview', () {
      final m = SecureMessage.fromJson({
        'id': 'm-11',
        'sender_id': 'u1',
        'message_type': 'file',
        'content': 'IMG_0001.HEIC',
        'is_blocked': true,
        'block_reason': 'Kontakt ma\'lumoti aniqlandi',
        'createdAt': '2026-11-12T11:00:00Z',
        'meta': {
          'file_name': 'IMG_0001.HEIC',
          'download_url': '/secure-chats/r1/messages/m-11/file',
          'mime_type': 'application/octet-stream',
          'size': '1048576',
        },
      });
      expect(m.senderId, 'u1');
      expect(m.content, 'IMG_0001.HEIC');
      expect(m.isBlocked, isTrue);
      expect(m.blockReason, "Kontakt ma'lumoti aniqlandi");
      expect(m.createdAt, DateTime.utc(2026, 11, 12, 11));
      final f = m.file!;
      expect(f.size, 1048576);
      // Umumiy MIME — kengaytma bo'yicha rasm.
      expect(f.isImage, isTrue);
      expect(f.preview!.kind, 'image');
      expect(f.inlineUrl, '/secure-chats/r1/messages/m-11/file?disposition=inline');
      expect(f.preview!.viewer, 'browser_inline');
      expect(f.preview!.openMode, 'modal_preview');
    });

    test('plain text: no file, reply id from meta, empty filtered_content kept', () {
      final m = SecureMessage.fromJson({
        'id': 'm-12',
        'sender_user_id': 'u2',
        'filtered_content': '',
        'content': 'mening raqamim +998901234567',
        'meta': {'reply_to_message_id': 'm-1'},
      });
      expect(m.messageType, 'text');
      expect(m.file, isNull);
      expect(m.replyToId, 'm-1');
      expect(m.replyTo, isNull);
      expect(m.content, '');
    });

    test('voice note and download-only file', () {
      final voice = SecureMessage.fromJson({
        'id': 'v1',
        'message_type': 'voice',
        'meta': {'file_name': 'voice-1730000000000.m4a', 'download_url': '/x', 'mime_type': 'audio/mp4'},
      });
      expect(voice.messageType, 'voice');
      expect(voice.file!.preview!.kind, 'audio');
      final zip = SecureMessage.fromJson({
        'id': 'z1',
        'message_type': 'file',
        'meta': {
          'file_name': 'arxiv.zip',
          'download_url': '/y?a=1',
          'preview': {'supported': false},
        },
      });
      expect(zip.file!.preview!.kind, 'download_only');
      expect(zip.file!.preview!.supported, isFalse);
      expect(zip.file!.preview!.viewer, 'download');
      expect(zip.file!.inlineUrl, '/y?a=1&disposition=inline');
    });
  });

  test('SecureFilePreview helpers', () {
    expect(SecureFilePreview.previewKindFrom('image/png', 'x'), 'image');
    expect(SecureFilePreview.previewKindFrom('', 'hisobot.XLSX'), 'office_spreadsheet');
    expect(SecureFilePreview.previewKindFrom('application/vnd.openxmlformats-officedocument.wordprocessingml.document', ''),
        'office_document');
    expect(SecureFilePreview.inlineDisposition(''), '');
    expect(SecureFilePreview.inlineDisposition('/f?disposition=attachment'), '/f?disposition=attachment');
  });

  test('SecureSender and SecureReply', () {
    expect(SecureSender.fromJsonOrNull({'id': '', 'name': ''}), isNull);
    expect(SecureSender.fromJsonOrNull('x'), isNull);
    final reply = SecureReply.fromJson({'id': 'm1', 'content': 'Salom', 'is_blocked': 1});
    expect(reply.messageType, 'text');
    expect(reply.content, 'Salom');
    expect(reply.isBlocked, isTrue);
    expect(reply.sender, isNull);
  });
}
