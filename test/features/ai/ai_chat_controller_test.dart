import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chat_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chats_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_entry.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_guest_quota_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_pending_drafts.dart';

import 'ai_test_app.dart';

ProviderContainer _container(FakeAiRepository repo) => ProviderContainer.test(
  retry: (_, _) => null,
  overrides: [aiRepositoryProvider.overrideWithValue(repo), sessionProvider.overrideWith(SignedInClient.new)],
);

/// Soxta ma'lumotlar darhol javob beradi: bir necha mikrovazifa kifoya.
Future<void> _flush() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('a guest out of free questions: retryFailure keeps the failed question and sends nothing', () async {
    final repo = FakeAiRepository(used: 1, error: ApiError.network());
    final c = _container(repo);
    const args = (chatId: AiLimits.draftChatId, guest: true, draftKey: 1);
    final provider = aiChatProvider(args);
    c.listen(provider, (_, _) {});
    await c.read(provider.future);
    final chat = c.read(provider.notifier);

    await chat.send('Birinchi'); // tarmoq xatosi
    await chat.send('Ikkinchi'); // javob — mehmonning oxirgi savoli
    expect(c.read(aiGuestQuotaProvider), AiLimits.guestQuestions);
    List<AiEntryKind> kinds() => c.read(provider).value!.entries.map((e) => e.kind).toList();
    final before = kinds();
    expect(before, [AiEntryKind.question, AiEntryKind.failure, AiEntryKind.question, AiEntryKind.answer]);

    await chat.retryFailure(1);
    expect(kinds(), before);
    expect(repo.asked, hasLength(2));
  });

  test(
    'a pending answer outlives the screen: it reaches the history, the new chat is found by its id meanwhile',
    () async {
      final repo = FakeAiRepository(hold: Completer<void>());
      final c = _container(repo);
      // Chatlar tarixi ochiq (suhbat ekrani uning ustida).
      c.listen(aiChatsProvider(false), (_, _) {});
      await c.read(aiChatsProvider(false).future);
      const args = (chatId: AiLimits.draftChatId, guest: false, draftKey: 7);
      final provider = aiChatProvider(args);
      final screen = c.listen(provider, (_, _) {});
      await c.read(provider.future);

      final sending = c.read(provider.notifier).send('Savol');
      await _flush();
      expect(repo.asked, ['user-1|chat-1|Savol']);
      final drafts = c.read(aiPendingDraftsProvider);
      expect(drafts.draftKeyOf('chat-1', guest: false), 7);
      expect(drafts.draftKeyOf('chat-1', guest: true), isNull);

      // Foydalanuvchi javobni kutmasdan chiqib ketdi.
      screen.close();
      await c.pump();
      expect(c.read(provider.exists), isTrue);

      repo.hold!.complete();
      await sending;
      final row = c.read(aiChatsProvider(false)).value!.single;
      expect(row.id, 'chat-1');
      expect(row.lastMessage, contains('Javob Savol uchun.'));
      expect(drafts.draftKeyOf('chat-1', guest: false), isNull);
      // Endi hech kim kutmaydi — holat bo'shatiladi.
      await c.pump();
      expect(c.read(provider.exists), isFalse);
    },
  );
}
