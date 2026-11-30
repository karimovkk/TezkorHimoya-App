import 'package:tezkor_himoya_app/core/network/paged.dart';

import '../data/models/support_ticket.dart';
import 'support_ticket_group.dart';
import 'support_tickets_paging.dart';

/// Mening murojaatlarim: faol va yakunlangan guruhlar alohida yuklanadi va
/// sahifalanadi (web `useMyChats`), ro'yxat esa bitta — faollik bo'yicha
/// saralangan, bo'limlarga holatiga qarab bo'linadi.
class SupportTicketsState {
  SupportTicketsState({
    required List<SupportTicket> items,
    this.activePage = const SupportTicketsPaging(),
    this.closedPage = const SupportTicketsPaging(),
    this.readUpTo = const {},
  }) : items = sortSupportTickets(items);

  SupportTicketsState._(this.items, this.activePage, this.closedPage, this.readUpTo);

  /// Ikkala guruhning birinchi sahifasi (ochilish yoki tortib yangilash).
  /// [readUpTo] — ilgari ochib ko'rilgan suhbatlar (o'qilgan holicha qoladi).
  factory SupportTicketsState.firstPages(
    Page<SupportTicket> active,
    Page<SupportTicket> closed, {
    Map<String, DateTime> readUpTo = const {},
  }) {
    final base = SupportTicketsState(items: const [], readUpTo: readUpTo);
    // Ikkala javobda bir murojaat bo'lsa (so'rovlar orasida holati
    // o'zgargan) — faollar javobi ustun (web `seed([...closed, ...active])`).
    final merged = base.merge([...closed.items, ...active.items]);
    return SupportTicketsState._(
      merged.items,
      SupportTicketsPaging(nextOffset: active.nextOffset, hasMore: active.hasMore),
      SupportTicketsPaging(nextOffset: closed.nextOffset, hasMore: closed.hasMore),
      readUpTo,
    );
  }

  /// Eng so'nggi faollik birinchi (web `newest`), id bo'yicha takrorsiz.
  final List<SupportTicket> items;

  final SupportTicketsPaging activePage;
  final SupportTicketsPaging closedPage;

  /// Ochib ko'rilgan suhbatlar: id → ko'rilgan eng so'nggi faollik (server
  /// vaqti). Shundan beri yangi faollik bo'lmasa, serverdagi eski "o'qilmagan"
  /// soni ko'rsatilmaydi.
  final Map<String, DateTime> readUpTo;

  /// Davom etayotgan suhbatlar.
  List<SupportTicket> get active => items.where((t) => t.isActive).toList();

  /// Yakunlangan suhbatlar.
  List<SupportTicket> get closed => items.where((t) => t.isClosed).toList();

  /// Ko'rsatadigan hech narsa yo'q.
  bool get isEmpty => items.isEmpty && !activePage.hasMore && !closedPage.hasMore;

  /// Faollar bo'limi ko'rinadi (suhbat bor yoki serverda yana bor).
  bool get showsActive => activePage.hasMore || items.any((t) => t.isActive);

  /// Yakunlanganlar bo'limi ko'rinadi.
  bool get showsClosed => closedPage.hasMore || items.any((t) => t.isClosed);

  /// Ro'yxat oxiridagi bo'lim: pastga yetganda shu guruhning keyingi sahifasi
  /// yuklanadi (o'rtadagi faollar tugmasi — qo'lda bosiladi).
  SupportTicketGroup get tailGroup => showsClosed ? SupportTicketGroup.closed : SupportTicketGroup.active;

  SupportTicketsPaging pageOf(SupportTicketGroup group) => switch (group) {
        SupportTicketGroup.active => activePage,
        SupportTicketGroup.closed => closedPage,
      };

  SupportTicketsState withPage(SupportTicketGroup group, SupportTicketsPaging page) => SupportTicketsState._(
        items,
        group == SupportTicketGroup.active ? page : activePage,
        group == SupportTicketGroup.closed ? page : closedPage,
        readUpTo,
      );

  /// Guruhning keyingi sahifasi: qatorlar qo'shiladi yoki yangilanadi
  /// (takror id bo'yicha tashlanadi), offset o'qilgan qatorlar soniga suriladi.
  SupportTicketsState addPage(SupportTicketGroup group, Page<SupportTicket> page) {
    final merged = merge(page.items);
    // Sahifa ma'lumoti birlashtirishdan keyin o'qiladi: merge guruhdan chiqqan
    // qator uchun offset'ni to'g'rilagan bo'lishi mumkin.
    final p = merged.pageOf(group);
    return merged.withPage(
      group,
      SupportTicketsPaging(nextOffset: p.nextOffset + page.items.length, hasMore: page.hasMore),
    );
  }

  /// Murojaat bir guruhdan ikkinchisiga o'tdi (qayta ochildi yoki yopildi):
  /// serverda chiqqan guruhdagi qatorlar bittaga suriladi — offset ham
  /// bittaga kamayadi, aks holda keyingi sahifa bitta qatorni o'tkazib
  /// yuboradi. Kirgan guruhdagi takror id bo'yicha baribir tashlanadi.
  SupportTicketsState _shifted(SupportTicket before, SupportTicket after) {
    if (before.isClosed == after.isClosed) return this;
    final left = before.isClosed ? SupportTicketGroup.closed : SupportTicketGroup.active;
    final p = pageOf(left);
    return withPage(
      left,
      SupportTicketsPaging(nextOffset: p.nextOffset > 0 ? p.nextOffset - 1 : 0, hasMore: p.hasMore),
    );
  }

  /// Ilovaning o'zidagi o'zgarish (id bo'yicha). Ro'yxatdagi murojaatning
  /// o'qilmaganlar soni o'zgarmaydi (web `mergeInto(..., fresh: false)`) —
  /// ochilgan suhbat uchun mahalliy 0 saqlanadi. Yangi murojaat qo'shiladi.
  SupportTicketsState upsert(SupportTicket t) {
    if (t.id.isEmpty) return this;
    final i = items.indexWhere((x) => x.id == t.id);
    if (i < 0) return _with([_marked(t), ...items]);
    final kept = t.copyWith(unreadCount: items[i].unreadCount);
    return _with([for (final x in items) x.id == t.id ? kept : x])._shifted(items[i], kept);
  }

  /// Suhbat ochildi va ko'rildi (web `clearUnread`): o'qilmaganlar 0. [upTo]
  /// gacha bo'lgan faollik keyingi server javoblarida ham o'qilgan hisoblanadi.
  SupportTicketsState markRead(String id, {DateTime? upTo}) {
    if (id.isEmpty) return this;
    final prev = readUpTo[id];
    final marks = upTo == null || (prev != null && !upTo.isAfter(prev)) ? readUpTo : {...readUpTo, id: upTo};
    return SupportTicketsState._(
      [for (final x in items) x.id == id && x.unreadCount != 0 ? x.copyWith(unreadCount: 0) : x],
      activePage,
      closedPage,
      marks,
    );
  }

  /// Serverdan kelgan qatorlar: yangilari qo'shiladi, borlari yangilanadi
  /// (sahifalash saqlanadi). O'qilmaganlar soni serverniki (web
  /// `mergeInto(..., fresh: true)`), faqat ko'rilgan suhbatda shundan beri
  /// yangi faollik bo'lmasa — 0.
  SupportTicketsState merge(List<SupportTicket> fresh) {
    final byId = <String, SupportTicket>{
      for (final t in fresh)
        if (t.id.isNotEmpty) t.id: _marked(t),
    };
    final known = {for (final t in items) t.id};
    final added = byId.values.where((t) => !known.contains(t.id));
    var next = _with([...added, for (final t in items) byId[t.id] ?? t]);
    for (final t in items) {
      final now = byId[t.id];
      if (now != null) next = next._shifted(t, now);
    }
    return next;
  }

  /// Ko'rilgan suhbat: oxirgi faolligi ko'rilganidan keyin bo'lmasa — 0.
  SupportTicket _marked(SupportTicket t) {
    final seen = readUpTo[t.id];
    final at = t.activityAt;
    if (t.unreadCount == 0 || seen == null || at == null || at.isAfter(seen)) return t;
    return t.copyWith(unreadCount: 0);
  }

  SupportTicketsState _with(List<SupportTicket> next) =>
      SupportTicketsState(items: next, activePage: activePage, closedPage: closedPage, readUpTo: readUpTo);
}

/// Faollik bo'yicha kamayish tartibi (vaqti yo'qlar oxirida, tartibi saqlanadi).
List<SupportTicket> sortSupportTickets(Iterable<SupportTicket> items) {
  final rows = items.indexed.toList()
    ..sort((a, b) {
      final x = a.$2.activityAt;
      final y = b.$2.activityAt;
      if (x != null && y != null && x != y) return y.compareTo(x);
      if (x == null && y != null) return 1;
      if (x != null && y == null) return -1;
      return a.$1.compareTo(b.$1);
    });
  return [for (final r in rows) r.$2];
}
