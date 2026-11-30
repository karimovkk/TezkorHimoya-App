import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/ai/pro_ai_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import '../data/chat_repository.dart';

/// Yozish maydoni ustidagi TH AI javob variantlari holati (MD 2026-11-26 §4).
class ChatAiSuggestions {
  const ChatAiSuggestions({
    this.open = false,
    this.loading = false,
    this.items = const [],
    this.error,
    this.messageId = '',
  });

  static const closed = ChatAiSuggestions();

  final bool open;
  final bool loading;
  final List<String> items;
  final ProAiError? error;

  /// Qaysi xabarga javob ('' — butun suhbat bo'yicha); qayta urinishda o'sha xabar saqlanadi.
  final String messageId;
}

/// Faqat foydalanuvchi so'raganda (menyu bandi) bir marta so'raladi — yozilayotganda emas; xonadan chiqilsa
/// (autoDispose) javob tashlanadi. Variantlar faqat qoralama: tanlangani yozish maydoniga tushadi.
final chatAiSuggestionsProvider = NotifierProvider.autoDispose
    .family<ChatAiSuggestionsController, ChatAiSuggestions, String>(ChatAiSuggestionsController.new);

class ChatAiSuggestionsController extends Notifier<ChatAiSuggestions> {
  ChatAiSuggestionsController(this.roomId);

  final String roomId;
  int _gen = 0;

  @override
  ChatAiSuggestions build() => ChatAiSuggestions.closed;

  Future<void> request({String messageId = ''}) async {
    final gen = ++_gen;
    state = ChatAiSuggestions(open: true, loading: true, messageId: messageId);
    String locale;
    try {
      locale = ref.read(appLanguageProvider).aiLocale;
    } catch (_) {
      locale = 'uz'; // til sozlamasi o'qilmadi (ombor ulanmagan muhit)
    }
    try {
      final items = await ref.read(chatRepositoryProvider).aiSuggestions(roomId, messageId: messageId, locale: locale);
      if (!ref.mounted || gen != _gen) return;
      state = items.isEmpty
          ? ChatAiSuggestions(open: true, error: ProAiError.failed, messageId: messageId)
          : ChatAiSuggestions(open: true, items: items.take(3).toList(), messageId: messageId);
    } catch (e) {
      if (!ref.mounted || gen != _gen) return;
      state = ChatAiSuggestions(open: true, error: ProAiError.of(e), messageId: messageId);
    }
  }

  Future<void> retry() => request(messageId: state.messageId);

  /// Yopildi yoki variant tanlandi: kelayotgan javob ham tashlanadi.
  void close() {
    _gen++;
    state = ChatAiSuggestions.closed;
  }
}
