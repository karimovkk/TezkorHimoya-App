import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../doc_request.dart';
import '../doc_request_opener.dart';
import '../doc_request_routes.dart';
import '../doc_requests_controller.dart';
import '../doc_requests_repository.dart';
import 'doc_request_card.dart';
import 'doc_request_sheet.dart';
import 'doc_requests_poller.dart';

/// Advokat buyurtma sahifasidagi "Mijozdan hujjatlar" kapsulasi (2026-11-21,
/// sahifaning boshqa kapsulalari uslubida, ochiq turadi): shu mijozdan
/// so'ralgan hujjatlar (ko'pi bilan 3 ta, kutilayotganlari tepada) — har biri
/// ixcham qator: holat doirasi, nomi va bitta holat qatori ("Kutilmoqda ·
/// So'raldi: …" / "Yuborildi · …"; qadamlar faqat sahifadagi ish kartasida),
/// "Barchasi ›" (3 tadan ko'p bo'lsa — shu mijozning hamma so'rovlari) va
/// bitta och ko'k tugma "Hujjat so'rash" ([canRequest] — yopilmagan va javob
/// kutilmayotgan buyurtmada). Yuborilgan fayl — ixcham "Ko'rish" havolasi.
/// Hali so'ralmagan — bitta kulrang qator.
///
/// Yuklanmoqda — bitta skelet qator; xato — ixcham "Qayta urinish"; backend bu
/// imkoniyatni bermasa ("ishlamayapti") yoki mijoz id si yo'q — hech narsa
/// chizilmaydi (joy ham olmaydi). Kutilayotgan so'rov bo'lsa — har 15 s da
/// yangilanadi (sahifa ko'rinib turganda): mijoz yuborgani "Yuborildi" bo'ladi.
///
/// [gap] — ko'ringanda ostidagi joy (sahifa ro'yxatining oralig'i; yashiringanda
/// u ham yo'q).
class DocRequestsSection extends ConsumerStatefulWidget {
  const DocRequestsSection.seller({
    super.key,
    required this.clientUserId,
    required this.clientName,
    required this.canRequest,
    this.gap = 0,
  });

  final String clientUserId;
  final String clientName;
  final bool canRequest;
  final double gap;

  static const maxRows = 3;

  /// Kapsula ostidagi qisqa qiymat: "1 ta kutilmoqda · 2 ta yuborildi".
  static String summary(AppLocalizations l, List<DocRequest> items) {
    if (items.isEmpty) return l.docRequestsSectionNone;
    final waiting = items.where((r) => r.pending).length;
    final sent = items.where((r) => r.fulfilled).length;
    return [
      if (waiting > 0) l.docRequestsSummaryWaiting(waiting),
      if (sent > 0) l.docRequestsSummarySent(sent),
    ].join(' · ');
  }

  @override
  ConsumerState<DocRequestsSection> createState() => _DocRequestsSectionState();
}

class _DocRequestsSectionState extends ConsumerState<DocRequestsSection> {
  @override
  void initState() {
    super.initState();
    // Sahifa ochilganda: ro'yxat sessiyada avvalroq o'qilgan bo'lsa — yangilanadi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(docRequestsEnabledProvider)) {
        unawaited(ref.read(outgoingDocRequestsProvider.notifier).refreshIfStale(const Duration(seconds: 30)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final clientUserId = widget.clientUserId;
    final clientName = widget.clientName;
    final canRequest = widget.canRequest;
    final gap = widget.gap;
    final summary = DocRequestsSection.summary;
    final id = clientUserId.trim();
    if (!ref.watch(docRequestsEnabledProvider) || id.isEmpty) return const SizedBox.shrink();
    final value = ref.watch(outgoingForClientProvider(id));
    final list = value.value;
    if (list != null && list.unavailable) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final items = list?.items ?? const <DocRequest>[];
    final Widget content;
    if (list == null && value.isLoading) {
      content = const _LoadingRow();
    } else if (list == null && value.hasError) {
      content = _ErrorRow(
        text: errorText(context, value.error),
        onRetry: () => unawaited(ref.read(outgoingDocRequestsProvider.notifier).refresh(force: true)),
      );
    } else {
      content = _Rows(items: items, clientUserId: id, clientName: clientName, canRequest: canRequest);
    }
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: DocRequestsPoller(
        active: items.any((r) => r.pending),
        onTick: () => unawaited(ref.read(outgoingDocRequestsProvider.notifier).refresh()),
        child: InfoCapsule(
          icon: AppIcons.upload,
          title: l.docRequestsSectionTitle,
          summary: list == null ? '' : summary(l, items),
          initiallyOpen: true,
          child: content,
        ),
      ),
    );
  }
}

class _Rows extends ConsumerStatefulWidget {
  const _Rows({required this.items, required this.clientUserId, required this.clientName, required this.canRequest});

  final List<DocRequest> items;
  final String clientUserId;
  final String clientName;
  final bool canRequest;

  @override
  ConsumerState<_Rows> createState() => _RowsState();
}

class _RowsState extends ConsumerState<_Rows> {
  String _opening = '';

  Future<void> _open(DocRequest r) async {
    if (_opening.isNotEmpty) return;
    setState(() => _opening = r.id);
    final msg = await DocRequestOpener.open(context, ref.read(docRequestsRepositoryProvider), r, seller: true);
    if (!mounted) return;
    setState(() => _opening = '');
    if (msg != null && msg.isNotEmpty) showSnack(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final shown = widget.items.take(DocRequestsSection.maxRows).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shown.isEmpty)
          Text(
            l.docRequestsSectionEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
            ),
          DocRequestCard(
            request: shown[i],
            seller: true,
            compact: true,
            opening: _opening == shown[i].id,
            onOpen: () => _open(shown[i]),
          ),
        ],
        // Hammasi ko'rinmasa — shu mijozning barcha so'rovlari sahifasi (yo'li bo'lsa).
        if (widget.items.length > DocRequestsSection.maxRows &&
            DocRequestRoutes.registered(context, Routes.sellerDocRequests)) ...[
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InlineAction(
              label: l.docRequestsAll,
              onPressed: () => openRoute(context, Routes.sellerDocRequestsFor(client: widget.clientUserId)),
            ),
          ),
        ],
        if (widget.canRequest) ...[
          const SizedBox(height: 12),
          WideButton(
            label: l.docRequestsAsk,
            icon: AppIcons.documentAdd,
            kind: WideButtonKind.tonal,
            onPressed: () =>
                showDocRequestSheet(context, clientUserId: widget.clientUserId, clientName: widget.clientName),
          ),
        ],
      ],
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Skeleton(width: 36, height: 36, radius: 10),
      SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Skeleton(width: 160, height: 14), SizedBox(height: 6), Skeleton(width: 96, height: 12)],
        ),
      ),
    ],
  );
}

class _ErrorRow extends StatelessWidget {
  const _ErrorRow({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35)),
        const SizedBox(height: 8),
        InlineAction(
          label: AppLocalizations.of(context).commonRetry,
          icon: AppIcons.refresh,
          chevron: false,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
