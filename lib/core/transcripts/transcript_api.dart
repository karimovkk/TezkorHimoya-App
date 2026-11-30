import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'transcript.dart';

/// Matnga o'girish so'rovlari (backend STT, 2026-11-23, §4.5–4.6). Hammasi
/// faqat [ApiClient] orqali, Bearer bilan.
///
/// - Ovozli xabar: `POST …/messages/{id}/transcript {"lang"}` — server 20 s
///   gacha kutadi: 200 (tayyor), 202 (navbatda), 409 `transcript_in_progress`,
///   503 (ish kutish paytida yiqildi), 413, 429 …; `GET` — holat.
/// - Qo'ng'iroq yozuvi: `POST …/calls/{id}/recording/transcript {"language"}`
///   — 200 yoki 202; 409 `recording_in_progress` / `recording_not_on_server`,
///   403 (mijoz), 404; `GET` — holat.
///
/// 403 sessiyaga hodisa yubormaydi ([ApiClient.withSilentForbidden]): bu
/// "shu narsa sizga ochiq emas" degani, hisob ruxsatlari o'zgargani emas.
///
/// DIQQAT: production'da haqiqiy ish ochadi — testlar faqat soxta [ApiClient] bilan.
class TranscriptApi {
  const TranscriptApi(this._api);

  final ApiClient _api;

  /// Javob kutish: server 20 s gacha ushlaydi, hujjat kamida 30 s so'raydi.
  static const receiveTimeout = Duration(seconds: 45);

  static String _e(String s) => Uri.encodeComponent(s);

  static String voicePath(String roomId, String messageId) =>
      '/secure-chats/${_e(roomId)}/messages/${_e(messageId)}/transcript';

  static String callPath(String roomId, String callId) =>
      '/secure-chats/${_e(roomId)}/calls/${_e(callId)}/recording/transcript';

  /// Ovozli xabar matnini so'raydi. [lang]: `uz` (lotin), `uz_cyrl`, `ru`.
  Future<Transcript> requestVoice(String roomId, String messageId, {required String lang}) async => Transcript.fromJson(
    await ApiClient.withSilentForbidden(
      () => _api.post(voicePath(roomId, messageId), body: {'lang': lang}, receiveTimeout: receiveTimeout),
    ),
  );

  Future<Transcript> fetchVoice(String roomId, String messageId) async => Transcript.fromJson(
    await ApiClient.withSilentForbidden(() => _api.get(voicePath(roomId, messageId), receiveTimeout: receiveTimeout)),
  );

  /// Qo'ng'iroq yozuvi matnini so'raydi. [language]: `auto`, `uz`, `ru`.
  Future<Transcript> requestCall(String roomId, String callId, {String language = 'auto'}) async => Transcript.fromJson(
    await ApiClient.withSilentForbidden(
      () => _api.post(callPath(roomId, callId), body: {'language': language}, receiveTimeout: receiveTimeout),
    ),
  );

  Future<Transcript> fetchCall(String roomId, String callId) async => Transcript.fromJson(
    await ApiClient.withSilentForbidden(() => _api.get(callPath(roomId, callId), receiveTimeout: receiveTimeout)),
  );
}

final transcriptApiProvider = Provider<TranscriptApi>((ref) => TranscriptApi(ref.read(apiClientProvider)));
