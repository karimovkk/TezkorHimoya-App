/// AI javobining turi — ostida qaysi amal turishi shunga bog'liq.
///
/// API'da holat maydoni yo'q, tur matndan aniqlanadi
/// (`law/lib/agentAnswer.ts` `classifyAgentAnswer`).
enum AgentAnswerKind {
  /// Oddiy javob ("AI yaratgan" belgisi bilan).
  answer,

  /// Aniq javob beradigan modda topilmadi.
  notFound,

  /// lex.uz hozir javob bermayapti — "Qayta urinish".
  lexUnavailable,

  /// Hujjat so'rovi kerak — hujjatlar katalogiga havola.
  documentRequest,

  /// AI xizmatida texnik xato — "Qayta urinish".
  error;

  /// Javob emas, xabarnoma: "AI yaratgan" belgisi qo'yilmaydi.
  bool get isNotice => this == notFound || this == lexUnavailable || this == error;

  /// Qayta so'rash taklif qilinadi.
  bool get canRetry => this == lexUnavailable || this == error;
}

final _lexUnavailable = RegExp(r'lex\.uz sayti hozir javob bermayapti');
final _serviceError = RegExp(r'^\s*(ai servis bilan aloqa vaqtida xatolik|javob tayyorlashda texnik xatolik)');
final _notFound = RegExp('aniq javob beradigan modda topilmadi');
final _documentRequest = RegExp("hujjat so['ʻ’`]rovi");

/// Javob matnidan turini aniqlaydi.
AgentAnswerKind classifyAgentAnswer(String content) {
  final s = content.toLowerCase();
  if (_lexUnavailable.hasMatch(s)) return AgentAnswerKind.lexUnavailable;
  if (_serviceError.hasMatch(s)) return AgentAnswerKind.error;
  if (_notFound.hasMatch(s)) return AgentAnswerKind.notFound;
  if (_documentRequest.hasMatch(s)) return AgentAnswerKind.documentRequest;
  return AgentAnswerKind.answer;
}
