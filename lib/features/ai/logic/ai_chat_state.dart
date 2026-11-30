import 'package:tezkor_himoya_app/features/ai/logic/ai_entry.dart';

/// AI suhbat ekrani holati. Mehmon limiti alohida — `aiGuestQuotaProvider`.
class AiChatState {
  const AiChatState({
    this.chatId,
    this.title = '',
    this.entries = const [],
    this.sending = false,
    this.sendingSince,
  });

  /// null — chat hali yaratilmagan (birinchi savolda yaratiladi).
  final String? chatId;

  /// '' — noma'lum (ekranda umumiy sarlavha).
  final String title;
  final List<AiEntry> entries;

  /// Javob kutilmoqda (javob 1 daqiqadan oshishi mumkin).
  final bool sending;
  final DateTime? sendingSince;

  bool get isDraft => chatId == null;

  AiChatState copyWith({
    String? chatId,
    String? title,
    List<AiEntry>? entries,
    bool? sending,
    DateTime? sendingSince,
    bool clearSendingSince = false,
  }) =>
      AiChatState(
        chatId: chatId ?? this.chatId,
        title: title ?? this.title,
        entries: entries ?? this.entries,
        sending: sending ?? this.sending,
        sendingSince: clearSendingSince ? null : (sendingSince ?? this.sendingSince),
      );
}
