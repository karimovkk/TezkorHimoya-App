/// Yordam bo'limining matn qoidalari (web `law/lib/services/support.ts` va
/// `components/support/SupportHub.tsx`, `bits.tsx`).
library;

import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';

import '../data/models/support_meta.dart';
import '../data/models/support_ticket.dart';

/// Ma'nosiz (avtomatik) sarlavhalar — ularning o'rniga matndan nom olinadi.
const _genericTitles = {
  "support so'rovi",
  'support so‘rovi',
  'ai instruktor orqali support',
  'support message',
  'support',
};

/// Mijoz tanlay oladigan mavzular (web `CLIENT_TOPICS`; hisob-kitob
/// mavzulari ilovada yo'q — [SupportMeta.hiddenCategory]).
const supportClientTopics = ['documents', 'marketplace', 'urgent_advokat', 'account', 'technical'];

/// Advokat/yurist tanlay oladigan mavzular (web `SELLER_TOPICS`, hisob-kitob
/// mavzularisiz).
const supportSellerTopics = ['documents', 'urgent_advokat', 'account', 'technical'];

/// Xabarning eng ko'p uzunligi (web `MAX`).
const supportMessageMax = 4000;

/// Murojaat matnining eng kam uzunligi (web: `message.length < 3` — yuborilmaydi).
const supportMessageMin = 3;

/// Qayta ochish sababining eng ko'p uzunligi (web `maxLength={1000}`).
const supportReasonMax = 1000;

final _spaces = RegExp(r'\s+');

String _flat(String s) => s.replaceAll(_spaces, ' ').trim();

String _clip(String s, int n) => s.length > n ? '${s.substring(0, n - 1).trimRight()}…' : s;

/// Ro'yxat va sarlavha uchun nom (web `ticketTitle`): mavzu, u umumiy bo'lsa
/// — tavsif yoki oxirgi xabar (70 belgigacha), u ham bo'lmasa [fallback].
/// Telefon raqamlari yashiriladi (oxirgi xabar operatorniki bo'lishi mumkin);
/// avval yashiriladi, keyin qisqartiriladi — raqam bo'lagi ochiq qolmaydi.
String supportTicketTitle(SupportTicket t, String fallback) {
  final title = t.title.trim();
  if (title.isNotEmpty && !_genericTitles.contains(title.toLowerCase())) return supportMaskPhones(title);
  final text = _flat(t.description.isNotEmpty ? t.description : t.lastMessage);
  return text.isNotEmpty ? _clip(supportMaskPhones(text), 70) : fallback;
}

/// Yuboriladigan mavzu (web `subjectFrom`): matnning birinchi gapi, 80 belgigacha.
String supportSubjectFrom(String message) {
  final text = _flat(message);
  final first = RegExp(r'^.*?[.!?](?=\s)').firstMatch(text)?.group(0) ?? text;
  return _clip(first.isNotEmpty ? first : text, 80);
}

/// Kartadagi oxirgi xabar (web `lastPreview`), telefon raqamlari yashirilgan.
/// [title] ([supportTicketTitle]) ning takrori bo'lsa — ''.
String supportLastPreview(SupportTicket t, String title) {
  final lead = _flat(title).toLowerCase().replaceAll(RegExp(r'…$'), '').trim();
  final last = supportMaskPhones(t.lastMessage.trim());
  if (last.isEmpty) return '';
  return lead.isNotEmpty && _flat(last).toLowerCase().startsWith(lead) ? '' : last;
}

/// Matndan mavzu (web `supportCategoryFor("", message)`).
String supportCategoryFromText(String message) {
  final m = message.toLowerCase();
  bool has(String pattern) => RegExp(pattern).hasMatch(m);
  if (has(r'advokat|yurist|адвокат|юрист|lawyer')) return 'marketplace';
  if (has(r'hujjat|ariza|shartnoma|документ|document')) return 'documents';
  if (has(r'tezkor|срочн|urgent')) return 'urgent_advokat';
  if (has(r'parol|login|kirish|hisob|аккаунт|account')) return 'account';
  return 'general';
}

/// Rol uchun mavzular: asosiy ro'yxat + serverdagi yangi kategoriyalar
/// (ma'lumlari, `general` va hisob-kitob mavzularidan tashqari; web
/// `extraTopics`).
List<String> supportTopicsFor({required bool seller, required SupportMeta meta}) {
  const alias = {'document': 'documents'};
  final base = seller ? supportSellerTopics : supportClientTopics;
  final extra = <String>[];
  for (final o in meta.categories) {
    final key = alias[o.key] ?? o.key;
    if (key == 'general' ||
        SupportMeta.categoryKeys.contains(key) ||
        SupportMeta.hiddenCategory(key) ||
        extra.contains(key)) {
      continue;
    }
    extra.add(key);
  }
  return [...base, ...extra];
}

/// Yuboriladigan kategoriya (web `topic || guessTopic(message, topics)`):
/// tanlangani, aks holda matndan (ruxsat etilganlar ichida), aks holda `general`.
String supportResolveCategory({required String picked, required String message, required List<String> topics}) {
  if (picked.isNotEmpty) return picked;
  final hit = supportCategoryFromText(message);
  return topics.contains(hit) ? hit : 'general';
}

/// Matndagi telefon raqamlarini yashiradi (`+998 90 *** ** 67`): boshqalarning
/// xabarlari va ro'yxatdagi oxirgi xabar uchun. To'liq raqam faqat egasining
/// profilida ko'rinadi.
String supportMaskPhones(String text) {
  var out = text;
  for (final h in findContacts(text)) {
    if (h.kind == ContactKind.phone) out = out.replaceAll(h.text, maskUzPhone(h.text));
  }
  return out;
}
