import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import '../data/models/notification_category.dart';
import '../data/models/notification_item.dart';
import '../data/notifications_repository.dart';
import 'notification_counts_provider.dart';
import 'notification_filter_controller.dart';
import 'notifications_page.dart';

/// Bir sahifadagi xom qatorlar soni (backend standarti 20, ko'pi 100).
const notificationsPageSize = 20;

/// Bildirishnomalar ro'yxati (`GET /notifications`).
///
/// - Filtr ([notificationFilterProvider]) o'zgarsa, birinchi sahifa qayta o'qiladi.
///   U kelguncha holat "yuklanmoqda" (eski qiymat bilan): sahifalash, "hammasini
///   o'qilgan" va jonli hodisalar eski filtrning qatorlariga tegmaydi.
/// - `/ws/users/me` dagi `notification.created` tepaga qo'shiladi (filtrga
///   mos bo'lsa, id bo'yicha takrorsiz), `notification.read` va
///   `notifications.read_all` qatorlarni o'qilgan qiladi.
/// - O'qishdan keyin bo'lim hisoblagichlari va qo'ng'iroqcha belgisi yangilanadi.
/// - Ko'rsatilmaydigan bo'limdagi ([NotificationCategory.hidden]) o'qilmagan
///   qatorlar (sahifa yuklanganda va jonli kelganda) jimgina o'qilgan deb
///   belgilanadi (`POST /notifications/{id}/read`, har id bir marta, xato
///   e'tiborsiz): serverning o'qilmaganlar soni — demak qo'ng'iroqcha — ularni
///   sanamaydi.
final notificationsProvider = AsyncNotifierProvider.autoDispose<NotificationsController, NotificationsPage>(
  NotificationsController.new,
);

class NotificationsController extends AsyncNotifier<NotificationsPage> {
  /// Ro'yxatni o'zgartiradigan jonli hodisalar.
  static const _listEvents = {'notification.created', 'notification.read', 'notifications.read_all'};

  int _gen = 0;

  /// Yashirin bo'lim qatorlaridan o'qilgan deb yuborilganlari (har id bir marta).
  final _hiddenSent = <String>{};

  NotificationsRepository get _repo => ref.read(notificationsRepositoryProvider);

  bool _alive(int gen) => gen == _gen && ref.mounted;

  @override
  Future<NotificationsPage> build() async {
    final gen = ++_gen;
    final filter = ref.watch(notificationFilterProvider);
    final socket = ref.watch(userSocketProvider);
    final sub = socket.on('notification').listen((e) {
      if (_alive(gen)) _onEvent(e);
    });
    ref.onDispose(sub.cancel);
    final rows = await _repo.page(
      category: filter.category,
      unreadOnly: filter.unreadOnly,
      limit: notificationsPageSize,
    );
    _readHidden(rows);
    return NotificationsPage(rows: rows, rawOffset: rows.length, hasMore: rows.length >= notificationsPageSize);
  }

  /// Yashirin bo'lim ([NotificationCategory.hidden]) o'qilmagan qatorlarini o'qilgan deb belgilaydi, so'ng
  /// hisoblagichlar va qo'ng'iroqcha yangilanadi. Sahifa holatiga tegmaydi (bu qatorlar ro'yxatda yo'q). Keyingi
  /// voqealar navbatida boshlanadi — provayder qurilishi tugagach.
  void _readHidden(Iterable<NotificationItem> rows) {
    final ids = [
      for (final r in rows)
        if (r.category == NotificationCategory.hidden && !r.read && r.id.isNotEmpty && _hiddenSent.add(r.id)) r.id,
    ];
    if (ids.isEmpty) return;
    Future<void> quiet(String id) async {
      try {
        await _repo.markRead(id);
      } catch (_) {
        // Jim: keyingi ochilishda server uni yana o'qilmagan qaytarsa — yana urinamiz.
      }
    }

    unawaited(
      Future<void>(() async {
        await Future.wait(ids.map(quiet));
        _afterRead();
      }),
    );
  }

  /// Pull-to-refresh: xato bo'lsa ro'yxat saqlanadi, xato chaqiruvchiga qaytadi.
  Future<void> refresh() async {
    final gen = _gen;
    final filter = ref.read(notificationFilterProvider);
    final rows = await _repo.page(
      category: filter.category,
      unreadOnly: filter.unreadOnly,
      limit: notificationsPageSize,
    );
    if (!_alive(gen)) return;
    _readHidden(rows);
    state = AsyncData(
      NotificationsPage(rows: rows, rawOffset: rows.length, hasMore: rows.length >= notificationsPageSize),
    );
    ref.invalidate(notificationCountsProvider);
  }

  /// Keyingi sahifa (offset — [NotificationsPage.nextOffset]).
  ///
  /// Filtr almashayotganda (yangi birinchi sahifa hali kelmagan) hech narsa
  /// qilinmaydi: ekrandagi sahifa eski filtrniki.
  Future<void> loadMore() async {
    final page = state.value;
    if (state.isLoading || page == null || !page.hasMore || page.loadingMore) return;
    final gen = _gen;
    state = AsyncData(page.copyWith(loadingMore: true, clearMoreError: true));
    final filter = ref.read(notificationFilterProvider);
    try {
      final rows = await _repo.page(
        category: filter.category,
        unreadOnly: filter.unreadOnly,
        limit: notificationsPageSize,
        offset: page.nextOffset(unreadOnly: filter.unreadOnly),
      );
      if (!_alive(gen)) return;
      _readHidden(rows);
      final cur = state.value ?? page;
      final known = {for (final r in cur.rows) r.id};
      // Jonli qo'shilganlar sahifalarni siljitadi: takrorlar id bo'yicha tashlanadi.
      final fresh = rows.where((r) => r.id.isEmpty || !known.contains(r.id)).toList();
      state = AsyncData(
        cur.withRows(
          [...cur.rows, ...fresh],
          rawOffset: cur.rawOffset + rows.length,
          hasMore: rows.length >= notificationsPageSize,
        ),
      );
    } catch (e) {
      if (!_alive(gen)) return;
      state = AsyncData((state.value ?? page).copyWith(loadingMore: false, moreError: e));
    }
  }

  /// Element ochildi: u yig'gan HAR BIR qator o'qilgan deb belgilanadi.
  Future<void> markRead(NotificationItem item) async {
    if (item.read) return;
    final ids = {...item.ids, if (item.ids.isEmpty) item.id}..remove('');
    _applyRead(ids);
    try {
      await Future.wait(ids.map(_repo.markRead));
    } on ApiError {
      // Optimistik: holat qoladi, hisoblagichlar baribir qayta o'qiladi.
    }
    _afterRead();
  }

  /// "Barchasini o'qilgan": bo'lim tanlanmagan bo'lsa `POST /notifications/read-all`,
  /// aks holda faqat ko'rsatilgan o'qilmaganlar birma-bir. Filtr
  /// almashayotganda hech narsa qilinmaydi (qatorlar eski filtrniki).
  Future<void> markAllShown() async {
    final page = state.value;
    if (state.isLoading || page == null) return;
    final unread = page.items.where((i) => !i.read).toList();
    if (unread.isEmpty) return;
    final all = ref.read(notificationFilterProvider).allCategories;
    final ids = {
      for (final i in unread) ...{...i.ids, if (i.ids.isEmpty) i.id},
    }..remove('');
    if (all) {
      state = AsyncData(page.withRows([for (final r in page.rows) r.read ? r : r.copyWith(read: true)]));
    } else {
      _applyRead(ids);
    }
    try {
      if (all) {
        await _repo.readAll();
        if (ref.mounted) ref.read(badgesProvider.notifier).setNotifications(0);
      } else {
        await Future.wait(ids.map(_repo.markRead));
      }
    } on ApiError {
      // Optimistik.
    }
    _afterRead();
  }

  void _applyRead(Set<String> ids) {
    if (ids.isEmpty || !ref.mounted || state.isLoading) return;
    final page = state.value;
    if (page == null) return;
    state = AsyncData(
      page.withRows([for (final r in page.rows) ids.contains(r.id) && !r.read ? r.copyWith(read: true) : r]),
    );
  }

  void _afterRead() {
    if (!ref.mounted) return;
    ref.invalidate(notificationCountsProvider);
    unawaited(ref.read(badgesProvider.notifier).refreshNotifications());
  }

  void _onEvent(Map<String, dynamic> e) {
    final page = state.value;
    final event = e['event'];
    if (page == null || event is! String) return;
    if (state.isLoading) {
      // Filtr almashmoqda: ekrandagi sahifa eski filtrniki, yangisi serverdan
      // keladi — faqat bo'lim hisoblagichlari yangilanadi.
      if (_listEvents.contains(event)) ref.invalidate(notificationCountsProvider);
      return;
    }
    final data = dict(e['data']);
    switch (event) {
      case 'notification.created':
        // Qator `notification` ichida yoki kadrning o'zida (konvert nomisiz).
        final src = e['notification'] is Map ? dict(e['notification']) : (Map<String, dynamic>.of(e)..remove('event'));
        final row = NotificationItem.fromJson(src);
        if (row.id.isEmpty) return;
        // Yashirin bo'lim — ro'yxatga emas, o'qilganga (qo'ng'iroqcha sanamasin).
        if (row.category == NotificationCategory.hidden) {
          _readHidden([row]);
          return;
        }
        final category = ref.read(notificationFilterProvider).category;
        if (category != null && row.category != category) return;
        if (page.rows.any((r) => r.id == row.id)) return;
        state = AsyncData(page.withRows([row, ...page.rows]));
        ref.invalidate(notificationCountsProvider);
      case 'notification.read':
        final id = str(e['notification_id'] ?? data['notification_id']);
        if (id.isEmpty) return;
        NotificationItem? folded;
        for (final i in page.items) {
          if (i.id == id || i.ids.contains(id)) {
            folded = i;
            break;
          }
        }
        _applyRead(folded == null ? {id} : {...folded.ids, folded.id});
        ref.invalidate(notificationCountsProvider);
      case 'notifications.read_all':
        state = AsyncData(page.withRows([for (final r in page.rows) r.read ? r : r.copyWith(read: true)]));
        ref.invalidate(notificationCountsProvider);
    }
  }
}
