import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_counts_provider.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_filter_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_route.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notifications_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notifications_page.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_day.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_day_group.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_filter_bar.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_search.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notifications_skeleton.dart';

/// Bildirishnomalar (ikkala rol uchun): bo'lim filtri (Hammasi, Buyurtmalar,
/// Xabarlar, Hujjatlar), kunlar bo'yicha guruhlangan
/// kartalar, sahifalash, jonli yangilar. Kanal nusxalari bitta elementga
/// yig'ilgan; ochilganda hammasi o'qilgan deb belgilanadi va tegishli ekran
/// ochiladi (pastki menyu bo'limi bo'lsa — o'sha tabga o'tib). Filtr ostida
/// qidiruv (2026-11-23): yuklanganlar ichida, ekrandagi sarlavha va matn
/// bo'yicha — serverga yuborilmaydi.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (!_scroll.hasClients || _scroll.position.extentAfter >= 400) return;
      // Xatodan keyin avtomatik qayta urinilmaydi — pastdagi tugma bilan.
      final page = ref.read(notificationsProvider).value;
      if (page == null || page.moreError != null) return;
      unawaited(ref.read(notificationsProvider.notifier).loadMore());
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(notificationsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  void _open(NotificationItem item) {
    unawaited(ref.read(notificationsProvider.notifier).markRead(item));
    final route = notificationRoute(item, ref.read(sessionProvider));
    if (route == null) return;
    // Pastki menyu bo'limi (buyurtmalar, so'rovlar, chatlar ro'yxati) — `go`:
    // shu sahifa ustiga `push` qilinsa router buziladi.
    if (Routes.isTabRoot(route)) {
      context.go(route);
    } else {
      unawaited(context.push(route));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final filter = ref.watch(notificationFilterProvider);
    final current = ref.watch(notificationsProvider);
    // Filtr almashdi (qayta yuklash): yangi sahifa kelguncha eski filtrning
    // qatorlari emas, "yuklanmoqda" ko'rsatiladi (web ham shunday).
    final value = current.isReloading ? const AsyncLoading<NotificationsPage>() : current;
    final page = value.value;
    final server = ref.watch(notificationCountsProvider).value;
    // Ro'yxat to'liq yuklangan va qidirilmayapti — o'qilganlar nishonda qolmasin.
    final counts = server == null || page == null || current.isReloading
        ? server
        : server.withLoaded(
            [for (final i in page.items) (category: i.category, read: i.read)],
            complete: !page.hasMore,
            shown: filter.category,
          );
    // Qidiruv (w3-account): yuklanganlar ichida, serverga yuborilmaydi.
    final query = ref.watch(notificationSearchProvider);
    // Hech narsa yo'q va qidirilmayapti — qidiruv maydoni ham kerak emas.
    final searchable = query.isNotEmpty || !(value.hasValue && value.requireValue.items.isEmpty);
    final hasUnread = value.value?.hasUnread ?? false;
    final emptyText = filter.category != null ? l.notificationsNoMatch : l.notificationsEmpty;
    // Matnning birinchi qatori — sarlavha, qolgani — izoh.
    final emptyLines = emptyText.split('\n');

    return Scaffold(
      appBar: AppBar(
        // Nom "…" bilan kesilmaydi (kirill, tor ekran, katta matn) — biroz kichrayadi.
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(l.notificationsTitle, maxLines: 1),
        ),
        actions: [
          if (hasUnread)
            IconButton(
              tooltip: filter.allCategories ? l.notificationsMarkAll : l.notificationsMarkShown,
              onPressed: () => ref.read(notificationsProvider.notifier).markAllShown(),
              icon: const Icon(AppIcons.checks),
            ),
          IconButton(
            tooltip: l.notificationsSettings,
            onPressed: () => context.push(Routes.settingsNotifications),
            icon: const Icon(AppIcons.settings),
          ),
          const HelpAction(),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          NotificationFilterBar(
            selected: filter.category,
            counts: counts,
            onSelected: (c) => ref.read(notificationFilterProvider.notifier).setCategory(c),
          ),
          if (searchable) const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 8), child: NotificationSearchField()),
          // Bo'lim almashganda ro'yxat silliq almashadi (eski so'nadi, yangisi — skelet, keyin
          // ma'lumot — pastdan ko'tariladi); bir bo'lim ichida yangilanish — joyida.
          Expanded(
            child: FilterSwitcher(
              filterKey: filter.category,
              child: AsyncView<NotificationsPage>(
                value: value,
                onRetry: () => ref.invalidate(notificationsProvider),
                loading: const NotificationsSkeleton(),
                isEmpty: (page) => page.items.isEmpty,
                empty: RefreshIndicator.adaptive(
                  onRefresh: _refresh,
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: EmptyView(
                          icon: AppIcons.duoBell,
                          title: emptyLines.length > 1 ? emptyLines.first.replaceFirst(RegExp(r'\.$'), '') : null,
                          message: emptyLines.length > 1 ? emptyLines.skip(1).join('\n') : emptyText,
                        ),
                      ),
                    ),
                  ),
                ),
                data: (page) => _list(page, query),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(NotificationsPage page, String query) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final searching = query.trim().isNotEmpty;
    final items = notificationsMatching(l, page.items, query);
    // Yuklanganlar ichida mos yo'q va boshqa sahifa ham yo'q — "topilmadi".
    if (searching && items.isEmpty && !page.hasMore) {
      return RefreshIndicator.adaptive(
        onRefresh: _refresh,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: const NotificationSearchEmpty(),
            ),
          ),
        ),
      );
    }
    final groups = groupNotificationsByDay(items);
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        itemCount: groups.length + (page.hasMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i < groups.length) {
            final g = groups[i];
            final group = Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 20),
              child: NotificationDayGroup(
                label: notificationDayLabel(l, g.day, lang, now),
                items: g.items,
                onOpen: _open,
              ),
            );
            // Birinchi kunlar ketma-ket yumshoq paydo bo'ladi.
            return KeyedSubtree(
              key: ValueKey(g.day),
              child: i < 6
                  ? FadeSlideIn(
                      delay: Duration(milliseconds: 40 * i),
                      child: group,
                    )
                  : group,
            );
          }
          final theme = Theme.of(context);
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              children: [
                // Qidiruv faqat yuklanganlar ichida — ko'proq yuklash ham mumkin.
                if (searching) ...[
                  Text(
                    l.notificationsSearchLoadedOnly,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                ],
                Center(
                  child: page.loadingMore
                      ? const SizedBox.square(
                          dimension: 26,
                          child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
                        )
                      : TextButton.icon(
                          onPressed: () => ref.read(notificationsProvider.notifier).loadMore(),
                          icon: Icon(page.moreError != null ? AppIcons.refresh : AppIcons.arrowDown, size: 18),
                          label: Text(page.moreError != null ? l.commonRetry : l.commonLoadMore),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
