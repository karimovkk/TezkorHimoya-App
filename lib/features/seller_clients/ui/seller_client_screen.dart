import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folders.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_records.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_work_order.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_access.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_folder_targets.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_work_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/seller_client_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/seller_clients_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_nav.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_action_rows.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_head_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_order_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_page_title.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_records_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_section_title.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_services_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/clients_locked_view.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/clients_skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/profile_action_row.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_section_page.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_hub_grid.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_profile_header.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_notes.dart';

/// Mijoz kartasi (`GET /lawyers/me/clients/{id}`) — shu advokat bilan
/// mijozning hamma narsasi bitta sahifada, bo'limlar bilan (2026-11-24,
/// egasi: "mijoz kartasida faol buyurtma cheklistlari va ishlari — hammasi
/// karta ichidan ko'rib boshqarsa bo'lsin; dizayn sodda"). Avvalgi kapsula filtr (Tarix · Ishlar · …) olib tashlangan:
/// kirishda hech narsa yashirin emas.
///
/// Tepadan pastga:
/// - bosh karta ([ClientHeadCard]: ism, telefon darvozasi, hudud, sanoqlar)
///   va to'qnashuv ehtimoli (bo'lsa);
/// - Telegram'dagi tugmalar ([ProfileActionRow], 2026-11-28): Chat (ko'pi bilan
///   3 ta; xabarlar yopiq bo'lsa — yo'q), Fayllar — "Fayllarim"dagi mijoz papkasi
///   ([clientFoldersProvider]), Hujjat so'rash (platforma mijozi) va
///   Tekshirish (ziddiyat);
/// - "Faol buyurtmalar" — har biri ish kartasi, ichida nazorat ro'yxati
///   (belgilash shu yerda), "Chatni ochish" va "Buyurtmani ochish";
/// - "Tarix" — mijoz bilan voqealar;
/// - "Xizmatlari" — yakunlanganlari bilan;
/// - izoh, keyin ochiladigan kapsulalar: Ishlar, Hujjatlar, Tarix.
///
/// 404 — xato emas: "Bu mijoz bilan ish topilmadi". 403 va tasdiqlanmagan
/// hisob — yopiq ko'rinish (so'rovsiz). Tortib yangilash (karta, buyurtmalar
/// va nazorat ro'yxatlari); tinch turganda kadr yo'q.
///
/// Web: `components/portal/ClientDetailModal.tsx`, `desk/apps/ClientsApp.tsx`
/// (`Card`) — faqat ma'lumot; nazorat ro'yxati — `order/OrderChecklist.tsx`.
class SellerClientScreen extends ConsumerWidget {
  const SellerClientScreen({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final (open, limited) = ref.watch(sessionProvider.select((s) => (ClientAccess.open(s), s.sellerLimited)));
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: ClientPageTitle(l.sellerClientsDetailTitle)),
      body: open ? _Detail(clientId: clientId.trim()) : ClientsLockedView(limited: limited),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.clientId});

  final String clientId;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  /// "Fayllar" bosildi — papka tekshirilmoqda.
  bool _folderBusy = false;

  /// Mijoz papkasi shu karta uchun tekshirildi.
  String _folderChecked = '';

  Future<void> _refresh() async {
    try {
      await ref.read(sellerClientProvider(widget.clientId).notifier).refresh();
      ref.invalidate(clientChecklistProvider);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// Karta ochilganda mijoz papkasi fonda tekshiriladi (bor bo'lsa — topiladi, yo'q — yaratiladi).
  void _checkFolder(ClientDetail d, bool filesOpen) {
    if (!filesOpen || _folderChecked == d.id) return;
    _folderChecked = d.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(clientFoldersProvider.notifier).sync(clients: [ClientFolderTargets.ofDetail(d)]));
    });
  }

  Future<void> _openFiles(ClientDetail d) async {
    if (_folderBusy) return;
    final l = AppLocalizations.of(context);
    setState(() => _folderBusy = true);
    String? id;
    try {
      id = await ref.read(clientFoldersProvider.notifier).folderFor(ClientFolderTargets.ofDetail(d));
    } catch (_) {
      id = null;
    }
    if (!mounted) return;
    setState(() => _folderBusy = false);
    if (id != null && id.isNotEmpty) {
      openRoute(context, Routes.sellerFilesAt(folderId: id));
      return;
    }
    showSnack(context, l.sellerClientsFilesLater);
    openRoute(context, Routes.sellerFiles);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (widget.clientId.isEmpty) return _notFound(l);
    final value = ref.watch(sellerClientProvider(widget.clientId));
    if (!value.hasValue) {
      final error = value.error;
      if (value.hasError && error is ApiError && error.isForbidden) return const ClientsLockedView(limited: false);
      if (value.hasError) {
        return ErrorView(error: error, onRetry: () => ref.invalidate(sellerClientProvider(widget.clientId)));
      }
      return const ClientsSkeleton(detail: true);
    }
    final d = value.value;
    if (d == null) return _notFound(l);
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        key: const ValueKey('seller-client-detail'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 8, 16, 28 + MediaQuery.paddingOf(context).bottom),
        children: _children(context, d),
      ),
    );
  }

  Widget _notFound(AppLocalizations l) => EmptyView(
    key: const ValueKey('seller-client-not-found'),
    icon: AppIcons.duoUsers,
    message: l.sellerClientsNotFound,
  );

  /// Ro'yxatda shu mijozda to'qnashuv belgisi bormi (ro'yxat ochiq bo'lsa; so'rovsiz).
  bool _listedConflict() {
    if (!ref.read(sellerClientsProvider.exists)) return false;
    return ref.read(sellerClientsProvider).value?.any((c) => c.id == widget.clientId && c.hasConflict) ?? false;
  }

  void _openOrder(ClientWorkOrder o) => openRoute(context, Routes.sellerOrder(o.id));

  List<Widget> _children(BuildContext context, ClientDetail d) {
    final notes = ClientNotes.of(situation: d.situation, notes: d.notes);
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(sessionProvider);
    final chatsOpen = ClientAccess.chats(session);
    final filesOpen = ClientAccess.files(session);
    _checkFolder(d, filesOpen);
    final work = ref.watch(clientWorkProvider(widget.clientId));
    final orders = work.value ?? [for (final o in d.orders) ClientWorkOrder.fromBrief(o)];
    final active = [
      for (final o in orders)
        if (o.active) o,
    ];
    final conflict = d.hasConflict || _listedConflict();
    // Chatlar: kartadagi ro'yxat va buyurtmalarning o'z xonalari (2026-11-26, egasi: "ish yakunlangandan keyin
    // ham chatga o'tish bo'lsin" — yakunlangan buyurtma xonasi kartadagi `chats` dan tushib qolishi mumkin).
    final chats = chatsOpen ? _chatsWith(d.chats, orders) : const <ClientChat>[];
    final works = orders.length + d.cases.length;

    // 2026-11-28 (egasi: chatdagi profil kabi — Telegram): profil boshi ostida tugmalar — Chat · Fayllar ·
    // Hujjat so'rash · Tekshirish (avvalgi 2 katta tugma va pastdagi amal qatorlari o'rnida), keyin bo'limlar.
    final quick = <ProfileAction>[
      if (chats.isNotEmpty)
        ProfileAction(
          key: const ValueKey('seller-client-chat'),
          icon: AppIcons.chat,
          label: l.sellerClientsTileChat,
          semanticLabel: l.sellerClientsGoChat,
          onTap: () => _openChat(d, chats),
        ),
      if (filesOpen)
        ProfileAction(
          key: const ValueKey('seller-client-files'),
          icon: AppIcons.folder,
          label: l.sellerClientsFiles,
          semanticLabel: l.sellerClientsGoFiles,
          busy: _folderBusy,
          onTap: () => unawaited(_openFiles(d)),
        ),
      if (d.canRequestDocuments)
        ProfileAction(
          key: const ValueKey('seller-client-request-doc'),
          icon: AppIcons.documentAdd,
          label: l.sellerClientsRequestDoc,
          onTap: () => openRoute(context, Routes.sellerDocRequestsFor(client: d.userId)),
        ),
      ProfileAction(
        key: const ValueKey('seller-client-check'),
        icon: AppIcons.shieldCheck,
        label: l.sellerClientsTileCheck,
        semanticLabel: l.sellerClientsCheckCta,
        onTap: () => unawaited(SellerClientsNav.openConflictCheck(context)),
      ),
    ];
    final tiles = [
      ClientHubTile(
        key: const ValueKey('seller-client-hub-works'),
        glyph: 'assets/images/glyphs/briefcase.png',
        title: l.sellerClientsHubWorks,
        lead: works == 0
            ? l.sellerClientsHubEmpty
            : ClientLabels.join([
                if (d.cases.isNotEmpty) l.sellerClientsCases(d.cases.length),
                if (orders.isNotEmpty) l.sellerClientsOrders(orders.length),
              ]),
        onTap: () => _openWorks(),
      ),
      ClientHubTile(
        key: const ValueKey('seller-client-hub-files'),
        glyph: 'assets/images/services/my_documents.png',
        title: l.sellerClientsFiles,
        lead: l.sellerClientsHubFilesLead,
        onTap: filesOpen ? () => unawaited(_openFiles(d)) : null,
      ),
      ClientHubTile(
        key: const ValueKey('seller-client-hub-checklist'),
        glyph: 'assets/images/glyphs/checklist.png',
        title: l.sellerClientsHubChecklist,
        lead: active.isEmpty ? l.sellerClientsHubEmpty : l.sellerClientsHubActive(active.length),
        onTap: () => _openChecklist(),
      ),
      ClientHubTile(
        key: const ValueKey('seller-client-hub-history'),
        glyph: 'assets/images/glyphs/history.png',
        title: l.sellerClientsTabHistory,
        lead: d.timeline.isEmpty ? l.sellerClientsHubEmpty : l.sellerClientsEventsCount(d.timeline.length),
        onTap: () => _openHistory(),
      ),
      // Mijoz vazifalari (MD 2026-11-26 §1: `client_user_id`) — Vazifalarim shu mijoz bo'yicha.
      ClientHubTile(
        key: const ValueKey('seller-client-hub-tasks'),
        glyph: 'assets/images/glyphs/checklist.png',
        title: l.sellerClientsHubTasks,
        lead: l.sellerClientsHubTasksLead,
        onTap: () => openRoute(context, Routes.sellerTasksAt(clientId: widget.clientId)),
      ),
    ];
    return [
      FadeSlideIn(
        child: ClientProfileHeader(
          detail: d,
          actions: ProfileActionRow(actions: quick),
        ),
      ),
      if (conflict) ...[
        const SizedBox(height: 12),
        StateBar(
          key: const ValueKey('seller-client-conflict'),
          icon: AppIcons.warning,
          title: l.sellerClientsConflictTitle,
          text: l.sellerClientsConflictText,
        ),
      ],
      const SizedBox(height: 16),
      FadeSlideIn(
        delay: const Duration(milliseconds: 100),
        child: ClientHubGrid(tiles: tiles),
      ),
      // Holat tafsilotlari va izoh — alohida maydonlar (eski yozuvda — sarlavhali `notes` dan, [ClientNotes]).
      if (notes.situation.isNotEmpty) ...[
        const SizedBox(height: 20),
        ClientSectionTitle(l.sellerClientsSituation),
        AppCard(
          key: const ValueKey('seller-client-situation'),
          child: Text(notes.situation, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
        ),
      ],
      if (notes.notes.isNotEmpty) ...[
        const SizedBox(height: 20),
        ClientSectionTitle(l.sellerClientsNotes),
        AppCard(
          key: const ValueKey('seller-client-notes'),
          child: Text(notes.notes, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
        ),
      ],
    ];
  }

  /// Chat: bittasi — darhol; bir nechtasi — tanlash oynasi.
  /// Karta chatlari ustiga buyurtma xonalari (id bo'yicha bir marta; eng yangisi birinchi).
  static List<ClientChat> _chatsWith(List<ClientChat> chats, List<ClientWorkOrder> orders) {
    final seen = {for (final c in chats) c.id};
    final extra = [
      for (final o in orders)
        if (o.roomId.isNotEmpty && seen.add(o.roomId))
          ClientChat(id: o.roomId, orderId: o.id, status: o.status, createdAt: o.createdAt),
    ];
    if (extra.isEmpty) return chats;
    final all = [...chats, ...extra];
    final indexed = [for (var i = 0; i < all.length; i++) (i, all[i])];
    indexed.sort((a, b) {
      final x = a.$2.createdAt, y = b.$2.createdAt;
      if (x != null && y != null && x != y) return y.compareTo(x);
      if ((x == null) != (y == null)) return x == null ? 1 : -1;
      return a.$1.compareTo(b.$1);
    });
    return [for (final e in indexed) e.$2];
  }

  void _openChat(ClientDetail d, List<ClientChat> chats) {
    if (chats.length == 1) {
      openRoute(context, Routes.sellerChat(chats.first.id));
      return;
    }
    final l = AppLocalizations.of(context);
    showActionSheet<void>(
      context,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.sellerClientsPickChat,
              style: Theme.of(sheet).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: ClientActionRows(
                  rows: [
                    for (final (i, c) in chats.indexed)
                      ClientActionRow(
                        key: ValueKey('seller-client-chat-${c.id}'),
                        icon: AppIcons.chat,
                        title: _chatLabel(l, d, c, i),
                        onTap: () {
                          Navigator.of(sheet).pop();
                          openRoute(context, Routes.sellerChat(c.id));
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Joriy ma'lumot (bo'lim sahifalari har qurilishda o'qiydi).
  (ClientDetail?, List<ClientWorkOrder>) _data(WidgetRef r) {
    final d = r.watch(sellerClientProvider(widget.clientId)).value;
    final work = r.watch(clientWorkProvider(widget.clientId));
    final orders = work.value ?? [for (final o in d?.orders ?? const <ClientOrder>[]) ClientWorkOrder.fromBrief(o)];
    return (d, orders);
  }

  /// "Ishlari": hamma buyurtmalar (xizmatlari), ishlar va hujjatlar.
  void _openWorks() {
    final l = AppLocalizations.of(context);
    ClientSectionPage.open(
      context,
      title: l.sellerClientsHubWorks,
      onRefresh: _refresh,
      builder: (context, r) {
        final (d, orders) = _data(r);
        if (d == null) return const [];
        final cases = _casesCard(context, d);
        final docs = _documentsCard(context, d);
        final out = <Widget>[
          if (orders.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClientSectionTitle(l.sellerClientsServicesTitle, count: orders.length),
                ClientServicesCard(orders: orders, onOpen: _openOrder),
              ],
            ),
          ?cases,
          ?docs,
        ];
        return out.isEmpty ? [_emptyCard(context, l.sellerClientsHubEmptyWorks)] : out;
      },
    );
  }

  /// "Nazorat ro'yxati": har faol ish — o'z ro'yxati (belgilash shu yerda).
  void _openChecklist() {
    final l = AppLocalizations.of(context);
    ClientSectionPage.open(
      context,
      title: l.sellerClientsHubChecklist,
      onRefresh: () async {
        await _refresh();
        ref.invalidate(clientWorkProvider(widget.clientId));
      },
      builder: (context, r) {
        final (d, orders) = _data(r);
        if (d == null) return const [];
        final work = r.watch(clientWorkProvider(widget.clientId));
        if (!work.hasValue && work.hasError) {
          return [_OrdersError(onRetry: () => r.invalidate(clientWorkProvider(widget.clientId)))];
        }
        if (!work.hasValue) return const [_OrderSkeleton()];
        final chatsOpen = ClientAccess.chats(r.watch(sessionProvider));
        final rooms = {for (final c in d.chats) c.orderId: c.id};
        final active = [
          for (final o in orders)
            if (o.active) o,
        ];
        if (active.isEmpty) return [_emptyCard(context, l.sellerClientsHubEmptyChecklist)];
        return [
          for (final o in active)
            ClientOrderCard(
              key: ValueKey('client-order-${o.id}'),
              order: o,
              onOpenOrder: () => _openOrder(o),
              onOpenChat: _chatFor(o, rooms, chatsOpen),
            ),
        ];
      },
    );
  }

  /// "Tarix" — mijoz bilan voqealar.
  void _openHistory() {
    final l = AppLocalizations.of(context);
    ClientSectionPage.open(
      context,
      title: l.sellerClientsTabHistory,
      onRefresh: _refresh,
      builder: (context, r) {
        final (d, _) = _data(r);
        if (d == null) return const [];
        final history = _historyCard(context, d);
        return history == null ? [_emptyCard(context, l.sellerClientsHubEmptyHistory)] : [history];
      },
    );
  }

  Widget _emptyCard(BuildContext context, String text) => EmptyView(icon: AppIcons.duoEmpty, message: text);

  /// Buyurtma chati (ochiq bo'lsa): buyurtmaning o'z xonasi, bo'lmasa kartadagi chatlardan.
  VoidCallback? _chatFor(ClientWorkOrder o, Map<String, String> rooms, bool chatsOpen) {
    if (!chatsOpen) return null;
    final room = o.canChat ? o.roomId : (rooms[o.id] ?? '');
    if (room.isEmpty) return null;
    return () => openRoute(context, Routes.sellerChat(room));
  }

  /// Ishlar (bo'sh bo'lsa — null).
  Widget? _casesCard(BuildContext context, ClientDetail d) {
    if (d.cases.isEmpty) return null;
    final l = AppLocalizations.of(context);
    final casesOpen = ClientAccess.cases(ref.read(sessionProvider));
    return Column(
      key: const ValueKey('seller-client-cases'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClientSectionTitle(l.sellerClientsTabCases, count: d.cases.length),
        ClientRecordsCard(
          empty: l.sellerClientsTabEmpty,
          rows: [
            for (final c in d.cases)
              ClientRecordRow(
                key: 'c-${c.id}',
                icon: AppIcons.folder,
                title: c.title.isNotEmpty
                    ? serverText(context, c.title)
                    : (c.number.isNotEmpty ? c.number : l.sellerClientsEventCase),
                subtitle: ClientLabels.join([
                  if (c.title.isNotEmpty) c.number,
                  c.stage,
                  ClientLabels.caseStatus(l, c.status),
                  if (c.deadlineAt != null) l.sellerClientsDeadline(formatDate(c.deadlineAt)),
                ]),
                onTap: casesOpen ? () => openRoute(context, Routes.caseDetail(c.id)) : null,
              ),
          ],
        ),
      ],
    );
  }

  /// Hujjatlar (bo'sh bo'lsa — null).
  Widget? _documentsCard(BuildContext context, ClientDetail d) {
    if (d.documents.isEmpty) return null;
    final l = AppLocalizations.of(context);
    return Column(
      key: const ValueKey('seller-client-documents'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClientSectionTitle(l.sellerClientsTabDocuments, count: d.documents.length),
        ClientRecordsCard(
          empty: l.sellerClientsTabEmpty,
          rows: [
            for (final doc in d.documents)
              ClientRecordRow(
                key: 'd-${doc.id}',
                icon: AppIcons.document,
                title: doc.displayTitle.isEmpty ? l.commonUntitled : serverText(context, doc.displayTitle),
                subtitle: ClientLabels.join([ClientLabels.documentStatus(l, doc.status), formatDate(doc.createdAt)]),
              ),
          ],
        ),
      ],
    );
  }

  /// Tarix (bo'sh bo'lsa — null).
  Widget? _historyCard(BuildContext context, ClientDetail d) {
    if (d.timeline.isEmpty) return null;
    final l = AppLocalizations.of(context);
    final session = ref.read(sessionProvider);
    final casesOpen = ClientAccess.cases(session);
    final chatsOpen = ClientAccess.chats(session);
    VoidCallback go(String location) =>
        () => openRoute(context, location);
    return Column(
      key: const ValueKey('seller-client-history'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClientSectionTitle(l.sellerClientsTabHistory, count: d.timeline.length),
        ClientRecordsCard(
          empty: l.sellerClientsTabEmpty,
          rows: [
            for (final (i, e) in d.timeline.indexed)
              ClientRecordRow(
                key: 'h-$i-${e.type}-${e.id}',
                icon: switch (e.type) {
                  'order' || 'marketplace_order' => AppIcons.ordersNav,
                  'case' => AppIcons.folder,
                  'secure_chat' || 'chat' => AppIcons.chat,
                  'manual_client' => AppIcons.personAdd,
                  _ => AppIcons.history,
                },
                title: e.title.isEmpty
                    ? ClientLabels.eventType(l, e.type)
                    : '${ClientLabels.eventType(l, e.type)}: ${serverText(context, e.title)}',
                subtitle: ClientLabels.join([ClientLabels.eventStatus(l, e.type, e.status), formatDate(e.at)]),
                onTap: e.id.isEmpty
                    ? null
                    : switch (e.type) {
                        'order' || 'marketplace_order' => go(Routes.sellerOrder(e.id)),
                        'case' when casesOpen => go(Routes.caseDetail(e.id)),
                        'secure_chat' || 'chat' when chatsOpen => go(Routes.sellerChat(e.id)),
                        _ => null,
                      },
              ),
          ],
        ),
      ],
    );
  }

  /// Bir nechta chatda — har birining nomi (buyurtma yoki ish bo'yicha) va
  /// faol bo'lmasa holati.
  String _chatLabel(AppLocalizations l, ClientDetail d, ClientChat c, int i) {
    final order = d.orders.where((o) => o.id.isNotEmpty && o.id == c.orderId).firstOrNull;
    final kase = d.cases.where((k) => k.id.isNotEmpty && k.id == c.caseId).firstOrNull;
    final title = order != null
        ? serverText(context, order.displayTitle)
        : (kase == null ? '' : serverText(context, kase.title.isNotEmpty ? kase.title : kase.number));
    final base = title.isNotEmpty ? l.sellerClientsChatFor(title) : l.sellerClientsChatNumber(i + 1);
    final status = c.status.trim().toLowerCase();
    return status.isEmpty || status == 'active' ? base : ClientLabels.join([base, ClientLabels.caseStatus(l, status)]);
  }
}

/// Buyurtmalar yuklanmadi: glifli karta va "Qayta urinish".
class _OrdersError extends StatelessWidget {
  const _OrdersError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AppCard(
      key: const ValueKey('seller-client-orders-error'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.sellerClientsOrdersError,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          InlineAction(label: l.commonRetry, icon: AppIcons.refresh, chevron: false, onPressed: onRetry),
        ],
      ),
    );
  }
}

/// Buyurtmalar yuklanmoqda: ish kartasi shaklidagi skelet.
class _OrderSkeleton extends StatelessWidget {
  const _OrderSkeleton();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton(width: 120, height: 14),
        SizedBox(height: 10),
        Skeleton(width: 220, height: 18),
        SizedBox(height: 14),
        Skeleton(height: 44, radius: 12),
        SizedBox(height: 14),
        Skeleton(height: 6, radius: 3),
        SizedBox(height: 14),
        Skeleton(height: 48, radius: 14),
      ],
    ),
  );
}
