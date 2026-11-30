import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_api.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_ids.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_texts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_save_result.dart';

/// Bitta savol (bitta urinish).
class LawyerAiQuestion {
  const LawyerAiQuestion({
    required this.message,
    required this.sessionId,
    required this.requestId,
    required this.locale,
    required this.role,
    required this.time,
    this.context = LawyerAiContext.home,
  });

  /// Savol (trim qilingan, 4000 belgigacha).
  final String message;

  /// Suhbat — "Yangi suhbat"gacha bir xil.
  final String sessionId;

  /// Har urinish (qayta urinish ham) — yangi.
  final String requestId;

  /// Backend tili: `uz` / `ru` / `en` (kirill va yangi lotin — `uz`).
  final String locale;

  /// Backend roli: `yurist`, `advokat`, `advokat_tashkiloti`.
  final String role;

  /// Telefon vaqti (`client_time`).
  final DateTime time;

  /// Sahifa va ish (kontekst uzilgan bo'lsa — ishsiz).
  final LawyerAiContext context;
}

/// Web portalidagi sahifa yo'li (`current_page.route`): yurist —
/// `/portal/lawyer`, advokat (va tashkiloti) — `/portal/advocate`.
String lawyerAiPageRoute(String role, LawyerAiSurface s, LawyerAiEntity? e) {
  final lawyer = role == 'yurist';
  final base = lawyer ? '/portal/lawyer' : '/portal/advocate';
  final order = e?.type == LawyerAiEntityType.serviceOrder ? e!.id : '';
  return switch (s) {
    LawyerAiSurface.dashboard => base,
    LawyerAiSurface.workDetail || LawyerAiSurface.checklist =>
      order.isEmpty ? '$base/marketplace-orders' : '$base/marketplace-orders/${Uri.encodeComponent(order)}',
    LawyerAiSurface.workQueue => '$base/marketplace-orders',
    LawyerAiSurface.caseDetail => '$base/cases',
    LawyerAiSurface.documentRequest || LawyerAiSurface.editor => '$base/document-requests',
    LawyerAiSurface.chat => lawyer ? '$base/chat' : '$base/messages',
    LawyerAiSurface.meeting => '$base/meetings',
  };
}

/// So'rov tanasi (web `askCopilotFull`). Mijoz ma'lumoti, suhbat tarixi,
/// telefon yoki buyurtma JSON'i yuborilmaydi — ish kontekstini backend o'zi
/// yuklaydi (ilova faqat `entity_type`/`entity_id`, chatda `room_id` beradi);
/// `user_id`/`role` ham yo'q (token bo'yicha).
Map<String, dynamic> lawyerAiBody(LawyerAiQuestion q) {
  final c = q.context;
  final e = c.entity;
  return {
    'message': q.message,
    'session_id': q.sessionId,
    'request_id': q.requestId,
    'mode': 'lawyer_copilot',
    'entity_type': e?.type.wire ?? '',
    'entity_id': e?.id ?? '',
    if (e?.type == LawyerAiEntityType.secureChat) 'room_id': c.roomId.isNotEmpty ? c.roomId : e!.id,
    'locale': q.locale,
    'client_time': lawyerAiClientTime(q.time),
    'current_page': {
      'route': lawyerAiPageRoute(q.role, c.surface, e),
      'page_id': c.surface.wire,
      'title': c.title.isNotEmpty ? c.title : lawyerAiSurfaceTitle(q.locale, c.surface),
      'context': LawyerAiContext.sanitize({...c.page, 'panel': 'ai_copilot'}),
    },
  };
}

/// Qoralamani saqlash (foydalanuvchi tasdiqlagandan keyin).
class LawyerAiSaveInput {
  const LawyerAiSaveInput({
    required this.requestId,
    required this.actionId,
    required this.actionType,
    required this.title,
    required this.content,
    required this.surface,
    this.entity,
  });

  /// Javob olingan so'rov (`request_id`).
  final String requestId;
  final String actionId;
  final String actionType;
  final String title;
  final String content;
  final LawyerAiSurface surface;

  /// Taklifning o'z ishi, bo'lmasa suhbatdagi ish (null — ishsiz).
  final LawyerAiEntity? entity;
}

/// `POST /api/ai/actions/execute` tanasi (web `executeCopilotDraft`).
Map<String, dynamic> lawyerAiSaveBody(LawyerAiSaveInput i) => {
  'request_id': i.requestId,
  'action_id': i.actionId,
  'confirmed': true,
  'payload': {
    'title': i.title,
    'content': i.content,
    'entity_type': i.entity?.type.wire ?? '',
    'entity_id': i.entity?.id ?? '',
    'metadata': {'source_surface': i.surface.wire, 'action_type': i.actionType},
  },
};

/// Izohning eng ko'p uzunligi (web `maxLength=500`).
const lawyerAiFeedbackMax = 500;

/// `POST /api/ai/feedback` tanasi (web `aiFeedback`): baho 1–5, izoh 500
/// belgigacha; "Foydali" tanlanmagan bo'lsa — 4 va 5 foydali hisoblanadi.
Map<String, dynamic> lawyerAiFeedbackBody(String requestId, int rating, {bool? useful, String comment = ''}) {
  final r = rating.clamp(1, 5);
  final text = comment.trim();
  return {
    'request_id': requestId,
    'rating': r,
    'comment': text.length > lawyerAiFeedbackMax ? text.substring(0, lawyerAiFeedbackMax) : text,
    'useful': useful ?? r >= 4,
  };
}

class LawyerAiRepository {
  LawyerAiRepository(this._api);

  final LawyerAiApi _api;

  Future<LawyerAiReply> ask(LawyerAiQuestion q, {CancelToken? cancelToken}) async {
    final raw = await _api.ask(lawyerAiBody(q), cancelToken: cancelToken);
    return LawyerAiReply.fromJson(raw, requestId: q.requestId, sessionId: q.sessionId);
  }

  /// Taklifni qoralama sifatida saqlaydi.
  Future<LawyerAiSaveResult> save(LawyerAiSaveInput input) async =>
      LawyerAiSaveResult.fromJson(await _api.execute(lawyerAiSaveBody(input)));

  /// Saqlangan qoralamalar: [entity] bo'yicha (null — hammasi), 50 tagacha.
  Future<List<LawyerAiArtifact>> drafts(LawyerAiEntity? entity, {CancelToken? cancelToken}) async {
    final raw = await _api.artifacts({
      'limit': 50,
      'offset': 0,
      if (entity != null) 'entity_type': entity.type.wire,
      if (entity != null) 'entity_id': entity.id,
    }, cancelToken: cancelToken);
    return LawyerAiArtifact.listOfJson(raw);
  }

  /// Javobga baho.
  Future<void> feedback(String requestId, int rating, {bool? useful, String comment = ''}) =>
      _api.feedback(lawyerAiFeedbackBody(requestId, rating, useful: useful, comment: comment));

  /// "Matn bo'yicha" tahlil: [prompt] — vosita topshirig'i yoki erkin savol,
  /// [text] — ish materiali (erkin savolda — yo'q). Javob matni ('' — bo'sh).
  Future<String> analyze(String prompt, {String? text, CancelToken? cancelToken}) async {
    final d = dict(
      await _api.analyze({
        'prompt': prompt,
        if (text != null) 'context': {'text': text},
      }, cancelToken: cancelToken),
    );
    return str(d['answer'] ?? d['text'] ?? d['reply']);
  }
}

final lawyerAiRepositoryProvider = Provider<LawyerAiRepository>(
  (ref) => LawyerAiRepository(ref.watch(lawyerAiApiProvider)),
);
