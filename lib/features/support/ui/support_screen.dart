import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/business_hours_provider.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_meta_provider.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_search.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_ticket_group.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_paging.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_state.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_contact_card.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_labels.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_list_skeleton.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_search_field.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_ticket_tile.dart';

/// Yordam markazi (hamma rol uchun): tepada qo'ng'iroq markazi kartasi (ish
/// vaqti belgisi va «Qo'ng'iroq qilish», 2026-11-23), suhbatlar ichida
/// qidiruv, mening suhbatlarim — faollari tepada, yakunlanganlari pastda (har
/// bo'lim alohida sahifalanadi); tortib yangilash; pastda "Yangi suhbat".
class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (!_scroll.hasClients || _scroll.position.extentAfter >= 400) return;
      // Pastga yetganda — oxirgi bo'limning keyingi sahifasi. Xatodan keyin
      // avtomatik qayta urinilmaydi — bo'lim ostidagi tugma bilan.
      final s = ref.read(supportTicketsProvider).value;
      if (s == null) return;
      final group = s.tailGroup;
      final p = s.pageOf(group);
      if (!p.hasMore || p.loadingMore || p.moreError != null) return;
      unawaited(ref.read(supportTicketsProvider.notifier).loadMore(group));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    // Ish vaqti ham yangilanadi (xato bermaydi — zaxira jadval).
    ref.invalidate(businessHoursProvider);
    try {
      await ref.read(supportTicketsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  void _open(SupportTicket t) => unawaited(context.push(Routes.supportTicket(t.id)));

  void _create() => unawaited(context.push(Routes.supportNew));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.supportTitle)),
      body: AsyncView<SupportTicketsState>(
        value: ref.watch(supportTicketsProvider),
        onRetry: () => ref.invalidate(supportTicketsProvider),
        loading: const SupportListSkeleton(),
        isEmpty: (s) => s.isEmpty,
        empty: RefreshIndicator.adaptive(
          onRefresh: _refresh,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 36),
                child: Column(
                  children: [
                    const SupportContactCard(),
                    EmptyView(icon: AppIcons.duoSupport, title: l.supportEmptyTitle, message: l.supportEmptyText),
                  ],
                ),
              ),
            ),
          ),
        ),
        data: _list,
      ),
      bottomNavigationBar: SupportBottomBar(
        child: AppButton(label: l.supportNewChat, icon: AppIcons.add, onPressed: _create),
      ),
    );
  }

  Widget _list(SupportTicketsState s) {
    final l = AppLocalizations.of(context);
    final meta = ref.watch(supportMetaProvider).value;
    // Qidiruv — faqat yuklangan suhbatlar ichida (web `SupportHub`).
    final query = ref.watch(supportSearchProvider);
    final searching = query.trim().isNotEmpty;
    bool matches(SupportTicket t) =>
        supportTicketMatches(t, query, categoryLabel: supportCategoryLabel(l, t.category, meta: meta));
    final active = searching ? s.active.where(matches).toList() : s.active;
    final closed = searching ? s.closed.where(matches).toList() : s.closed;
    final showActive = searching ? active.isNotEmpty : s.showsActive;
    final showClosed = searching ? closed.isNotEmpty : s.showsClosed;
    var shown = 0;
    // Birinchi kartalar ketma-ket yumshoq paydo bo'ladi (ko'pi bilan 6 ta).
    Widget appear(Widget child) {
      final i = shown++;
      return i < 6
          ? FadeSlideIn(
              delay: Duration(milliseconds: 40 * i),
              child: child,
            )
          : child;
    }

    Widget tile(SupportTicket t) => Padding(
      key: ValueKey('support-${t.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: appear(SupportTicketTile(ticket: t, meta: meta, onTap: () => _open(t))),
    );

    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const SupportContactCard(),
          const SizedBox(height: 14),
          const SupportSearchField(),
          const SizedBox(height: 14),
          if (searching && !showActive && !showClosed)
            EmptyView(
              icon: AppIcons.duoSearch,
              title: l.supportSearchEmptyTitle,
              message: l.supportSearchEmptyText,
              action: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: ref.read(supportSearchProvider.notifier).clear,
                child: Text(l.supportSearchClear),
              ),
            ),
          // Har bo'lim o'zi sahifalanadi: "Yana yuklash" shu bo'lim ostida.
          if (showActive) ...[
            SectionHeader(title: l.supportActiveSection),
            for (final t in active) tile(t),
            if (s.activePage.hasMore) _more(l, SupportTicketGroup.active, s.activePage),
          ],
          if (showClosed) ...[
            SectionHeader(
              title: l.supportClosedSection,
              padding: EdgeInsets.only(top: showActive ? 10 : 0, bottom: 10),
            ),
            for (final t in closed) tile(t),
            if (s.closedPage.hasMore) _more(l, SupportTicketGroup.closed, s.closedPage),
          ],
        ],
      ),
    );
  }

  /// Bo'lim ostidagi "Yana yuklash" (xatodan keyin — "Qayta urinish").
  Widget _more(AppLocalizations l, SupportTicketGroup group, SupportTicketsPaging p) => Padding(
    key: ValueKey('support-more-${group.name}'),
    padding: const EdgeInsets.only(top: 2, bottom: 8),
    child: Center(
      child: p.loadingMore
          ? const SizedBox.square(
              dimension: 26,
              child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
            )
          : TextButton.icon(
              onPressed: () => ref.read(supportTicketsProvider.notifier).loadMore(group),
              icon: Icon(p.moreError != null ? AppIcons.refresh : AppIcons.arrowDown, size: 18),
              label: Text(p.moreError != null ? l.commonRetry : l.commonLoadMore),
            ),
    ),
  );
}
