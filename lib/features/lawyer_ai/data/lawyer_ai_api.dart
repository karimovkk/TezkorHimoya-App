import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// TH AI (advokat va yurist yordamchisi):
/// - savol — `POST /api/ai/assistant` (`mode: lawyer_copilot`);
/// - taklifni qoralama sifatida saqlash — `POST /api/ai/actions/execute`
///   (faqat foydalanuvchi bosib, tasdiqlagandan keyin);
/// - saqlangan qoralamalar — `GET /api/ai/artifacts`;
/// - javobga baho — `POST /api/ai/feedback`;
/// - "Matn bo'yicha" tahlil (ish materiallari bo'yicha 8 vosita) —
///   `POST /ai/assistant` (`/api` siz — boshqa modul, web `askAiAssistant`).
///
/// Web manbasi: `law/lib/services/copilotPanel.ts`, `backend.ts` (`aiFeedback`,
/// `askAiAssistant`).
class LawyerAiApi {
  LawyerAiApi(this._api);

  final ApiClient _api;

  /// Web kabi 75 soniya kutiladi (`COPILOT_TIMEOUT_MS`), keyin "juda uzoq kutildi".
  static const timeout = Duration(seconds: 75);

  Future<dynamic> ask(Map<String, dynamic> body, {CancelToken? cancelToken}) =>
      _api.post('/api/ai/assistant', body: body, receiveTimeout: timeout, cancelToken: cancelToken);

  /// `{request_id, action_id, confirmed: true, payload{…}}`.
  Future<dynamic> execute(Map<String, dynamic> body) => _api.post('/api/ai/actions/execute', body: body);

  /// `?limit=50&offset=0[&entity_type&entity_id]`.
  Future<dynamic> artifacts(Map<String, dynamic> query, {CancelToken? cancelToken}) =>
      _api.get('/api/ai/artifacts', query: query, cancelToken: cancelToken);

  /// `{request_id, rating, comment, useful}`.
  Future<dynamic> feedback(Map<String, dynamic> body) => _api.post('/api/ai/feedback', body: body);

  /// `{prompt, context?: {text}}` → `{answer}`; javob uzoq bo'lishi mumkin.
  Future<dynamic> analyze(Map<String, dynamic> body, {CancelToken? cancelToken}) =>
      _api.post('/ai/assistant', body: body, receiveTimeout: ApiClient.longReceiveTimeout, cancelToken: cancelToken);
}

final lawyerAiApiProvider = Provider<LawyerAiApi>((ref) => LawyerAiApi(ref.watch(apiClientProvider)));
