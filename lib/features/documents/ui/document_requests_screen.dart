import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_flow_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_paged_state.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_feedback.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_bar.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_flow_tile.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_icons.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_load_more.dart';

/// "Yuridik hujjatlarim" (2026-11-20 — Buyurtmalar uslubida; foydalanuvchi:
/// "dizaynlarini to'g'rilash, soddaroq qilish"):
///
/// - tepada kapsula filtr: hammasi / o'zim to'ldirganlar / AI bilan / advokat
///   bilan (`GET /document-requests/service-flow?mode=`) — doim bitta qatorda,
///   sig'masa suriladi (C2, 2026-11-23; [DocFilterBar]);
/// - jarayondagi hujjat — ish kartasi (4 qadam va chat yoki holat qatori),
///   tayyor va yopilgani — ixcham karta ([DocFlowTile]); hali
///   rasmiylashtirilmagan so'rovlar ko'rsatilmaydi;
/// - tayyor hujjatdagi "Hujjatni ko'rish" — fayl Bearer bilan olinadi va
///   ilova ichida ochiladi;
/// - 4 holat: skelet, xato ("Qayta urinish"), bo'sh, ro'yxat (20 tadan
///   sahifalab, pastga yetganda keyingisi; tortib yangilash; hujjat
///   hodisalarida o'zi yangilanadi).
class DocumentRequestsScreen extends ConsumerStatefulWidget {
  const DocumentRequestsScreen({super.key});

  @override
  ConsumerState<DocumentRequestsScreen> createState() => _DocumentRequestsScreenState();
}

/// Kartadagi bajarilayotgan amal.
enum _Busy { view, chat }

class _DocumentRequestsScreenState extends ConsumerState<DocumentRequestsScreen> {
  String _mode = '';
  final _busy = <String, _Busy>{};

  static String _modeLabel(AppLocalizations l, String mode) => switch (mode) {
    'manual' => l.documentsTabManual,
    'ai' => l.documentsTabAi,
    'lawyer' => l.documentsTabLawyer,
    _ => l.commonAll,
  };

  /// Tayyor fayl: Bearer bilan olinadi va ilova ichida ochiladi.
  Future<void> _view(DocFlowItem item) async {
    final l = AppLocalizations.of(context);
    if (_busy.containsKey(item.id)) return;
    setState(() => _busy[item.id] = _Busy.view);
    try {
      final file = await ref.read(docFlowProvider(_mode).notifier).download(item.id);
      if (!mounted) return;
      final ext = docFileExt(item.file.format).isNotEmpty ? docFileExt(item.file.format) : 'docx';
      await openDocFile(context, file, fallbackName: '${item.title.isNotEmpty ? item.title : 'hujjat'}.$ext');
    } catch (e) {
      if (mounted) showDocError(context, l.documentsFileError, e);
    } finally {
      _busy.remove(item.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _chat(DocFlowItem item) async {
    final l = AppLocalizations.of(context);
    if (item.secureChatRoomId.isNotEmpty) {
      await context.push(Routes.clientChat(item.secureChatRoomId));
      return;
    }
    if (_busy.containsKey(item.id)) return;
    setState(() => _busy[item.id] = _Busy.chat);
    try {
      final room = await ref.read(docFlowProvider(_mode).notifier).chatRoom(item.id);
      if (!mounted) return;
      if (room == null) {
        showSnack(context, l.documentsChatNotYet);
      } else {
        await context.push(Routes.clientChat(room));
      }
    } catch (e) {
      if (mounted) showDocError(context, l.documentsChatLoadError, e);
    } finally {
      _busy.remove(item.id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(docFlowProvider(_mode));
    return Scaffold(
      appBar: AppBar(
        // "Yuridik hujjatlarim" (ruschasi uzun) — tor ekranda kesilmaydi, biroz kichrayadi.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.documentsMyDocuments, maxLines: 1)),
        actions: [
          IconButton(
            tooltip: l.documentsBrowse,
            icon: const Icon(AppIcons.book),
            onPressed: () => openRoute(context, Routes.documents),
          ),
          const HelpAction(),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Qator ekran chetigacha: surilganda kapsulalar chetga yetib so'nadi.
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 8),
            child: DocFilterBar<String>(
              title: l.documentsFlowFilterLabel,
              name: l.documentsFlowFilterLabel,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              value: _mode,
              items: [for (final m in docFlowModes) (m, _modeLabel(l, m))],
              onChanged: (m) => setState(() => _mode = m),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: motionDurationOf(context, const Duration(milliseconds: 220)),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(key: ValueKey('flow-$_mode'), child: _body(context, list)),
            ),
          ),
        ],
      ),
    );
  }

  /// 4 holat: skelet, xato, bo'sh, ro'yxat.
  Widget _body(BuildContext context, AsyncValue<DocPagedState<DocFlowItem>> list) {
    final l = AppLocalizations.of(context);
    return list.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const _FlowSkeleton(),
      error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(docFlowProvider(_mode))),
      data: (s) {
        final notifier = ref.read(docFlowProvider(_mode).notifier);
        Future<void> refresh() async {
          try {
            await notifier.refresh();
          } catch (e) {
            if (context.mounted) showErrorSnack(context, e);
          }
        }

        if (s.items.isEmpty) {
          return RefreshIndicator.adaptive(
            onRefresh: refresh,
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: math.max(0.0, c.maxHeight)),
                  child: EmptyView(
                    icon: AppIcons.duoFolder,
                    title: _mode.isEmpty ? l.documentsEmpty : l.documentsFlowEmptyMode,
                    message: _mode.isEmpty ? l.documentsEmptyText : l.documentsFlowEmptyModeText,
                    action: AppButton(
                      label: l.documentsBrowse,
                      icon: AppIcons.book,
                      expand: false,
                      wrapLabel: true,
                      onPressed: () => openRoute(context, Routes.documents),
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        final bottom = MediaQuery.paddingOf(context).bottom;
        return RefreshIndicator.adaptive(
          onRefresh: refresh,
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
              itemCount: s.items.length + 1,
              itemBuilder: (context, i) {
                if (i == s.items.length) {
                  return DocLoadMore(loading: s.loadingMore, failed: s.moreError != null, onRetry: notifier.loadMore);
                }
                final item = s.items[i];
                final tile = Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DocFlowTile(
                    item: item,
                    viewing: _busy[item.id] == _Busy.view,
                    chatting: _busy[item.id] == _Busy.chat,
                    onTap: () => context.push(Routes.documentRequest(item.id)),
                    onView: () => _view(item),
                    onChat: () => _chat(item),
                  ),
                );
                // Birinchi kartalar ketma-ket chiqadi (ko'pi bilan 6 ta).
                return i < 6
                    ? FadeSlideIn(
                        key: ValueKey('flow-${item.id}'),
                        delay: Duration(milliseconds: 40 * i),
                        child: tile,
                      )
                    : KeyedSubtree(key: ValueKey('flow-${item.id}'), child: tile);
              },
            ),
          ),
        );
      },
    );
  }
}

/// Ro'yxat yuklanayotganda: ish kartalari shaklidagi skelet.
class _FlowSkeleton extends StatelessWidget {
  const _FlowSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        for (var i = 0; i < 3; i++) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Skeleton(width: 34, height: 10),
                        SizedBox(height: 6),
                        Skeleton(width: 150, height: 14),
                      ],
                    ),
                    Spacer(),
                    Skeleton(width: 38, height: 38, radius: 999),
                  ],
                ),
                const SizedBox(height: 14),
                Skeleton(width: i.isEven ? 240 : 190, height: 16),
                const SizedBox(height: 20),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Skeleton(width: 42, height: 42, radius: 999),
                    Skeleton(width: 42, height: 42, radius: 999),
                    Skeleton(width: 42, height: 42, radius: 999),
                    Skeleton(width: 42, height: 42, radius: 999),
                  ],
                ),
                const SizedBox(height: 16),
                const Skeleton(height: 46, radius: 14),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
