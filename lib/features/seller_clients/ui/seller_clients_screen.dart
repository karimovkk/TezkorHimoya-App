import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_access.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_groups.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/seller_clients_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_nav.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_action_rows.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_page_title.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_tile.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/clients_empty_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/clients_locked_view.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/clients_search_field.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/clients_skeleton.dart';

/// "Mijozlar" — advokat/yuristning mijozlar bazasi (`GET /lawyers/me/clients`):
/// Tezkor Himoya buyurtmalaridan kelgan va o'zi qo'shgan mijozlar bir joyda.
///
/// Tepada qidiruv (ism yoki telefon; yo'riqnoma maydonga sig'adigan variant)
/// va kapsula filtr — doim BITTA qator: Hammasi · Faol · So'nggi ·
/// Ziddiyatli (sonlari bilan); kirishda «Hammasi» tanlangan (avtomatik filtr
/// yo'q). Filtr almashganda ro'yxat silliq almashadi ([SliverFilterSwitcher]).
/// "Ziddiyatni tekshirish" — glifli karta, keyin mijoz kartalari
/// ([ClientTile] — bosilsa mijoz kartasi). Bo'sh holat — glifli karta.
/// Pastda bitta ko'k "Mijoz qo'shish" (Tezkor Himoyadan tashqari mijoz).
/// Ro'yxat yuklanganda "Fayllarim"dagi mijoz papkalari fonda tekshiriladi
/// ([sellerClientsProvider]).
///
/// Holatlar: skelet, xato ("Qayta urinish"), bo'sh, ma'lumot; tortib
/// yangilash (xato bo'lsa eski ro'yxat qoladi, qisqa xabar). Tasdiqlanmagan
/// hisob — qulf va "Tasdiqdan o'tish" (so'rov yuborilmaydi); 403 — "bo'lim
/// yopilgan". Tinch turganda kadr yo'q.
///
/// Web: `components/portal/ClientsPanel.tsx`, `desk/apps/ClientsApp.tsx`.
class SellerClientsScreen extends ConsumerWidget {
  const SellerClientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final (open, limited) = ref.watch(sessionProvider.select((s) => (ClientAccess.open(s), s.sellerLimited)));
    if (open) return const _Clients();
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: ClientPageTitle(l.sellerClientsTitle)),
      body: ClientsLockedView(limited: limited),
    );
  }
}

class _Clients extends ConsumerStatefulWidget {
  const _Clients();

  @override
  ConsumerState<_Clients> createState() => _ClientsState();
}

class _ClientsState extends ConsumerState<_Clients> {
  final _search = TextEditingController();
  ClientGroup _group = ClientGroup.all;
  String _query = '';
  bool _adding = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(sellerClientsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _add() async {
    if (_adding) return;
    _adding = true;
    try {
      final saved = await SellerClientsNav.openForm(context);
      if (!saved || !mounted) return;
      showSnack(context, AppLocalizations.of(context).sellerClientsAdded);
      await _refresh();
    } finally {
      _adding = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(sellerClientsProvider);
    final list = value.value;
    final Widget body;
    var canAdd = true;
    if (list == null) {
      final error = value.error;
      if (value.hasError && error is ApiError && error.isForbidden) {
        canAdd = false;
        body = const ClientsLockedView(limited: false);
      } else if (value.hasError) {
        body = ErrorView(error: error, onRetry: () => ref.invalidate(sellerClientsProvider));
      } else {
        body = const ClientsSkeleton();
      }
    } else {
      body = _list(context, list);
    }
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: ClientPageTitle(l.sellerClientsTitle),
        actions: [
          // Ziddiyatni tekshirish — sarlavhada ixcham (avval ro'yxat ustida katta karta edi).
          // Bo'sh bazada tekshiruv kartasi sahifaning o'zida — sarlavhada takrorlanmaydi.
          if (canAdd && (list?.isNotEmpty ?? false))
            IconButton(
              key: const ValueKey('seller-clients-check'),
              tooltip: l.sellerClientsCheckCta,
              style: IconButton.styleFrom(foregroundColor: cs.primary),
              onPressed: () => SellerClientsNav.openConflictCheck(context),
              icon: const Icon(AppIcons.shieldCheck),
            ),
          const HelpAction(), const SizedBox(width: 4),
        ],
      ),
      body: body,
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              key: const ValueKey('seller-clients-add'),
              tooltip: l.sellerClientsAdd,
              onPressed: _add,
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
              icon: const Icon(AppIcons.personAdd),
              label: Text(l.sellerClientsAdd),
            )
          : null,
    );
  }

  Widget _list(BuildContext context, List<SellerClient> all) {
    final l = AppLocalizations.of(context);
    final shown = ClientGroups.shown(all, _group, _query);
    final searching = _query.trim().isNotEmpty;
    final check = ClientActionRows(
      rows: [
        ClientActionRow(
          key: const ValueKey('seller-clients-check'),
          icon: AppIcons.shieldCheck,
          title: l.sellerClientsCheckCta,
          subtitle: l.sellerClientsCheckCtaLead,
          onTap: () => SellerClientsNav.openConflictCheck(context),
        ),
      ],
    );
    const side = EdgeInsets.symmetric(horizontal: 16);
    // Pastdagi "Mijoz qo'shish" tugmasi oxirgi qatorni yopmasin.
    final bottom = 96 + MediaQuery.paddingOf(context).bottom;
    final List<Widget> slivers;
    if (all.isEmpty) {
      slivers = [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottom),
          sliver: SliverList.list(
            children: [
              FadeSlideIn(
                child: ClientsEmptyCard(
                  key: const ValueKey('seller-clients-empty'),
                  icon: AppIcons.duoUsers,
                  title: l.sellerClientsEmptyTitle,
                  text: l.sellerClientsEmptyText,
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(delay: const Duration(milliseconds: 60), child: check),
            ],
          ),
        ),
      ];
    } else {
      final Widget? empty = shown.isNotEmpty
          ? null
          : ClientsEmptyCard(
              key: ValueKey('seller-clients-empty-${searching ? 'search' : _group.name}'),
              icon: searching ? AppIcons.duoSearch : AppIcons.duoUsers,
              title: searching
                  ? l.sellerClientsNoResults
                  : switch (_group) {
                      ClientGroup.active => l.sellerClientsEmptyActive,
                      ClientGroup.recent => l.sellerClientsEmptyRecent,
                      ClientGroup.conflict => l.sellerClientsEmptyConflict,
                      ClientGroup.all => l.sellerClientsNoResults,
                    },
            );
      slivers = [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          sliver: SliverToBoxAdapter(
            child: ClientsSearchField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              onClear: () => setState(() {
                _search.clear();
                _query = '';
              }),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: CapsuleFilterBar<ClientGroup>(
            padding: side,
            value: _group,
            onChanged: (g) => setState(() => _group = g),
            items: [
              CapsuleFilter(value: ClientGroup.all, label: l.commonAll, count: all.length),
              CapsuleFilter(
                value: ClientGroup.active,
                label: l.sellerClientsFilterActive,
                count: ClientGroups.count(all, ClientGroup.active),
              ),
              CapsuleFilter(value: ClientGroup.recent, label: l.sellerClientsFilterRecent),
              CapsuleFilter(
                value: ClientGroup.conflict,
                label: l.sellerClientsFilterConflict,
                count: ClientGroups.count(all, ClientGroup.conflict),
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, bottom),
          sliver: empty != null
              ? SliverToBoxAdapter(
                  child: FilterSwitcher(filterKey: (_group, searching), child: empty),
                )
              : SliverFilterSwitcher(
                  filterKey: _group,
                  // Ro'yxat katta bo'lishi mumkin — kartalar ekranga kelganda quriladi.
                  sliver: SliverList.builder(itemCount: shown.length, itemBuilder: (context, i) => _tile(shown, i)),
                ),
        ),
      ];
    }
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: CustomScrollView(
        key: const ValueKey('seller-clients-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: slivers,
      ),
    );
  }

  Widget _tile(List<SellerClient> rows, int i) {
    final c = rows[i];
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final last = i == rows.length - 1;
    // Hamma qator bitta oq yumaloq karta ichida (birinchisi — tepa, oxirgisi — past burchaklar).
    final t = Material(
      color: dark ? cs.surfaceContainer : cs.surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(i == 0 ? 18 : 0),
        bottom: Radius.circular(last ? 18 : 0),
      ),
      child: ClientTile(
        key: ValueKey('seller-client-${c.id}'),
        client: c,
        divider: !last,
        onTap: () => SellerClientsNav.openClient(context, c.id),
      ),
    );
    // Birinchi oltitasi navbat bilan yumshoq chiqadi (faqat sahifa ochilganda).
    return i < 6
        ? FadeSlideIn(
            delay: Duration(milliseconds: 40 * i),
            child: t,
          )
        : t;
  }
}
