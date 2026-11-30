import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_state.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_tools.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_skeleton.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_compact.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_empty_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_search_field.dart';

/// Buyurtmalar filtri: hammasi (kirishda tanlangan) / yangi (javob
/// kutilmoqda) / faol / yakunlangan.
enum SellerOrdersFilter { all, fresh, active, done }

/// Advokat/yurist "Buyurtmalar" tabi (2026-11-21, v3 "A" — mijozning
/// tasdiqlangan Buyurtmalar sahifasi naqshida):
///
/// - Sarlavha "Buyurtmalar", o'ngda "Xabarlar" ([ChatsButton]) va
///   bildirishnomalar.
/// - Bitta qator kapsula filtr ([CapsuleFilterBar]; ikki qavat tab yo'q).
///   Kirishda doim «Hammasi» (2026-11-24, egasi: "buyurtmalar pagega
///   kirganda avtomatik filtr yonishi kerak emas — hammasini ko'rsatsin"):
///   bitta ro'yxat — avval javob kutayotganlar (qaror kartalari), keyin
///   faol ishlar, oxirida yakunlanganlar (ixcham; bekor qilinganlar alohida
///   kichik guruhda), har guruh sarlavhasida son. Filtr almashganda ro'yxat
///   silliq almashadi ([FilterSwitcher]).
///   - "Yangi · N" — javob kutayotgan biriktirishlar va takliflar: bitta
///     navbat ([answerQueueProvider]), id bo'yicha bir martadan; avval javob
///     berish mumkinlari (muddat bo'yicha), keyin muddati o'tganlari, oxirida
///     hozirgina javob berilganlari; karta — bosh sahifadagi yangi buyurtma
///     kartasining o'zi ([DecisionCard]). N — "Buyurtmalar" nishoni va bosh
///     sahifa bilan bitta son ([pendingAnswerCountProvider]). Hali
///     rasmiylashtirilayotganlari bu yerga kirmaydi.
///   - "Faol" — ochiq buyurtmalar ([activeOrderCases] — bosh sahifadagi
///     "Jarayondagi ishlar" bilan bitta qoida): advokat yo'li (Qabul →
///     Boshlash → Bajarish → Topshirish), holat qatori va sanoq, bitta amal
///     ([sellerCaseAction]). Advokatdan amal kutilayotganlari birinchi,
///     keyin topshirish muddati bo'yicha.
///   - "Yakunlangan" — ixcham qatorlar ([SellerOrderCompact]).
/// - Tepada qidiruv (2026-11-23, web `MarketOrders`): xizmat, ISH raqami,
///   mijoz — uchala ro'yxatda; "Yakunlangan" ichida bekor qilinganlar alohida
///   guruhda ("Bekor qilinganlar · N"). Sarlavhada TH AI — "navbatni ko'rib
///   chiqish" (`lawyer_work_queue`).
/// - Tezkor so'rovlar, hujjat so'rovlari va "Mening ishlarim" bu yerda emas —
///   alohida sahifalar (bosh sahifa to'ri va yon menyudan).
/// - Havolalar (`?section=`) — faqat ular filtrni oldindan tanlaydi: `new` /
///   `offers` — "Yangi", `active` / `orders` — "Faol", `done` — "Yakunlangan"
///   (`urgent` va `documents` ni
///   router alohida sahifalarga yo'naltiradi). Havola bir marta qo'llanadi,
///   keyin yo'l parametrsiz holatga qaytadi — keyingi havola ham ishlaydi.
/// - Yashirin bo'lim so'ralmaydi: takliflar faqat `opportunities` ochiq va
///   `accept_orders` bo'lsa; tasdiqlanmagan hisobda hech narsa yuklanmaydi
///   (tab menyuda qulfli; bu yerga tushib qolsa — tasdiq yo'li).
/// - Pastga tortib yangilanadi; ro'yxatlar pastga yetganda keyingi sahifa.
///   iOS 26 shisha menyusi ostida ro'yxat pastidan joy qoladi.
///
/// Web: `portal/advocate/marketplace-orders`, `opportunities` (va
/// `portal/lawyer/*` dagi tenglari).
class RequestsScreen extends ConsumerStatefulWidget {
  const RequestsScreen({super.key});

  /// Havoladagi bo'lim → filtr (eski qiymatlar ham); null — noma'lum.
  static SellerOrdersFilter? filterOf(String section) => switch (section) {
    Routes.sectionNew || Routes.sectionOffers => SellerOrdersFilter.fresh,
    Routes.sectionActive || Routes.sectionOrders => SellerOrdersFilter.active,
    Routes.sectionDone => SellerOrdersFilter.done,
    _ => null,
  };

  @override
  ConsumerState<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends ConsumerState<RequestsScreen> {
  SellerOrdersFilter _filter = SellerOrdersFilter.all;
  bool _linkPending = false;
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkLink();
  }

  /// Havoladagi filtr (`?section=`, [Routes.sellerRequestsAt] — bildirishnoma,
  /// bosh sahifa yoki tezkor menyudan) tanlanadi, keyin yo'l tozalanadi.
  void _checkLink() {
    String section;
    try {
      section = GoRouterState.of(context).uri.queryParameters['section'] ?? '';
    } catch (_) {
      return;
    }
    if (section.isEmpty) return;
    final f = RequestsScreen.filterOf(section);
    if (f != null) _filter = f;
    if (_linkPending) return;
    _linkPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _linkPending = false;
      if (mounted) context.go(Routes.sellerRequests);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final limited = ref.watch(sessionProvider.select((s) => s.sellerLimited));
    AppBar appBar([String aiRoute = '']) => AppBar(
      centerTitle: false,
      title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.shellRequests, maxLines: 1)),
      actions: [
        if (aiRoute.isNotEmpty) WorkAiButton(route: aiRoute, compact: true, tooltip: l.aiWorkQueueAi),
        const ChatsButton(),
        const NotificationBell(),
        const HelpAction(),
        const SizedBox(width: 4),
      ],
    );
    if (limited) return Scaffold(appBar: appBar(), body: const _Locked());
    final queue = ref.watch(answerQueueProvider(AnswerQueueScope.home));
    // Bosh sahifadagi "Yangi buyurtmalar · N" va "Buyurtmalar" nishoni bilan bitta son.
    final waiting = ref.watch(pendingAnswerCountProvider);
    final orders = ref.watch(sellerOrdersProvider);
    final viewer = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final s = orders.value;
    final query = _query.trim();
    final searching = query.isNotEmpty;
    final items = [
      for (final o in s?.items ?? const <SellerOrder>[])
        if (!searching || sellerOrderMatches(o, query)) o,
    ];
    // Bosh sahifadagi "Jarayondagi ishlar" bilan bitta qoida.
    final active = activeOrderCases(items, viewer);
    final finished = [
      for (final o in items)
        if (SellerOrderCase.of(o) case final c when c.finished) c,
    ];
    // "Yakunlangan" ichida: avval yakunlanganlar, keyin bekor qilinganlar (alohida guruh).
    final done = finished.where((c) => c.kind != SellerOrderKind.cancelled).toList();
    final cancelled = finished.where((c) => c.kind == SellerOrderKind.cancelled).toList();
    final fresh = searching ? queue.items.where((i) => _newMatches(i, query)).toList() : queue.items;
    // Sonlar faqat butun ro'yxat yuklanganda (keyingi sahifa bo'lsa — noto'g'ri bo'lardi).
    final complete = s != null && !s.hasMore;
    final freshCount = searching ? fresh.where((i) => i.waiting).length : waiting;
    final bar = CapsuleFilterBar<SellerOrdersFilter>(
      value: _filter,
      onChanged: (f) => setState(() => _filter = f),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      semanticLabel: l.shellRequests,
      items: [
        // 2026-11-27 (B3): son faqat "Yangi"da — javob kutayotganlar (harakat kerak). Boshqa sonlar joy
        // egallab, 393 pt'da to'rtinchi kapsulani ekrandan chiqarib qo'yardi.
        CapsuleFilter(value: SellerOrdersFilter.all, label: l.commonAll),
        CapsuleFilter(value: SellerOrdersFilter.fresh, label: l.sellerWorkStageNew, count: freshCount),
        CapsuleFilter(value: SellerOrdersFilter.active, label: l.sellerWorkStageActive),
        CapsuleFilter(value: SellerOrdersFilter.done, label: l.sellerWorkStageCompleted),
      ],
    );
    final Widget pane = switch (_filter) {
      SellerOrdersFilter.all => _AllPane(
        queue: queue,
        fresh: fresh,
        value: orders,
        active: active,
        done: done,
        cancelled: cancelled,
        viewer: viewer,
        searching: searching,
        onRefresh: _refreshNew,
      ),
      SellerOrdersFilter.fresh => _NewPane(queue: queue, items: fresh, searching: searching, onRefresh: _refreshNew),
      SellerOrdersFilter.active => _CasesPane(
        value: orders,
        cases: active,
        filter: _filter,
        viewer: viewer,
        searching: searching,
        onRefresh: _refreshOrders,
      ),
      SellerOrdersFilter.done => _CasesPane(
        value: orders,
        cases: done,
        cancelled: cancelled,
        filter: _filter,
        viewer: viewer,
        searching: searching,
        onRefresh: _refreshOrders,
      ),
    };
    final shown = switch (_filter) {
      SellerOrdersFilter.all => fresh.length + active.length + finished.length,
      SellerOrdersFilter.fresh => fresh.length,
      SellerOrdersFilter.active => active.length,
      SellerOrdersFilter.done => finished.length,
    };
    final aiRoute = lawyerAiAboutRoute(
      pageId: 'lawyer_work_queue',
      context: {
        'label': l.shellRequests,
        'status_filter': switch (_filter) {
          SellerOrdersFilter.all => 'all',
          SellerOrdersFilter.fresh => 'pending',
          SellerOrdersFilter.active => 'active',
          SellerOrdersFilter.done => 'completed',
        },
        if (complete) 'count': shown,
      },
    );
    return Scaffold(
      appBar: appBar(aiRoute),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: WorkSearchBar(
              controller: _search,
              hints: l.aiWorkSearchOrders,
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          // Qator ekran chetigacha suriladi (sig'masa — chetlari so'nadi), ikkinchi qatorga tushmaydi.
          Padding(padding: const EdgeInsets.only(bottom: 8), child: bar),
          Expanded(
            child: FilterSwitcher(filterKey: _filter, child: pane),
          ),
        ],
      ),
    );
  }

  /// "Yangi" qidiruvi: xizmat, ISH raqami va mijoz.
  static bool _newMatches(AnswerItem i, String query) =>
      workMatches([i.title, i.order?.workId ?? '', i.clientName].join(' '), query);

  /// "Yangi": biriktirishlar, takliflar (ko'rinsa) va kabinet (tab nishoni —
  /// shu yerdan) qayta o'qiladi. Ro'yxat ko'rinib turgan bo'lsa, xato —
  /// qisqa xabar.
  Future<void> _refreshNew() async {
    final offers = ref.read(sessionProvider.select((s) => visibleWorkSections(s).contains(WorkSection.offers)));
    final sessionNotifier = ref.read(sessionProvider.notifier);
    try {
      await Future.wait([
        ref.read(sellerOrdersProvider.notifier).refresh(),
        if (offers) ref.read(offersProvider.notifier).refresh(),
        sessionNotifier.reloadSellerAccess().then((_) {}),
      ]);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _refreshOrders() async {
    try {
      await ref.read(sellerOrdersProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }
}

/// Tasdiqlanmagan hisob: buyurtmalar yopiq, tasdiq yo'li (hech narsa
/// so'ralmaydi). Odatda tab menyuda qulfli — bu yerga havola orqali
/// tushilsa.
class _Locked extends StatelessWidget {
  const _Locked();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyView(
      icon: AppIcons.duoLock,
      title: l.sellerV3KitLockOrdersTitle,
      message: l.sellerV3KitLockOrdersText,
      action: WideButton(
        label: l.sellerKitMenuVerify,
        icon: AppIcons.shieldCheck,
        onPressed: () => openRoute(context, Routes.onboarding),
      ),
    );
  }
}

/// "Yangi": javob kutayotgan biriktirishlar va takliflar — qaror kartalari.
class _NewPane extends ConsumerWidget {
  const _NewPane({required this.queue, required this.items, required this.searching, required this.onRefresh});

  final AnswerQueue queue;

  /// Qidiruvdan o'tgan qatorlar.
  final List<AnswerItem> items;
  final bool searching;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      if (searching && queue.items.isNotEmpty) {
        final l = AppLocalizations.of(context);
        return _SearchEmpty(onRefresh: onRefresh, text: l.aiWorkEmptyFiltered);
      }
      if (queue.loading) return const SellerCaseListSkeleton();
      if (queue.error != null) {
        return ErrorView(
          error: queue.error,
          onRetry: () {
            ref.invalidate(sellerOrdersProvider);
            ref.invalidate(offersProvider);
          },
        );
      }
      return _NoNewOrders(onRefresh: onRefresh);
    }
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final item = items[i];
          final card = Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DecisionCard(
              key: ValueKey('${item.source.name}-${item.id}'),
              item: item,
              dense: true,
              // Muddat o'tdi — buyurtmani operator boshqaradi: ro'yxat yangilanadi.
              onExpired: () => unawaited(ref.read(sellerOrdersProvider.notifier).refresh().catchError((_) {})),
            ),
          );
          return i < 6
              ? FadeSlideIn(
                  delay: Duration(milliseconds: 40 * i),
                  child: card,
                )
              : card;
        },
      ),
    );
  }
}

/// Yangi buyurtma yo'q: jonli belgi, izoh va "Xizmatlarimni ochish" (mijozga
/// ko'rinmaydigan xizmat — buyurtma yo'q degani). Pastga tortib yangilash
/// shu holatda ham ishlaydi.
class _NoNewOrders extends StatelessWidget {
  const _NoNewOrders({required this.onRefresh, this.title});

  final Future<void> Function() onRefresh;

  /// Sarlavha (null — "Yangi buyurtma yo'q").
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0.0, c.maxHeight - bottom)),
            child: EmptyView(
              icon: AppIcons.inbox,
              title: title ?? l.sellerOrdersNewEmptyTitle,
              message: l.sellerOrdersNewEmptyText,
              action: WideButton(
                label: l.sellerOrdersNewEmptyCta,
                icon: AppIcons.store,
                kind: WideButtonKind.secondary,
                onPressed: () => openRoute(context, Routes.services),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Faol" yoki "Yakunlangan": sahifalangan buyurtmalar.
class _CasesPane extends ConsumerWidget {
  const _CasesPane({
    required this.value,
    required this.cases,
    required this.filter,
    required this.viewer,
    required this.onRefresh,
    this.cancelled = const [],
    this.searching = false,
  });

  final AsyncValue<SellerOrdersState> value;
  final List<SellerOrderCase> cases;

  /// "Yakunlangan" ichidagi bekor qilinganlar (alohida guruh, sarlavhasi bilan).
  final List<SellerOrderCase> cancelled;
  final SellerOrdersFilter filter;
  final String viewer;

  /// Qidiruv yozilgan (bo'sh natija matni — "Filtrga mos ish topilmadi").
  final bool searching;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = value.value;
    if (s == null) {
      if (value.hasError) {
        return ErrorView(error: value.error, onRetry: () => ref.invalidate(sellerOrdersProvider));
      }
      return const SellerCaseListSkeleton();
    }
    final notifier = ref.read(sellerOrdersProvider.notifier);
    // Qatorlar: kartalar, "Yakunlangan"da — "Bekor qilinganlar" sarlavhasi (null) va ular.
    final rows = <SellerOrderCase?>[...cases, if (cancelled.isNotEmpty) null, ...cancelled];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0 && n.metrics.extentAfter < 400 && s.hasMore && !s.loadingMore && s.moreError == null) {
            unawaited(notifier.loadMore());
          }
          return false;
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
          itemCount: rows.length + 1,
          itemBuilder: (context, i) {
            if (i == rows.length) {
              return _Footer(
                empty: rows.isEmpty,
                filter: filter,
                searching: searching,
                loading: s.loadingMore,
                failed: s.moreError != null,
                hasMore: s.hasMore,
                onMore: notifier.loadMore,
              );
            }
            final c = rows[i];
            if (c == null) {
              return Padding(
                key: const ValueKey('cancelled-head'),
                padding: EdgeInsets.only(top: cases.isEmpty ? 0 : 8, bottom: 10, left: 2),
                child: _GroupHead(title: AppLocalizations.of(context).aiWorkCancelledGroup, count: cancelled.length),
              );
            }
            // 2026-11-28: oddiy qatorlar bitta guruh kartasida (iOS ro'yxati) — bosilsa buyurtma sahifasi.
            final first = i == 0 || rows[i - 1] == null;
            final last = i == rows.length - 1 || rows[i + 1] == null;
            final tile = Padding(
              padding: EdgeInsets.only(bottom: last ? 12 : 0),
              child: SellerOrderRow(
                key: ValueKey(c.order.id),
                c: c,
                viewer: viewer,
                first: first,
                last: last,
                onTap: () => openRoute(context, Routes.sellerOrder(c.order.id)),
              ),
            );
            return i < 6
                ? FadeSlideIn(
                    delay: Duration(milliseconds: 40 * i),
                    child: tile,
                  )
                : tile;
          },
        ),
      ),
    );
  }
}

/// Guruh glifi: javob kutayotganlar, faol va yakunlanganlar.
const _freshGlyph = 'assets/images/glyphs/inbox.png';
const _activeGlyph = 'assets/images/statuses/work.png';
const _doneGlyph = 'assets/images/statuses/done.png';

/// «Hammasi» (kirishda): bitta ro'yxat — "Yangi · N" (qaror kartalari),
/// "Faol · N" (ish kartalari, holat qatori va bitta amal), "Yakunlangan · N"
/// (ixcham) va ichida "Bekor qilinganlar · N". Bo'sh guruh chizilmaydi.
/// Buyurtmalar sahifalab yuklanadi (pastga yetganda keyingi sahifa); hech
/// narsa yo'q — izoh va "Xizmatlarimni ochish"; qidiruvga mos yo'q — glifli
/// karta.
class _AllPane extends ConsumerWidget {
  const _AllPane({
    required this.queue,
    required this.fresh,
    required this.value,
    required this.active,
    required this.done,
    required this.cancelled,
    required this.viewer,
    required this.searching,
    required this.onRefresh,
  });

  final AnswerQueue queue;

  /// Qidiruvdan o'tgan javob kutayotganlar (navbat tartibida).
  final List<AnswerItem> fresh;
  final AsyncValue<SellerOrdersState> value;
  final List<SellerOrderCase> active;
  final List<SellerOrderCase> done;
  final List<SellerOrderCase> cancelled;
  final String viewer;
  final bool searching;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = value.value;
    final nothing = fresh.isEmpty && active.isEmpty && done.isEmpty && cancelled.isEmpty;
    if (nothing) {
      if (s == null || queue.loading) {
        if (value.hasError && s == null) {
          return ErrorView(error: value.error, onRetry: () => ref.invalidate(sellerOrdersProvider));
        }
        return const SellerCaseListSkeleton();
      }
      if (searching) return _SearchEmpty(onRefresh: onRefresh, text: l.aiWorkEmptyFiltered);
      if (!s.hasMore) return _NoNewOrders(onRefresh: onRefresh, title: l.sellerWorkOrdersEmptyTitle);
    }
    final notifier = ref.read(sellerOrdersProvider.notifier);
    // Qatorlar: guruh sarlavhasi yoki karta (dangasa quriladi).
    final rows = <Widget Function(BuildContext context)>[];
    void head(String title, int count, String? image, {bool first = false}) => rows.add(
      (_) => Padding(
        padding: EdgeInsets.fromLTRB(2, first ? 2 : 10, 2, 10),
        child: WorkGroupHead(title: title, count: count, image: image),
      ),
    );
    // 2026-11-28 (egasi: "tak tugi bilan" qaytadan): yangi buyurtmalar — ixcham kartalar (nom va sanoq bir
    // qatorda, kichik tugmalar), faol va yakunlanganlar — oddiy qatorlar guruh kartasida.
    if (fresh.isNotEmpty) {
      head(l.sellerWorkStageNew, fresh.length, _freshGlyph, first: true);
      for (final item in fresh) {
        rows.add(
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DecisionCard(
              key: ValueKey('${item.source.name}-${item.id}'),
              item: item,
              dense: true,
              onExpired: () => unawaited(ref.read(sellerOrdersProvider.notifier).refresh().catchError((_) {})),
            ),
          ),
        );
      }
    }
    void group(List<SellerOrderCase> list) {
      for (final (i, c) in list.indexed) {
        final last = i == list.length - 1;
        rows.add(
          (context) => Padding(
            padding: EdgeInsets.only(bottom: last ? 12 : 0),
            child: SellerOrderRow(
              key: ValueKey(c.order.id),
              c: c,
              viewer: viewer,
              first: i == 0,
              last: last,
              onTap: () => openRoute(context, Routes.sellerOrder(c.order.id)),
            ),
          ),
        );
      }
    }

    if (active.isNotEmpty) {
      head(l.sellerWorkStageActive, active.length, _activeGlyph, first: rows.isEmpty);
      group(active);
    }
    if (done.isNotEmpty || cancelled.isNotEmpty) {
      head(l.sellerWorkStageCompleted, done.length + cancelled.length, _doneGlyph, first: rows.isEmpty);
      group(done);
      if (cancelled.isNotEmpty) {
        head(l.aiWorkCancelledGroup, cancelled.length, null, first: rows.isEmpty);
        group(cancelled);
      }
    }
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (s != null && n.depth == 0 && n.metrics.extentAfter < 400 && s.hasMore && !s.loadingMore) {
            if (s.moreError == null) unawaited(notifier.loadMore());
          }
          return false;
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
          itemCount: rows.length + 1,
          itemBuilder: (context, i) {
            if (i == rows.length) {
              // Buyurtmalar hali yuklanmoqda (takliflar tayyor) yoki keyingi sahifa.
              return _Footer(
                empty: false,
                filter: SellerOrdersFilter.all,
                searching: searching,
                loading: s == null ? value.isLoading : s.loadingMore,
                failed: s == null ? value.hasError : s.moreError != null,
                hasMore: s?.hasMore ?? false,
                onMore: () => s == null ? ref.invalidate(sellerOrdersProvider) : notifier.loadMore(),
              );
            }
            final tile = rows[i](context);
            return i < 8
                ? FadeSlideIn(
                    delay: Duration(milliseconds: 35 * i),
                    child: tile,
                  )
                : tile;
          },
        ),
      ),
    );
  }
}

/// Ro'yxat oxiri: filtrda buyurtma yo'qligi, keyingi sahifa yuklanishi yoki xatosi.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.empty,
    required this.filter,
    required this.searching,
    required this.loading,
    required this.failed,
    required this.hasMore,
    required this.onMore,
  });

  final bool empty;
  final SellerOrdersFilter filter;
  final bool searching;
  final bool loading;
  final bool failed;
  final bool hasMore;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Filtrda buyurtma yo'q — glifli karta (yolg'iz matn emas).
        if (empty)
          WorkEmptyCard(
            icon: searching ? AppIcons.search : null,
            image: searching ? null : (filter == SellerOrdersFilter.done ? _doneGlyph : _activeGlyph),
            text: searching
                ? l.aiWorkEmptyFiltered
                : (filter == SellerOrdersFilter.done ? l.sellerOrdersDoneEmpty : l.sellerOrdersActiveEmpty),
          ),
        if (failed || (empty && hasMore))
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onMore,
              icon: Icon(failed ? AppIcons.refresh : AppIcons.arrowDown, size: 18),
              label: Text(failed ? l.commonRetry : l.commonLoadMore),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Ro'yxat ichidagi guruh sarlavhasi: "Bekor qilinganlar · 3" (soni
/// bo'linmas bo'shliq bilan yopishadi).
class _GroupHead extends StatelessWidget {
  const _GroupHead({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Text(
        '$title\u00A0· $count',
        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// Qidiruvga mos yangi buyurtma yo'q: jonli lupa va izoh (pastga tortib
/// yangilash ishlaydi).
class _SearchEmpty extends StatelessWidget {
  const _SearchEmpty({required this.onRefresh, required this.text});

  final Future<void> Function() onRefresh;
  final String text;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
        children: [WorkEmptyCard(icon: AppIcons.search, text: text)],
      ),
    );
  }
}
