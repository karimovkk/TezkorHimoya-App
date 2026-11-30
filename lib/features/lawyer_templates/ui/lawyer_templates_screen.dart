import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/lawyer_templates/data/lawyer_templates_api.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/lawyer_templates_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_card.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_category.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/logic/templates_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_area_pills.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_labels.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_search_field.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_tile.dart';

/// "Hujjat shablonlari" — yurist uchun tayyor hujjatlar kutubxonasi
/// (`/s/templates`, 2-to'lqinda ulanadi; advokatda bu joyda "Tashkilot").
///
/// Web: `components/portal/docCatalog/LawyerTemplates.tsx` (faqat funksiyalari):
/// - yo'nalish kapsulalari (`GET /document-template-categories`, sonlari bilan);
/// - qidiruv (300 ms kutib, backend qidiradi);
/// - ro'yxat `GET /document-templates-catalog?category&q&limit=48&offset`
///   (nofaollari tashlanadi), oxirida "Yana N ta · qolgan M";
/// - karta bosilsa — asl DOCX (`GET /document-templates/{id}/file`, Bearer)
///   hujjat ko'ruvchisida, "Ulashish" bilan.
class LawyerTemplatesScreen extends ConsumerStatefulWidget {
  const LawyerTemplatesScreen({super.key});

  /// Qidiruv kutish vaqti (har harfda so'rov ketmasin).
  static const debounce = Duration(milliseconds: 300);

  @override
  ConsumerState<LawyerTemplatesScreen> createState() => _LawyerTemplatesScreenState();
}

class _LawyerTemplatesScreenState extends ConsumerState<LawyerTemplatesScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _category = '';
  String _term = '';
  String _opening = '';

  TemplateQuery get _query => TemplateQuery(category: _category, query: _term);

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    final next = v.trim();
    if (next.isEmpty) {
      // Tozalanganda kutilmaydi.
      if (_term.isNotEmpty) setState(() => _term = '');
      return;
    }
    _debounce = Timer(LawyerTemplatesScreen.debounce, () {
      if (mounted && next != _term) setState(() => _term = next);
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(templateCategoriesProvider);
    ref.invalidate(templateCatalogProvider(_query));
    try {
      await ref.read(templateCatalogProvider(_query).future);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _open(TemplateCard card) async {
    if (_opening.isNotEmpty || AppLockTrip.blocking) return;
    final l = AppLocalizations.of(context);
    setState(() => _opening = card.id);
    String msg = '';
    try {
      final file = await ref.read(lawyerTemplatesRepositoryProvider).file(card.id);
      if (!mounted || AppLockTrip.blocking) return;
      final name = FileOpener.safeName(
        card.sourceFileName.isNotEmpty ? card.sourceFileName : '${card.title}.docx',
        fallback: 'template.docx',
      );
      final named = DownloadedFile(bytes: file.bytes, fileName: name, contentType: file.contentType);
      // Word (va PDF) — ilova ichidagi ko'ruvchida, sarlavhada shablon nomi
      // ilova yozuvida; "Ulashish" — saqlash yoki yuborish uchun.
      final kind = DocFileViewer.kindOf(named, fallbackName: name);
      if (kind.viewable) {
        unawaited(
          openDocViewer(
            context,
            DocFileViewer.argsOf(
              l,
              named,
              kind: kind,
              fallbackName: name,
              title: serverText(context, card.title),
              actions: [
                DocViewerAction(
                  label: l.lawyerTemplatesShare,
                  icon: AppIcons.share,
                  exports: true,
                  onPressed: (viewer) => unawaited(_share(viewer, named)),
                ),
              ],
            ),
          ),
        );
      } else {
        final ok = await FileOpener.open(named, fallbackName: name);
        if (!ok && !AppLockTrip.blocking) msg = l.lawyerTemplatesOpenFailed;
      }
    } catch (e) {
      if (!mounted) return;
      if (e is ApiError && e.isAborted) {
        msg = '';
      } else if (e is ApiError && e.status == 404) {
        msg = l.lawyerTemplatesNoFile;
      } else {
        final reason = errorText(context, e);
        msg = reason.isEmpty ? l.lawyerTemplatesOpenFailed : '${l.lawyerTemplatesOpenFailed}. $reason';
      }
    } finally {
      if (mounted) setState(() => _opening = '');
    }
    if (mounted && msg.isNotEmpty) showSnack(context, msg);
  }

  Future<void> _share(BuildContext viewer, DownloadedFile file) async {
    var ok = false;
    try {
      ok = await FileOpener.share(file, fallbackName: file.fileName);
    } catch (_) {
      ok = false;
    }
    if (!ok && viewer.mounted) showSnack(viewer, AppLocalizations.of(viewer).lawyerTemplatesShareFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cats = ref.watch(templateCategoriesProvider).value ?? const <TemplateCategory>[];
    final all = cats.fold<int>(0, (n, c) => n + c.templatesCount);
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.lawyerTemplatesTitle, maxLines: 1)),
      ),
      body: RefreshIndicator.adaptive(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Text(l.lawyerTemplatesLead, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            TemplateSearchField(controller: _search, onChanged: _onSearch),
            const SizedBox(height: 12),
            TemplateAreaPills(
              label: l.lawyerTemplatesAreas,
              value: _category,
              onChanged: (c) => setState(() => _category = c),
              items: [
                (value: '', label: l.commonAll, count: all > 0 ? all : null),
                for (final c in cats)
                  (
                    value: c.key,
                    label: TemplateLabels.category(l, c.key, fallback: c.title),
                    count: c.templatesCount > 0 ? c.templatesCount : null,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            ..._catalog(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _catalog(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final q = _query;
    final async = ref.watch(templateCatalogProvider(q));
    final s = async.value;
    if (s == null && async.hasError) {
      return [ErrorView(error: async.error, onRetry: () => ref.invalidate(templateCatalogProvider(q)))];
    }
    if (s == null) return const [_Loading()];
    if (s.items.isEmpty) {
      return [
        if (q.query.isNotEmpty)
          EmptyView(
            icon: AppIcons.duoSearch,
            title: l.lawyerTemplatesNoMatch(q.query),
            message: l.lawyerTemplatesNoMatchText,
          )
        else
          EmptyView(icon: AppIcons.duoDocument, title: l.lawyerTemplatesEmpty, message: l.lawyerTemplatesEmptyText),
      ];
    }
    final ctrl = ref.read(templateCatalogProvider(q).notifier);
    return [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(
          l.lawyerTemplatesCount(math.max(s.total, s.items.length)),
          style: theme.textTheme.titleSmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
        ),
      ),
      for (final c in s.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TemplateTile(
            key: ValueKey('tpl-${c.id}'),
            card: c,
            opening: _opening == c.id,
            onOpen: () => unawaited(_open(c)),
          ),
        ),
      if (s.hasMore) ...[
        const SizedBox(height: 4),
        WideButton(
          key: const ValueKey('tpl-more'),
          label: l.lawyerTemplatesMore(math.min(LawyerTemplatesApi.pageSize, math.max(s.left, 1)), math.max(s.left, 1)),
          kind: WideButtonKind.secondary,
          busy: s.loadingMore,
          onPressed: s.loadingMore ? null : () => unawaited(ctrl.loadMore()),
        ),
        if (s.moreError != null) ...[
          const SizedBox(height: 8),
          Text(
            '${l.lawyerTemplatesMoreFailed}. ${errorText(context, s.moreError)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
          ),
        ],
      ],
    ];
  }
}

/// Yuklanish: kartalar shaklidagi skelet.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(padding: EdgeInsets.only(left: 4, bottom: 12), child: Skeleton(width: 110, height: 14)),
      for (var i = 0; i < 5; i++) ...[
        AppCard(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Row(
            children: [
              const Skeleton(width: 40, height: 40, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Skeleton(height: 14),
                    const SizedBox(height: 8),
                    Skeleton(width: i.isEven ? 170 : 130, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}
