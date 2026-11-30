import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_client.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request_opener.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_repository.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_poller.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

/// Ro'yxat filtri.
enum SellerDocFilter { all, pending, sent }

/// Advokat/yurist: mijozlardan so'ralgan hujjatlar (`/s/doc-requests`,
/// `?client=<id>` — bitta mijozniki, `?focus=<id>` — bildirishnomadan).
///
/// Tepada bitta qator filtr kapsulalari (Hammasi · Kutilmoqda · Yuborilgan,
/// soni bilan; kirishda — «Hammasi»; almashganda ro'yxat silliq almashadi —
/// [FilterSwitcher]; filtrda so'rov yo'q — glifli karta), ostida mijoz nomi
/// bo'yicha guruhlangan kartalar (kutilayotgani — ish
/// kartasi "So'raldi → Kutilmoqda"; yuborilgani — ixcham karta, fayl va
/// "Ko'rish"), pastda bitta ko'k "Yangi so'rov": mijoz tanlanadi (`GET /lawyers/me/clients`, ism va yashirilgan
/// raqam; 8 tadan ko'p bo'lsa — qidiruv) va so'rov oynasi ochiladi
/// ([client] berilgan bo'lsa — darhol o'sha mijozga). Kutilayotgan so'rov
/// bo'lsa — har 15 s da yangilanadi. Holatlar: skelet, xato, bo'sh, "imkoniyat
/// ishlamayapti".
class SellerDocRequestsScreen extends ConsumerStatefulWidget {
  const SellerDocRequestsScreen({super.key, this.client = '', this.focus = ''});

  final String client;
  final String focus;

  @override
  ConsumerState<SellerDocRequestsScreen> createState() => _SellerDocRequestsScreenState();
}

class _SellerDocRequestsScreenState extends ConsumerState<SellerDocRequestsScreen> {
  SellerDocFilter _filter = SellerDocFilter.all;

  /// Ro'yxat ildizi — bildirishnomadagi so'rov kartasi shu ostidan topiladi
  /// (kartalarda GlobalKey yo'q: filtr almashayotganda eski va yangi ro'yxat
  /// birga turadi).
  final _listKey = GlobalKey(debugLabel: 'doc-requests-list');
  bool _focusDone = false;
  String _lit = '';
  String _opening = '';
  bool _picking = false;

  String get _client => widget.client.trim();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(outgoingDocRequestsProvider.notifier).refresh());
    });
  }

  Future<void> _reload({bool force = false}) async {
    final err = await ref.read(outgoingDocRequestsProvider.notifier).refresh(force: force);
    if (err != null && mounted && ref.read(outgoingDocRequestsProvider).hasValue) showErrorSnack(context, err);
  }

  Future<void> _open(DocRequest r) async {
    if (_opening.isNotEmpty) return;
    setState(() => _opening = r.id);
    final msg = await DocRequestOpener.open(context, ref.read(docRequestsRepositoryProvider), r, seller: true);
    if (!mounted) return;
    setState(() => _opening = '');
    if (msg != null && msg.isNotEmpty) showSnack(context, msg);
  }

  /// "Yangi so'rov": mijozni tanlash (yoki [SellerDocRequestsScreen.client]) → so'rov oynasi.
  Future<void> _newRequest(List<DocRequest> rows) async {
    if (_picking) return;
    final l = AppLocalizations.of(context);
    if (_client.isNotEmpty) {
      final name = rows.firstWhere(
        (r) => r.clientName.isNotEmpty,
        orElse: () => const DocRequest(id: '', title: ''),
      );
      await showDocRequestSheet(context, clientUserId: _client, clientName: name.clientName);
      return;
    }
    setState(() => _picking = true);
    List<DocClient> clients;
    try {
      clients = await ref.read(docClientsProvider.future);
    } catch (e) {
      if (mounted) {
        setState(() => _picking = false);
        showErrorSnack(context, e);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _picking = false);
    if (clients.isEmpty) {
      showSnack(context, l.docRequestsNoClients);
      return;
    }
    final picked = await showSelectSheet<DocClient>(
      context,
      title: l.docRequestsPickClient,
      options: [
        for (final c in clients)
          SelectOption(
            value: c,
            label: c.name.isEmpty ? l.docRequestsClient : c.name,
            subtitle: c.phone.isEmpty ? null : maskUzPhone(c.phone),
            icon: AppIcons.person,
          ),
      ],
    );
    if (picked == null || !mounted) return;
    await showDocRequestSheet(context, clientUserId: picked.id, clientName: picked.name);
  }

  void _focusOnce(List<DocRequest> items) {
    final id = widget.focus.trim();
    if (_focusDone || id.isEmpty) return;
    _focusDone = true;
    if (!items.any((r) => r.id == id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _cardOf(id);
      if (!mounted || ctx == null) return;
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.08,
          duration: motionDurationOf(context, const Duration(milliseconds: 320)),
          curve: Curves.easeOutCubic,
        ),
      );
      setState(() => _lit = id);
    });
  }

  /// [id] li so'rov kartasining konteksti (ro'yxatda yo'q — null).
  BuildContext? _cardOf(String id) {
    final root = _listKey.currentContext;
    if (root == null) return null;
    final key = ValueKey('doc-request-$id');
    Element? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == key) {
        found = e;
        return;
      }
      e.visitChildElements(visit);
    }

    (root as Element).visitChildElements(visit);
    return found;
  }

  /// Mijoz bo'yicha (berilgan bo'lsa) — keyin filtr bo'yicha.
  List<DocRequest> _scoped(List<DocRequest> all) {
    if (_client.isEmpty) return all;
    final created = ref.read(outgoingDocRequestsProvider.notifier).createdFor;
    return OutgoingDocRequests.forClient(all, _client, created);
  }

  bool _keep(DocRequest r) => switch (_filter) {
    SellerDocFilter.all => true,
    SellerDocFilter.pending => r.pending,
    SellerDocFilter.sent => r.fulfilled,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(outgoingDocRequestsProvider);
    final list = value.value;
    final rows = list == null || list.unavailable ? const <DocRequest>[] : _scoped(list.items);
    final canCreate = list != null && !list.unavailable;
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.docRequestsSellerMenu, maxLines: 1)),
      ),
      body: value.when(
        skipLoadingOnRefresh: true,
        skipError: true,
        loading: () => const _Skeleton(),
        error: (e, _) => ErrorView(error: e, onRetry: () => _reload(force: true)),
        data: (list) {
          if (list.unavailable) {
            return EmptyView(
              icon: AppIcons.duoDocument,
              message: l.docRequestsUnavailable,
              action: OutlinedButton.icon(
                onPressed: () => _reload(force: true),
                icon: const Icon(AppIcons.refresh, size: 18),
                label: Text(l.commonRetry),
              ),
            );
          }
          _focusOnce(rows);
          return DocRequestsPoller(
            active: rows.any((r) => r.pending),
            onTick: () => unawaited(ref.read(outgoingDocRequestsProvider.notifier).refresh()),
            child: _body(context, rows),
          );
        },
      ),
      bottomNavigationBar: canCreate
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: WideButton(
                  label: l.docRequestsNew,
                  icon: AppIcons.documentAdd,
                  busy: _picking,
                  onPressed: _picking ? null : () => _newRequest(rows),
                ),
              ),
            )
          : null,
    );
  }

  Widget _body(BuildContext context, List<DocRequest> rows) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shown = rows.where(_keep).toList();
    final filters = CapsuleFilterBar<SellerDocFilter>(
      value: _filter,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      semanticLabel: l.docRequestsSellerMenu,
      onChanged: (f) => setState(() => _filter = f),
      items: [
        CapsuleFilter(value: SellerDocFilter.all, label: l.docRequestsFilterAll, count: rows.length),
        CapsuleFilter(
          value: SellerDocFilter.pending,
          label: l.docRequestsFilterPending,
          count: rows.where((r) => r.pending).length,
        ),
        CapsuleFilter(
          value: SellerDocFilter.sent,
          label: l.docRequestsFilterSent,
          count: rows.where((r) => r.fulfilled).length,
        ),
      ],
    );
    final children = <Widget>[];
    if (rows.isEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: EmptyView(icon: AppIcons.duoDocument, message: l.docRequestsSellerEmpty),
        ),
      );
    } else if (shown.isEmpty) {
      // Filtrda so'rov yo'q — glifli karta (yolg'iz matn emas).
      children.add(_FilterEmptyCard(text: l.docRequestsSellerEmptyTab));
    } else {
      // Mijoz nomi bo'yicha guruhlar (nomi kelmasa — guruhsiz).
      final named = shown.any((r) => r.clientName.isNotEmpty) && _client.isEmpty;
      final groups = <String, List<DocRequest>>{};
      for (final r in shown) {
        groups.putIfAbsent(named ? (r.clientName.isEmpty ? l.docRequestsClient : r.clientName) : '', () => []).add(r);
      }
      var i = 0;
      for (final g in groups.entries) {
        if (g.key.isNotEmpty) {
          children.add(
            Padding(
              padding: EdgeInsets.fromLTRB(4, i == 0 ? 2 : 10, 4, 10),
              child: Semantics(
                header: true,
                child: Text(g.key, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ),
          );
        }
        for (final r in g.value) {
          final key = ValueKey('doc-request-${r.id}');
          children.add(
            Padding(
              key: key,
              padding: const EdgeInsets.only(bottom: 12),
              child: FadeSlideIn(
                delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
                child: DocRequestCard(
                  request: r,
                  seller: true,
                  highlight: _lit == r.id,
                  opening: _opening == r.id,
                  onOpen: () => _open(r),
                ),
              ),
            ),
          );
          i++;
        }
      }
    }
    // Ro'yxat qisqa — hammasi quriladi: bildirishnomadagi so'rovga (pastda bo'lsa ham) surish mumkin.
    // Filtr qatori ekran chetigacha suriladi; ro'yxat filtr almashganda silliq almashadi.
    return RefreshIndicator.adaptive(
      onRefresh: _reload,
      child: SingleChildScrollView(
        key: _listKey,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rows.isNotEmpty) ...[filters, const SizedBox(height: 14)],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FilterSwitcher(
                filterKey: _filter,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yuklanmoqda: filtr va ikkita karta shaklidagi skelet.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      const Row(
        children: [
          Skeleton(width: 96, height: 44, radius: 22),
          SizedBox(width: 8),
          Skeleton(width: 120, height: 44, radius: 22),
        ],
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < 2; i++)
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Skeleton(width: 40, height: 40, radius: 12),
                    SizedBox(width: 10),
                    Expanded(child: Skeleton(width: 180, height: 16)),
                  ],
                ),
                SizedBox(height: 16),
                Skeleton(height: 40, radius: 12),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Filtrda so'rov yo'q: glifli oq karta.
class _FilterEmptyCard extends StatelessWidget {
  const _FilterEmptyCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: TintedGlyph(image: 'assets/images/glyphs/document.png', size: 46)),
          const SizedBox(height: 12),
          FitText(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}
