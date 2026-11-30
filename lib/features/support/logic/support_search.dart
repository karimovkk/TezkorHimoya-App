import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/support_ticket.dart';

/// Yordam ro'yxatidagi qidiruv (web `SupportHub` `needle`): faqat yuklangan
/// suhbatlar ichida, serverga yuborilmaydi. Sahifa yopilganda tozalanadi.
final supportSearchProvider = NotifierProvider.autoDispose<SupportSearchController, String>(
  SupportSearchController.new,
);

class SupportSearchController extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) {
    if (query != state) state = query;
  }

  void clear() => state = '';
}

/// Murojaat qidiruvga mosmi: sarlavha, oxirgi xabar, ish raqami, kategoriya
/// nomi ([categoryLabel]) va operator ismi bo'yicha; so'rov bo'laklari
/// hammasi bo'lishi kerak (katta-kichik harf va apostrof shakli farqsiz).
bool supportTicketMatches(SupportTicket t, String query, {String categoryLabel = ''}) {
  final words = _norm(query).split(' ').where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return true;
  final text = _norm([t.title, t.description, t.lastMessage, t.workId, categoryLabel, t.operatorName].join(' '));
  return words.every(text.contains);
}

String _norm(String s) =>
    s.toLowerCase().replaceAll(RegExp('[\u2018\u2019\u02BB\u02BC`\u00B4]'), "'").replaceAll(RegExp(r'\s+'), ' ').trim();
