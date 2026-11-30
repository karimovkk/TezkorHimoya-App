import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request_opener.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_repository.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_upload_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

/// Mijoz: "So'ralgan hujjatlar" (`/c/requested-documents`, `?focus=<id>`) —
/// advokat so'ragan hujjatlar: "Yuborish kerak" (kutilayotganlar, yangisi
/// tepada — ish kartasi va bitta "Hujjatni yuklash"), "Yuborilganlar" (ixcham
/// karta: fayl va "Ko'rish"), "Yopilganlar" (ixcham karta).
///
/// Sahifa ochilganda va tortib yangilaganda qayta o'qiladi. [focus] —
/// bildirishnomadan: o'sha so'rovga suriladi va u bir marta ko'k chegara bilan
/// "yonadi" (ro'yxatda bo'lmasa — e'tiborsiz). Holatlar: skelet, xato ("Qayta
/// urinish"; internet yo'q — tushuntirish bilan), bo'sh, "imkoniyat hozircha
/// ishlamayapti" (backend bermayapti — "Qayta urinish" bilan).
class RequestedDocsScreen extends ConsumerStatefulWidget {
  const RequestedDocsScreen({super.key, this.focus = ''});

  final String focus;

  @override
  ConsumerState<RequestedDocsScreen> createState() => _RequestedDocsScreenState();
}

class _RequestedDocsScreenState extends ConsumerState<RequestedDocsScreen> {
  final _keys = <String, GlobalKey>{};
  bool _focusDone = false;
  String _lit = '';
  String _opening = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(incomingDocRequestsProvider.notifier).refresh());
    });
  }

  Future<void> _reload({bool force = false}) async {
    final err = await ref.read(incomingDocRequestsProvider.notifier).refresh(force: force);
    if (err != null && mounted && ref.read(incomingDocRequestsProvider).hasValue) showErrorSnack(context, err);
  }

  Future<void> _open(DocRequest r) async {
    if (_opening.isNotEmpty) return;
    setState(() => _opening = r.id);
    final msg = await DocRequestOpener.open(context, ref.read(docRequestsRepositoryProvider), r, seller: false);
    if (!mounted) return;
    setState(() => _opening = '');
    if (msg != null && msg.isNotEmpty) showSnack(context, msg);
  }

  /// Bildirishnomadagi so'rovga surish (bir marta, ro'yxat birinchi chizilgach).
  void _focusOnce(List<DocRequest> items) {
    final id = widget.focus.trim();
    if (_focusDone || id.isEmpty) return;
    _focusDone = true;
    if (!items.any((r) => r.id == id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[id]?.currentContext;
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(incomingDocRequestsProvider);
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.docRequestsMenu, maxLines: 1)),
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
          if (list.items.isEmpty) {
            return RefreshIndicator.adaptive(
              onRefresh: _reload,
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: c.maxHeight),
                    child: EmptyView(
                      icon: AppIcons.duoDocument,
                      title: l.docRequestsEmptyTitle,
                      message: l.docRequestsEmptyText,
                    ),
                  ),
                ),
              ),
            );
          }
          _focusOnce(list.items);
          return _list(context, list.items);
        },
      ),
    );
  }

  Widget _list(BuildContext context, List<DocRequest> items) {
    final l = AppLocalizations.of(context);
    final pending = [
      for (final r in items)
        if (r.pending) r,
    ];
    final sent = [
      for (final r in items)
        if (r.fulfilled) r,
    ];
    final closed = [
      for (final r in items)
        if (!r.pending && !r.fulfilled) r,
    ];
    final children = <Widget>[];
    var i = 0;
    void group(String title, List<DocRequest> rows) {
      if (rows.isEmpty) return;
      children.add(_GroupTitle(title: title, first: children.isEmpty));
      for (final r in rows) {
        final key = _keys.putIfAbsent(r.id, GlobalKey.new);
        children.add(
          Padding(
            key: key,
            padding: const EdgeInsets.only(bottom: 12),
            child: FadeSlideIn(
              delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
              child: DocRequestCard(
                request: r,
                seller: false,
                highlight: _lit == r.id,
                opening: _opening == r.id,
                onUpload: () => showDocUploadSheet(context, r),
                onOpen: () => _open(r),
              ),
            ),
          ),
        );
        i++;
      }
    }

    group(l.docRequestsToSend, pending);
    group(l.docRequestsSentSection, sent);
    group(l.docRequestsClosedSection, closed);
    // Ro'yxat qisqa — hammasi quriladi: bildirishnomadagi so'rovga (pastda bo'lsa ham) surish mumkin.
    return RefreshIndicator.adaptive(
      onRefresh: _reload,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
}

/// Guruh sarlavhasi ("Yuborish kerak", "Yuborilganlar").
class _GroupTitle extends StatelessWidget {
  const _GroupTitle({required this.title, required this.first});

  final String title;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, first ? 8 : 12, 4, 10),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    ),
  );
}

/// Yuklanmoqda: ikkita karta shaklidagi skelet.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    children: [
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Skeleton(width: 180, height: 16),
                          SizedBox(height: 6),
                          Skeleton(width: 120, height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Skeleton(height: 40, radius: 12),
                SizedBox(height: 14),
                Skeleton(height: 52, radius: 14),
              ],
            ),
          ),
        ),
    ],
  );
}
