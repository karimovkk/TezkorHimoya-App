import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/paged.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import '../data/models/support_ticket.dart';
import '../data/support_repository.dart';
import 'support_events.dart';
import 'support_live_activity.dart';
import 'support_ticket_change.dart';
import 'support_ticket_echo.dart';
import 'support_ticket_group.dart';
import 'support_tickets_state.dart';

/// Mening murojaatlarim (`GET /support/tickets/me?status=active|closed`).
///
/// - Faol va yakunlangan suhbatlar parallel, alohida so'rov bilan yuklanadi
///   va alohida sahifalanadi (web `useMyChats`: 50 va 20 tadan) — eski faol
///   suhbat yakunlanganlar ortida ikkinchi sahifada qolib ketmaydi. Keyingi
///   sahifa — [loadMore].
/// - Tortib yangilash ([refresh]) ikkala guruhni boshidan o'qiydi.
/// - `/ws/users/me` dagi `support.*` hodisalari va qayta ulanishda ikkala
///   guruhning birinchi sahifasi jimgina qayta o'qiladi va ro'yxatga
///   qo'shiladi (sahifalash saqlanadi).
/// - Ilovaning o'zidagi o'zgarishlar ([supportTicketEchoProvider]) tarmoqsiz
///   qo'llanadi; ochib ko'rilgan suhbatda o'qilmaganlar 0.
/// - Kech qolgan javob yangiroq holatni (masalan, hozirgina yuborilgan
///   xabarni) bosib ketmaydi: har murojaatni oxirgi yozgan so'rov yoki
///   o'zgarish eslab qolinadi.
/// - Serverdan kelgan qatorlar Live Activity'ga ham beriladi
///   ([supportLiveActivityProvider]: faqat kuzatilayotganlari yangilanadi).
final supportTicketsProvider =
    AsyncNotifierProvider.autoDispose<SupportTicketsController, SupportTicketsState>(SupportTicketsController.new);

class SupportTicketsController extends AsyncNotifier<SupportTicketsState> {
  int _gen = 0;
  Timer? _later;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  /// Tartib hisoblagichi: har so'rov boshlanganda va ilovadagi har
  /// o'zgarishda oshadi.
  int _clock = 0;

  /// Murojaatni oxirgi yozgan so'rov (boshlangan paytidagi [_clock]) yoki
  /// ilovadagi o'zgarish raqami.
  final _written = <String, int>{};

  /// Joriy sahifalash qaysi tortib yangilashdan boshlangan: undan oldin
  /// boshlangan [refresh] yoki eski sahifalashdagi [loadMore] javobi tashlanadi.
  int _pagingFrom = 0;

  late SupportLiveActivity _live;

  SupportRepository get _repo => ref.read(supportRepositoryProvider);

  bool _alive(int gen) => gen == _gen && ref.mounted;

  @override
  Future<SupportTicketsState> build() async {
    final gen = ++_gen;
    _written.clear();
    ref.onDispose(() {
      _later?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((e) {
      if (supportEventTicketId(e) != null) _refreshSoon(gen);
    });
    _reconnects = socket.reconnected.listen((_) => _refreshSoon(gen));
    ref.listen<SupportTicketChange?>(supportTicketEchoProvider, (_, change) {
      if (change != null) _onChange(change);
    });
    final live = _live = ref.read(supportLiveActivityProvider.notifier);
    final (active, closed) = await _firstPages();
    final first = SupportTicketsState.firstPages(active, closed);
    if (_alive(gen)) live.syncAll(first.items);
    return first;
  }

  /// Ikkala guruhning birinchi sahifasi, parallel (web `Promise.all`).
  Future<(Page<SupportTicket>, Page<SupportTicket>)> _firstPages() async {
    final pages = await Future.wait(
      [_page(SupportTicketGroup.active, 0), _page(SupportTicketGroup.closed, 0)],
      eagerError: true,
    );
    return (pages[0], pages[1]);
  }

  Future<Page<SupportTicket>> _page(SupportTicketGroup group, int offset) =>
      _repo.tickets(limit: group.pageSize, offset: offset, status: group.status);

  void _apply(SupportTicketsState Function(SupportTicketsState s) f) {
    if (!ref.mounted) return;
    final cur = state.value;
    if (cur == null || state.isLoading) return;
    state = AsyncData(f(cur));
  }

  /// Ilovaning o'zidagi o'zgarish: murojaat yangilandi va/yoki ochiq
  /// suhbatda ko'rildi (o'qilmaganlar 0, keyingi javoblarda ham).
  void _onChange(SupportTicketChange change) {
    _apply((s) {
      var next = s;
      final t = change.ticket;
      if (t != null && t.id.isNotEmpty) {
        _written[t.id] = ++_clock;
        next = next.upsert(t);
      }
      return change.read ? next.markRead(change.id, upTo: change.readUpTo) : next;
    });
  }

  /// [since] da boshlangan so'rov sahifasi. Shundan keyin boshqa so'rov yoki
  /// ilovaning o'zi yozgan murojaat o'rniga ro'yxatdagi (yangiroq) nusxasi
  /// qoladi; qolganlari shu so'rovniki deb belgilanadi. Qatorlar soni
  /// o'zgarmaydi — sahifalash offseti to'g'ri qoladi.
  Page<SupportTicket> _fresh(Page<SupportTicket> page, int since) {
    final now = {for (final t in state.value?.items ?? const <SupportTicket>[]) t.id: t};
    final items = <SupportTicket>[];
    for (final t in page.items) {
      final local = now[t.id];
      if (local != null && (_written[t.id] ?? 0) > since) {
        items.add(local);
        continue;
      }
      if (t.id.isNotEmpty) _written[t.id] = since;
      items.add(t);
    }
    return Page(items: items, total: page.total, offset: page.offset);
  }

  void _refreshSoon(int gen) {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 400), () {
      if (_alive(gen)) unawaited(_quietRefresh(gen));
    });
  }

  /// Jim yangilash: ikkala guruhning birinchi sahifasi ro'yxatga qo'shiladi
  /// (sahifalash saqlanadi), xato e'tiborsiz.
  Future<void> _quietRefresh(int gen) async {
    final since = ++_clock;
    try {
      final (active, closed) = await _firstPages();
      if (!_alive(gen)) return;
      // Ikkala javobda bir murojaat bo'lsa — faollar javobi ustun.
      _apply((s) => s.merge([..._fresh(closed, since).items, ..._fresh(active, since).items]));
      _syncLive([...active.items, ...closed.items]);
    } catch (_) {}
  }

  /// Live Activity: serverdan kelgan qatorlar ro'yxatdagi ko'rinishida
  /// (ochib ko'rilgan suhbatda o'qilmaganlar 0, ilovadagi yangiroq o'zgarish
  /// ustun). Javobda bo'lmagan (eski) qatorlar berilmaydi.
  void _syncLive(Iterable<SupportTicket> fresh) {
    if (!ref.mounted || state.isLoading) return;
    final ids = {for (final t in fresh) t.id};
    _live.syncAll((state.value?.items ?? const <SupportTicket>[]).where((t) => ids.contains(t.id)));
  }

  /// Tortib yangilash: ikkala guruh boshidan o'qiladi, sahifalash ham
  /// boshidan. Xato bo'lsa ro'yxat saqlanadi, xato chaqiruvchiga qaytadi.
  Future<void> refresh() async {
    final gen = _gen;
    final since = ++_clock;
    final (active, closed) = await _firstPages();
    if (!_alive(gen) || since < _pagingFrom) return;
    final cur = state.value;
    var next = SupportTicketsState.firstPages(
      _fresh(active, since),
      _fresh(closed, since),
      readUpTo: cur?.readUpTo ?? const {},
    );
    // So'rov paytida ilovada qo'shilgan yoki o'zgargan murojaatlar
    // (javobda bo'lmasa ham) qoladi.
    final kept = [
      for (final t in cur?.items ?? const <SupportTicket>[])
        if ((_written[t.id] ?? 0) > since) t,
    ];
    if (kept.isNotEmpty) next = next.merge(kept);
    _pagingFrom = since;
    state = AsyncData(next);
    _syncLive([...active.items, ...closed.items]);
  }

  /// [group] ning keyingi sahifasi. Jonli qo'shilganlar sahifalarni
  /// siljitadi — takrorlar id bo'yicha tashlanadi. Xato bo'lsa ro'yxat
  /// qoladi, bo'lim ostida "Qayta urinish".
  Future<void> loadMore(SupportTicketGroup group) async {
    final cur = state.value;
    if (cur == null || state.isLoading) return;
    final paging = cur.pageOf(group);
    if (!paging.hasMore || paging.loadingMore) return;
    final gen = _gen;
    final from = _pagingFrom;
    final since = ++_clock;
    state = AsyncData(cur.withPage(group, paging.copyWith(loadingMore: true, clearMoreError: true)));
    try {
      final page = await _page(group, paging.nextOffset);
      if (!_alive(gen) || from != _pagingFrom) return;
      _apply((s) => s.addPage(group, _fresh(page, since)));
      _syncLive(page.items);
    } catch (e) {
      if (!_alive(gen) || from != _pagingFrom) return;
      _apply((s) => s.withPage(group, s.pageOf(group).copyWith(loadingMore: false, moreError: e)));
    }
  }
}
