import '../data/models/secure_message.dart';
import 'chat_entry.dart';
import 'chat_text.dart';

/// Tasmani vaqt bo'yicha saralaydi (eski → yangi). Kelish tartibiga
/// ishonib bo'lmaydi: tarix keyin kelishi, qayta ulanish uni qayta o'qishi
/// mumkin. Eski `reaction` yozuvlari va yashirin tizim xabarlari tashlanadi
/// ([isSkippedMessage]).
List<ChatEntry> sortEntries(Iterable<ChatEntry> entries) {
  final list = entries.where((e) => e is! MessageEntry || !isSkippedMessage(e.message)).toList();
  list.sort((a, b) {
    final c = a.at.compareTo(b.at);
    return c != 0 ? c : a.order.compareTo(b.order);
  });
  return list;
}

/// O'z xabarim serverdan qaytdi: uni qaysi kutilayotgan pufakcha o'rniga
/// qo'yish kerak. Avval bir xil turdagi va mazmuni teng (matn yoki fayl
/// nomi), keyin — [exactOnly] bo'lmasa — bir xil turdagi birinchisi
/// (web shunday qiladi). -1 — mos pufakcha yo'q.
///
/// [includeFailed] — kutilayotgan aniq mos pufakcha bo'lmasa, mazmuni aynan
/// teng "yuborilmadi" pufakchasi ham olinadi (kechikib yetgan xabar: nusxasi
/// vaqtida kelmagan yoki tarixni o'qib bo'lmagan — server esa uni olgan).
/// U bir xil turdagi "birinchisi" zaxirasidan oldin turadi.
int pendingIndexFor(List<ChatEntry> entries, SecureMessage m, {bool exactOnly = false, bool includeFailed = false}) {
  final type = m.messageType.isEmpty ? 'text' : m.messageType;
  bool sameType(MessageEntry e) => (e.message.messageType.isEmpty ? 'text' : e.message.messageType) == type;
  bool sameBody(MessageEntry e) => m.file != null
      ? (e.message.file?.fileName ?? '') == m.file!.fileName
      : e.message.content.trim() == m.content.trim();
  var fallback = -1;
  var failed = -1;
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    if (e is! MessageEntry || !sameType(e)) continue;
    if (e.isPending) {
      if (sameBody(e)) return i;
      if (fallback < 0) fallback = i;
    } else if (includeFailed && failed < 0 && e.isFailed && sameBody(e)) {
      failed = i;
    }
  }
  if (failed >= 0) return failed;
  return exactOnly ? -1 : fallback;
}
