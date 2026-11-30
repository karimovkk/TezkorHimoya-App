import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/ai/data/file_types.dart';
import 'package:tezkor_himoya_app/features/ai/data/guest_client_id.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chat_group.dart';

void main() {
  test('newGuestClientId is a v4 UUID', () {
    final id = newGuestClientId(Random(1));
    expect(
      RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(id),
      isTrue,
    );
    expect(newGuestClientId(), isNot(newGuestClientId()));
  });

  test('mime helpers', () {
    expect(mimeFromName('a.PDF'), 'application/pdf');
    expect(mimeFromName('a.bin'), 'application/octet-stream');
    expect(extFromMime('application/vnd.openxmlformats-officedocument.wordprocessingml.document'), 'docx');
    expect(extFromMime('image/png'), '');
  });

  test('aiChatGroupOf', () {
    final now = DateTime(2026, 11, 13, 12);
    expect(aiChatGroupOf(DateTime(2026, 11, 13, 8), now), AiChatGroup.today);
    expect(aiChatGroupOf(DateTime(2026, 11, 12, 23), now), AiChatGroup.yesterday);
    expect(aiChatGroupOf(DateTime(2026, 11, 9), now), AiChatGroup.week);
    expect(aiChatGroupOf(DateTime(2026, 10, 1), now), AiChatGroup.older);
    expect(aiChatGroupOf(null, now), AiChatGroup.older);
  });
}
