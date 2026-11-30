// Chatdagi rasm — Telegram'dagidek (2026-11-28, egasi): rasm pufakchani chetigacha to'ldiradi (ichki bo'shliqsiz),
// nom va "yuklab olish" qatori yo'q, izohsiz rasmda vaqt rasm ustida; izohli rasmda izoh va vaqt rasm ostida;
// yuborilayotganda rasm o'rtasida aylana.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/picked_chat_file.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_attachment_view.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';

import '../../helpers/app_harness.dart';

/// 1×1 shaffof PNG.
const _png = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
];

void main() {
  late Directory dir;
  setUpAll(() => dir = Directory.systemTemp.createTempSync('chat_photo'));
  tearDownAll(() => dir.deleteSync(recursive: true));

  MessageEntry photo({String caption = '', ChatSendState state = ChatSendState.pending}) {
    final f = File('${dir.path}/IMG_20261128_0301.jpg')..writeAsBytesSync(_png);
    return MessageEntry(
      key: 'p1',
      order: 0,
      state: state,
      localFile: PickedChatFile(path: f.path, name: 'IMG_20261128_0301.jpg', size: f.lengthSync()),
      message: SecureMessage.fromJson({
        'id': 'p1',
        'sender_user_id': 'me',
        'message_type': 'file',
        'content': caption,
        'created_at': '2026-11-28T03:01:00Z',
        'meta': {'file_name': 'IMG_20261128_0301.jpg', 'size': f.lengthSync(), 'mime_type': 'image/jpeg'},
      }),
    );
  }

  Future<void> pump(WidgetTester tester, MessageEntry entry) async {
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: ChatMessageBubble(roomId: 'r1', entry: entry, mine: true),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('photo without a caption: edge to edge, no file-name row, the time sits on the picture', (tester) async {
    await pump(tester, photo());
    final view = find.byType(ChatAttachmentView);
    expect(tester.widget<ChatAttachmentView>(view).bare, isTrue);
    expect(find.text('IMG_20261128_0301.jpg'), findsNothing, reason: 'no camera file name under the picture');
    // Pufakcha ichida bo'shliq yo'q: rasm chegarasi — pufakcha chegarasi.
    final bubble = tester.getRect(find.ancestor(of: view, matching: find.byType(Container)).first);
    final picture = tester.getRect(view);
    expect(picture.left, moreOrLessEquals(bubble.left, epsilon: 0.5));
    expect(picture.top, moreOrLessEquals(bubble.top, epsilon: 0.5));
    // Vaqt rasm ichida (pastki o'ng burchak).
    final time = tester.getRect(find.textContaining(':').last);
    expect(picture.contains(time.center), isTrue);
    // Yuborilmoqda — o'rtada aylana.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('photo with a caption: the caption and the time below the picture', (tester) async {
    await pump(tester, photo(caption: 'Shartnoma birinchi sahifasi', state: ChatSendState.sent));
    final picture = tester.getRect(find.byType(ChatAttachmentView));
    final caption = tester.getRect(find.text('Shartnoma birinchi sahifasi'));
    expect(caption.top, greaterThanOrEqualTo(picture.bottom));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
