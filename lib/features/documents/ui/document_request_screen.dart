import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_not_found_net.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/documents/logic/doc_request_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_state.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_done_panel.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_feedback.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_request_header.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_waiting_panel.dart';

/// Hujjat so'rovi (2026-11-20 — Buyurtma sahifasi uslubida; faqat ko'rish):
/// tepada hujjat nomi va sana, ish kartasi ("ISH" raqami, 4 qadam, holat
/// qatori va bitta amal), tayyor bo'lsa — fayl ("Hujjatni ko'rish",
/// "Ulashish"), advokat ishlayotgan bo'lsa — chat.
///
/// Hali rasmiylashtirilmagan so'rov ([DocStage.hidden]) ilovada ko'rsatilmaydi:
/// "So'rov topilmadi". Bosqich almashganda sahifa silliq almashadi (260 ms).
/// Bir martalik xabarlar — qisqa xabar (SnackBar).
class DocumentRequestScreen extends ConsumerWidget {
  const DocumentRequestScreen({super.key, required this.requestId});

  final String requestId;

  void _onNotice(BuildContext context, DocRequestState? prev, DocRequestState? next) {
    if (next == null || next.notice == null || next.noticeSeq == (prev?.noticeSeq ?? 0)) return;
    final l = AppLocalizations.of(context);
    switch (next.notice!) {
      case DocNotice.ready:
        showSnack(context, l.documentsReadyToast);
      case DocNotice.stillPending:
        showSnack(context, l.documentsStillPending);
      case DocNotice.meetingStarted:
        showSnack(context, l.documentsMeetingStarted);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(docRequestProvider(requestId));
    ref.listen(docRequestProvider(requestId), (prev, next) => _onNotice(context, prev?.value, next.value));
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.documentsRequestTitle, maxLines: 1)),
      ),
      body: value.when(
        skipLoadingOnRefresh: true,
        loading: () => const _RequestSkeleton(),
        error: (e, _) => e is ApiError && (e.isNotFound || e.isForbidden)
            // 404: bu id "Mijozdan hujjat so'rash" so'rovi bo'lsa — o'sha sahifaga almashtiriladi.
            ? DocRequestNotFoundNet(
                requestId: e.isNotFound ? requestId : '',
                child: EmptyView(
                  icon: e.isForbidden ? AppIcons.duoLock : AppIcons.duoSearch,
                  message: e.isForbidden ? l.documentsNoAccess : l.documentsNotFound,
                ),
              )
            : ErrorView(error: e, onRetry: () => ref.invalidate(docRequestProvider(requestId))),
        data: (s) => AnimatedSwitcher(
          duration: motionDurationOf(context, const Duration(milliseconds: 260)),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(s.fatal == DocFatal.none ? s.stage : s.fatal),
            child: _body(context, ref, s),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, DocRequestState s) {
    final l = AppLocalizations.of(context);
    if (s.stage == DocStage.hidden && s.fatal == DocFatal.none) {
      return EmptyView(icon: AppIcons.duoSearch, message: l.documentsNotFound);
    }
    if (s.fatal != DocFatal.none) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          DocRequestHeader(req: s.req, kind: docKindOfStage(s.stage)),
          const SizedBox(height: 8),
          EmptyView(
            icon: s.fatal == DocFatal.noAccess ? AppIcons.duoLock : AppIcons.duoSearch,
            message: s.fatal == DocFatal.noAccess ? l.documentsNoAccess : l.documentsNotFound,
          ),
        ],
      );
    }
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: () async {
        try {
          await ref.read(docRequestProvider(requestId).notifier).refresh();
        } catch (e) {
          if (context.mounted) showDocError(context, l.documentsStatusFailed, e);
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + bottom),
        children: [FadeSlideIn(child: _stagePanel(s))],
      ),
    );
  }

  Widget _stagePanel(DocRequestState s) => s.stage == DocStage.done
      ? DocDonePanel(requestId: requestId, state: s)
      : DocWaitingPanel(requestId: requestId, state: s);
}

/// So'rov yuklanayotganda: nom, ish kartasi va kapsula qatorlari shaklidagi skelet.
class _RequestSkeleton extends StatelessWidget {
  const _RequestSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: const [
        Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 280, height: 22)),
        SizedBox(height: 8),
        Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 160, height: 12)),
        SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Skeleton(width: 34, height: 10), SizedBox(height: 6), Skeleton(width: 170, height: 14)],
                  ),
                  Spacer(),
                  Skeleton(width: 38, height: 38, radius: 999),
                ],
              ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Skeleton(width: 42, height: 42, radius: 999),
                  Skeleton(width: 42, height: 42, radius: 999),
                  Skeleton(width: 42, height: 42, radius: 999),
                  Skeleton(width: 42, height: 42, radius: 999),
                ],
              ),
              SizedBox(height: 16),
              Skeleton(height: 54, radius: 14),
              SizedBox(height: 14),
              Skeleton(height: 52, radius: 14),
            ],
          ),
        ),
        SizedBox(height: 16),
        Skeleton(height: 64, radius: 20),
        SizedBox(height: 10),
        Skeleton(height: 64, radius: 20),
      ],
    );
  }
}
