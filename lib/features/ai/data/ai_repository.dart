import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_api.dart';
import 'package:tezkor_himoya_app/features/ai/data/guest_client_id.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_reply.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_thread.dart';

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => AiRepository(AiApi(ref.watch(apiClientProvider)), ref.watch(prefsProvider), ref.watch(secureStoreProvider)),
);

/// AI yordamchi ma'lumotlari: JSON → model, mehmon identifikatori, tokeni va
/// hisoblagichi.
class AiRepository {
  AiRepository(this._api, this._prefs, [this._store]);

  final AiApi _api;
  final Prefs _prefs;

  /// Mehmon tokeni shu yerda (`X-Guest-Token`); null — saqlanmaydi.
  final SecureStore? _store;

  Future<String?> _guestToken(bool guest) async => guest ? await _store?.readGuestAiToken() : null;

  /// Mehmon `clientId` si: qurilmada saqlangan UUID, bo'lmasa yangisi yaratiladi.
  Future<String> guestClientId() async {
    final saved = _prefs.guestAiClientId?.trim() ?? '';
    if (saved.isNotEmpty) return saved;
    final id = newGuestClientId();
    await _prefs.setGuestAiClientId(id);
    return id;
  }

  /// Mehmon shu qurilmada bergan (javob olgan) savollar soni.
  int get guestQuestions => _prefs.guestAiQuestions;

  Future<void> setGuestQuestions(int count) => _prefs.setGuestAiQuestions(count);

  Future<List<AiChat>> chats(String clientId, {required bool guest}) async =>
      AiChat.listFromBody(await _api.listChats(clientId, guest: guest, guestToken: await _guestToken(guest)));

  /// Mehmonda javob sarlavhasidagi `X-Guest-Token` saqlanadi (keyingi
  /// so'rovlar va kirgandan keyingi `claim-guest` uchun).
  Future<AiChat> createChat(String clientId, String title, {required bool guest}) async {
    final r = await _api.createChat(clientId, title, guest: guest, guestToken: await _guestToken(guest));
    final token = r.guestToken?.trim() ?? '';
    if (guest && token.isNotEmpty) await _store?.saveGuestAiToken(token);
    return AiChat.fromJson(r.data);
  }

  Future<AiThread> thread(String clientId, String chatId, {required bool guest}) async =>
      AiThread.fromJson(await _api.chat(clientId, chatId, guest: guest, guestToken: await _guestToken(guest)));

  Future<AiReply> ask(String clientId, String chatId, String content, {required bool guest}) async => AiReply.fromJson(
    await _api.postMessage(clientId, chatId, content, guest: guest, guestToken: await _guestToken(guest)),
  );

  /// Shartnoma fayli: `file_base64` bo'lsa undan, bo'lmasa Bearer bilan
  /// `GET /contracts/{id}/file`. `download_url` hech qachon ishlatilmaydi.
  Future<DownloadedFile> contractFile(AiContract contract) async {
    final inline = _decode(contract);
    if (inline != null) return inline;
    if (contract.id.isEmpty) throw ApiError(404);
    return _api.contractFile(contract.id);
  }

  static DownloadedFile? _decode(AiContract c) {
    final raw = (c.fileBase64 ?? '').replaceAll(RegExp(r'\s'), '');
    if (raw.isEmpty) return null;
    try {
      return DownloadedFile(
        bytes: base64.decode(base64.normalize(raw)),
        fileName: c.displayFileName,
        contentType: c.mimeType,
      );
    } on FormatException {
      return null;
    }
  }
}
