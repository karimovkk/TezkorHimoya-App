import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// "So'rovlar" bo'limidagi qismlar.
enum WorkSection {
  /// Yangi buyurtma takliflari (`GET /orders`, page_id: `opportunities`).
  offers,

  /// Marketplace buyurtmalari (`role_view=seller`).
  orders,

  /// Biriktirilgan Tezkor advokat so'rovlari (page_id: `urgent_jobs`).
  urgent,

  /// Hujjat so'rovlari (page_id: `lawyer_document_requests`).
  documents,
}

/// Ko'rinadigan qismlar. Yashirin sahifa ko'rsatilmaydi va uning so'rovi
/// yuborilmaydi. Cheklangan (tasdiqlanmagan) kabinetda hech biri yo'q.
///
/// Takliflar `available_actions.accept_orders` ham talab qiladi (kabinet
/// yuklanguncha ruxsat, web `OrderActions`).
List<WorkSection> visibleWorkSections(SessionState s) {
  if (s.sellerLimited) return const [];
  final p = s.policy;
  final acceptOrders = s.seller?.acceptOrders ?? true;
  return [
    if (!p.hides(PageIds.opportunities) && acceptOrders) WorkSection.offers,
    WorkSection.orders,
    if (!p.hides(PageIds.urgentJobs)) WorkSection.urgent,
    if (!p.hides(PageIds.lawyerDocumentRequests)) WorkSection.documents,
  ];
}

/// Takliflarga javob berish (qabul/rad) mumkinmi.
bool canAnswerOffers(SessionState s) =>
    !s.sellerLimited && !s.policy.hides(PageIds.opportunities) && (s.seller?.acceptOrders ?? true);

/// Biriktirilgan marketplace buyurtmasiga (buyurtma tafsilotida) javob
/// berish mumkinmi: faqat `accept_orders` (web `SellerAssignment` →
/// `OrderActions`, rol siyosatiga qaramaydi).
bool canAnswerAssignments(SessionState s) => !s.sellerLimited && (s.seller?.acceptOrders ?? true);

/// Marketplace ro'yxatiga javob kutayotgan biriktirishlarni `GET /orders`
/// dan qo'shish mumkinmi. Web buni hamma sotuvchi uchun qiladi
/// (`MarketOrders` → `listSellerAssignments`): `GET /orders` umumiy yo'l,
/// rol siyosati himoyalagan yo'llar ro'yxatida yo'q.
bool canDiscoverAssignments(SessionState s) => !s.sellerLimited;

/// "Mening ishlarim" (page_id: `lawyer_works`).
bool casesVisible(SessionState s) => !s.sellerLimited && !s.policy.hides(PageIds.lawyerWorks);

// ── Ish ro'yxatlarida qidiruv va davr (2026-11-23) ──────────────────────
// Web: `lib/searchText.ts` (`normalizeSearchText`, `matchesSearch`),
// `portal/WorkFilterBar.tsx` (`inPeriod`). Qidiruv yuklangan ro'yxat ustida.

const _cyrToLat = {
  'қ': 'q', 'ў': 'o', 'ғ': 'g', 'ҳ': 'h', 'х': 'x', 'ц': 's', 'ш': 'sh', 'щ': 'sh', 'ч': 'ch', //
  'ю': 'yu', 'я': 'ya', 'ё': 'yo', 'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'д': 'd', 'е': 'e', //
  'ж': 'j', 'з': 'z', 'и': 'i', 'й': 'y', 'к': 'k', 'л': 'l', 'м': 'm', 'н': 'n', 'о': 'o', //
  'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u', 'ф': 'f', 'ъ': '', 'ь': '', 'э': 'e',
};

final _apostrophes = RegExp('[’\'ʻʼ`‘]');
final _nonWord = RegExp('[^a-z0-9]+');

/// Qidiruv uchun matn (web `normalizeSearchText`): kichik harf, kirill
/// (o'zbek va rus) — lotinga, apostroflar tashlanadi, qolgan belgilar —
/// bo'shliq.
String workSearchText(String value) {
  final lower = value.toLowerCase().replaceAll(_apostrophes, '');
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    out.write(_cyrToLat[ch] ?? ch);
  }
  return out.toString().replaceAll(_nonWord, ' ').trim();
}

/// So'rovdagi har so'z [haystack] da bormi (web `matchesSearch`); bo'sh
/// so'rov — hammasi mos.
bool workMatches(String haystack, String query) {
  final terms = workSearchText(query).split(' ').where((w) => w.isNotEmpty).toList();
  if (terms.isEmpty) return true;
  final hay = workSearchText(haystack);
  return terms.every(hay.contains);
}

/// Davr filtri (web `PERIODS`).
enum WorkPeriod {
  all(''),
  today('today'),
  week('week'),
  month('month');

  const WorkPeriod(this.wire);

  final String wire;

  static WorkPeriod of(String raw) => values.firstWhere((p) => p.wire == raw, orElse: () => WorkPeriod.all);
}

/// [at] tanlangan davrdami (web `inPeriod`): bugun — mahalliy yarim tundan,
/// hafta — 7 kun, oy — 30 kun ichida; vaqt noma'lum bo'lsa — faqat "Barcha vaqt".
bool workInPeriod(DateTime? at, WorkPeriod period, {DateTime? now}) {
  if (period == WorkPeriod.all) return true;
  if (at == null) return false;
  final n = (now ?? DateTime.now()).toLocal();
  final t = at.toLocal();
  return switch (period) {
    WorkPeriod.today => !t.isBefore(DateTime(n.year, n.month, n.day)),
    WorkPeriod.week => n.difference(t) <= const Duration(days: 7),
    WorkPeriod.month => n.difference(t) <= const Duration(days: 30),
    WorkPeriod.all => true,
  };
}

/// Ro'yxat tartibi (yangi / eski) — yaratilgan vaqt bo'yicha.
enum WorkSort {
  /// Muhimligi bo'yicha (sahifaning o'z tartibi).
  attention('attention'),
  newest('new'),
  oldest('old');

  const WorkSort(this.wire);

  final String wire;

  static WorkSort of(String raw, {WorkSort fallback = WorkSort.attention}) =>
      values.firstWhere((s) => s.wire == raw, orElse: () => fallback);
}

/// [items] ni yaratilgan vaqti ([at]) bo'yicha saralaydi: yangi yoki eski
/// birinchi; [WorkSort.attention] — o'zgarmaydi. Barqaror.
List<T> workSorted<T>(List<T> items, WorkSort sort, DateTime? Function(T) at) {
  if (sort == WorkSort.attention) return items;
  int made(T x) => at(x)?.millisecondsSinceEpoch ?? 0;
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final d = sort == WorkSort.newest ? made(b.$2) - made(a.$2) : made(a.$2) - made(b.$2);
    return d != 0 ? d : a.$1 - b.$1;
  });
  return [for (final e in indexed) e.$2];
}
