import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chat_state.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chats_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_client_id.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_entry.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_guest_quota_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_pending_drafts.dart';

/// Suhbat argumenti. [draftKey] — har bir yangi (yaratilmagan) chat ekrani
/// uchun alohida holat bo'lishi uchun (aks holda ikki "yangi chat" bitta
/// holatni bo'lishib qoladi); mavjud chat uchun 0.
typedef AiChatArgs = ({String chatId, bool guest, int draftKey});

final aiChatProvider = AsyncNotifierProvider.autoDispose.family<AiChatController, AiChatState, AiChatArgs>(
  AiChatController.new,
);

/// Bitta AI suhbati (`law/components/chat/ChatPage.tsx`).
///
/// - Mavjud chat: `GET /clients/{clientId}/chats/{chatId}`.
/// - Yangi chat birinchi savolda yaratiladi: `POST /clients/{clientId}/chats
///   {title: savolning 48 belgisi}`, keyin `POST .../messages {content}`.
/// - Javob shu so'rov javobida keladi (stream yo'q, 1 daqiqadan oshishi mumkin).
/// - 402 (kirgan foydalanuvchi) → neytral izoh (amalsiz); 429
///   `guest_*_limit_exceeded` (mehmon) → ro'yxatdan o'tish kartasi, taymer yo'q.
/// - Boshqa xatolar: javob o'rniga "Qayta urinish" (web'dagi oflayn javob emas).
/// - Javob kutilayotganda ekrandan chiqilsa ham holat yashaydi: javob
///   tushadi, tarix yangilanadi, chat qayta ochilsa kutish ko'rinadi
///   ([AiPendingDrafts]).
class AiChatController extends AsyncNotifier<AiChatState> {
  AiChatController(this.args);

  final AiChatArgs args;

  bool get _guest => args.guest;

  @override
  Future<AiChatState> build() async {
    if (args.chatId == AiLimits.draftChatId) return const AiChatState();
    final repo = ref.read(aiRepositoryProvider);
    final title = _knownTitle(args.chatId);
    final clientId = await resolveAiClientId(ref, guest: _guest);
    final thread = await repo.thread(clientId, args.chatId, guest: _guest);
    return AiChatState(chatId: args.chatId, title: title, entries: thread.messages.map(AiEntry.fromMessage).toList());
  }

  /// Savol yuboradi (kerak bo'lsa avval chatni yaratadi).
  Future<void> send(String raw) async {
    final content = raw.trim();
    final cur = state.value;
    if (content.isEmpty || cur == null || cur.sending) return;
    final repo = ref.read(aiRepositoryProvider);
    final quota = ref.read(aiGuestQuotaProvider.notifier);
    if (_guest && quota.exhausted) return;
    // Javob 1 daqiqadan oshishi mumkin: shu paytda ekrandan chiqilsa ham
    // holat yashaydi — javob tashlab yuborilmaydi va tarix yangilanadi.
    final alive = ref.keepAlive();
    final drafts = ref.read(aiPendingDraftsProvider);
    String? pendingDraft;

    state = AsyncData(
      cur.copyWith(entries: [...cur.entries, AiEntry.question(content)], sending: true, sendingSince: DateTime.now()),
    );
    try {
      final clientId = await resolveAiClientId(ref, guest: _guest);
      var chatId = cur.chatId;
      if (chatId == null) {
        final title = content.length > AiLimits.titleLength ? content.substring(0, AiLimits.titleLength) : content;
        final chat = await repo.createChat(clientId, title, guest: _guest);
        if (chat.id.isEmpty) throw ApiError(502);
        if (!ref.mounted) return;
        chatId = chat.id;
        final named = chat.title.isNotEmpty ? chat.title : title;
        _touch(
          AiChat(id: chat.id, title: named, lastMessage: content, updatedAt: chat.updatedAt ?? DateTime.now().toUtc()),
        );
        final s = state.value;
        if (s != null) state = AsyncData(s.copyWith(chatId: chat.id, title: named));
      }
      // "Yangi chat" holati: tarixdan shu chat ochilsa, ekran shu holatga ulanadi.
      if (args.chatId == AiLimits.draftChatId) {
        drafts.add(chatId, guest: _guest, draftKey: args.draftKey);
        pendingDraft = chatId;
      }

      final reply = await repo.ask(clientId, chatId, content, guest: _guest);
      if (_guest) {
        await quota.recordAnswer();
        // register_offer — server aytdi: bu mehmonning oxirgi savoli edi.
        if (reply.limitStatus?.registerOffer == true) await quota.exhaust();
      }
      if (!ref.mounted) return;
      _touch(AiChat(id: chatId, title: '', lastMessage: reply.assistant.content, updatedAt: DateTime.now().toUtc()));
      final s = state.value;
      if (s == null) return;
      state = AsyncData(
        s.copyWith(entries: [...s.entries, AiEntry.answer(reply.assistant)], sending: false, clearSendingSince: true),
      );
    } catch (e) {
      final entry = await _failureEntry(e, content, quota);
      if (!ref.mounted) return;
      final s = state.value;
      if (s == null) return;
      state = AsyncData(s.copyWith(entries: [...s.entries, ?entry], sending: false, clearSendingSince: true));
    } finally {
      if (pendingDraft != null) drafts.remove(pendingDraft, guest: _guest, draftKey: args.draftKey);
      alive.close();
    }
  }

  /// Javobsiz qolgan savolni qayta yuboradi.
  Future<void> retryFailure(int index) async {
    final s = state.value;
    if (s == null || s.sending || index < 0 || index >= s.entries.length) return;
    // Mehmon savollari tugagan: send() hech narsa yubormaydi —
    // savol va xato o'chirib yuborilmasin.
    if (_guest && ref.read(aiGuestQuotaProvider.notifier).exhausted) return;
    final failed = s.entries[index];
    if (failed.kind != AiEntryKind.failure) return;
    final entries = [...s.entries]..removeAt(index);
    final q = index - 1;
    if (q >= 0 && entries[q].kind == AiEntryKind.question && entries[q].text == failed.text) {
      entries.removeAt(q);
    }
    state = AsyncData(s.copyWith(entries: entries));
    await send(failed.text);
  }

  /// "lex.uz javob bermayapti" yoki texnik xato javobidan keyin oldingi
  /// savolni qayta so'raydi.
  Future<void> askAgain(int answerIndex) async {
    final s = state.value;
    if (s == null || s.sending) return;
    for (var j = answerIndex - 1; j >= 0 && j < s.entries.length; j--) {
      if (s.entries[j].kind == AiEntryKind.question) {
        await send(s.entries[j].text);
        return;
      }
    }
  }

  /// Shartnoma fayli (base64 yoki Bearer bilan yuklab olingan).
  Future<DownloadedFile> contractFile(AiContract contract) => ref.read(aiRepositoryProvider).contractFile(contract);

  Future<AiEntry?> _failureEntry(Object e, String question, AiGuestQuotaController quota) async {
    if (e is ApiError && e.isAborted) return null;
    if (_guest) {
      final limit = e is ApiError ? e.guestLimit : null;
      if (limit != null) {
        await quota.exhaust();
        return AiEntry.guestLimit(
          limit.code == 'guest_daily_limit_exceeded' ? AiGuestLimitReason.daily : AiGuestLimitReason.total,
        );
      }
      if (_isLegacyGuestLimit(e)) {
        await quota.exhaust();
        return AiEntry.guestLimit(AiGuestLimitReason.generic);
      }
    } else if (e is ApiError && e.status == 402) {
      // Imkoniyat hisobda yoqilmagan (limit) — neytral izoh, hech qayerga yo'naltirilmaydi.
      return AiEntry.unavailable();
    }
    return AiEntry.failure(e, question);
  }

  /// Eski backend: mehmon limiti matnda "limit" yoki 401/402/429 statusi
  /// (`law/lib/http.ts` `isLimitError`).
  static bool _isLegacyGuestLimit(Object e) {
    if (e is! ApiError) return false;
    if (RegExp('limit|лимит', caseSensitive: false).hasMatch(e.message ?? '')) return true;
    return e.status == 401 || e.status == 402 || e.status == 429;
  }

  void _touch(AiChat chat) {
    final p = aiChatsProvider(_guest);
    if (ref.read(p.exists)) ref.read(p.notifier).touch(chat);
  }

  String _knownTitle(String chatId) {
    final p = aiChatsProvider(_guest);
    return ref.read(p.exists) ? ref.read(p.notifier).titleOf(chatId) : '';
  }
}
