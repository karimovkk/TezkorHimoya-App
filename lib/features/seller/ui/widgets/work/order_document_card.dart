import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/service_runtime_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_document_request_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_card.dart';

/// Buyurtma chatiga bog'langan hujjat yozuvi id'si (`GET /secure-chats/{room}`
/// → `document_lawyer_request_ids`, oxirgisi; yo'q yoki xato — '').
final orderDocumentRecordProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, roomId) => ref.watch(sellerOrdersRepositoryProvider).roomDocumentRecordId(roomId),
);

/// Buyurtma hujjati ochiladigan joy: muharrir (hujjat yozuvi bor), buyurtma
/// chati yoki hech narsa (faqat izoh).
enum OrderDocAction { editor, chat, none }

/// Hujjat yozuvini o'z sahifasida ochadi (ildiz navigatorida, pastki menyu
/// ustida). Avval yozuv o'qiladi: 403 — bu hisob uchun hujjat so'rovlari
/// ilovada yopiq ("Hujjat veb-saytda tayyorlanadi" — [onWebOnly]).
///
/// Rol siyosati "Hujjat so'rovlari"ni yopgan bo'lsa ham buyurtma ichidan
/// ochiladi (`viaOrder: true`).
Future<void> openOrderDocument(BuildContext context, WidgetRef ref, String recordId, {VoidCallback? onWebOnly}) async {
  try {
    await ref.read(sellerDocsRepositoryProvider).detail(recordId);
  } on ApiError catch (e) {
    if (!context.mounted) return;
    if (e.isForbidden) {
      onWebOnly?.call();
      return;
    }
    showErrorSnack(context, e);
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      settings: RouteSettings(name: Routes.sellerDocument(recordId)),
      builder: (_) => SellerDocumentRequestScreen(requestId: recordId, viaOrder: true),
    ),
  );
}

/// "Buyurtma hujjati" kapsulasi (xizmat shabloni `required` / `optional`
/// bo'lsa): majburiy yoki ixtiyoriyligi, qisqa izoh va bitta amal — hujjat
/// yozuvi bor bo'lsa "Hujjatni ochish" (mavjud hujjat so'rovi sahifasi va
/// muharriri), bo'lmasa — buyurtma chati. 403 — "Hujjat veb-saytda
/// tayyorlanadi". Bekor qilingan buyurtmada, shablonsiz xizmatda va
/// sozlama o'qilmasa — chizilmaydi (joy ham olmaydi; oralig'i [gap] — o'zida).
///
/// Web: `components/marketplace/order/OrderDocuments.tsx`, `order/docs.ts`.
class OrderDocumentSection extends ConsumerWidget {
  const OrderDocumentSection({super.key, required this.c, this.gap = 10});

  final SellerOrderCase c;

  /// Pastdagi oraliq (ko'rinsagina).
  final double gap;

  /// Shablon turi va yozuv bo'yicha amal.
  static OrderDocAction actionOf(RuntimeTemplate t, {required String recordId, required String chat}) {
    final kind = t.kind;
    final editor = (kind == OrderDocKind.catalog || kind == OrderDocKind.docx) && recordId.isNotEmpty;
    if (editor) return OrderDocAction.editor;
    return chat.isNotEmpty ? OrderDocAction.chat : OrderDocAction.none;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    if (c.view.phase == MarketPhase.cancelled) return const SizedBox.shrink();
    final t = ref.watch(orderRuntimeProvider(o.id)).value?.template;
    if (t == null || !t.on) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: InfoCapsule(
        icon: AppIcons.fileDoc,
        title: l.sellerOrdersDocTitle,
        summary: t.required ? l.sellerOrdersDocRequired : l.sellerOrdersDocOptional,
        initiallyOpen: t.required && !closedPhases.contains(c.view.phase),
        // Ichki qism ochilganda quriladi — xona so'rovi ham shunda.
        child: _DocBody(c: c, template: t),
      ),
    );
  }
}

/// Kapsula ichi: izoh va bitta amal (yozuv — `GET /secure-chats/{room}`).
class _DocBody extends ConsumerStatefulWidget {
  const _DocBody({required this.c, required this.template});

  final SellerOrderCase c;
  final RuntimeTemplate template;

  @override
  ConsumerState<_DocBody> createState() => _DocBodyState();
}

class _DocBodyState extends ConsumerState<_DocBody> {
  bool _busy = false;

  /// Server hujjat yozuvini rad etdi (403) — hujjat veb-saytda tayyorlanadi.
  bool _webOnly = false;

  Future<void> _open(String recordId) async {
    if (_busy) return;
    setState(() => _busy = true);
    await openOrderDocument(
      context,
      ref,
      recordId,
      onWebOnly: () {
        if (mounted) setState(() => _webOnly = true);
      },
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = widget.c;
    final o = c.order;
    final t = widget.template;
    final kind = t.kind;
    final wantsRecord = o.roomId.isNotEmpty && (kind == OrderDocKind.catalog || kind == OrderDocKind.docx);
    final record = wantsRecord ? ref.watch(orderDocumentRecordProvider(o.roomId)) : null;
    final recordId = record?.value ?? '';
    final chat = sellerOrderChat(ref.watch(sessionProvider), c.view);
    final action = OrderDocumentSection.actionOf(t, recordId: recordId, chat: chat);
    final lead = switch (kind) {
      OrderDocKind.catalog => l.sellerOrdersDocLeadCatalog,
      OrderDocKind.docx when action == OrderDocAction.editor => l.sellerOrdersDocLeadEditor,
      _ => l.sellerOrdersDocLeadChat,
    };
    final loading = record != null && record.isLoading && !record.hasValue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(lead, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
        if (_webOnly) ...[
          const SizedBox(height: 12),
          StateBar(icon: AppIcons.computer, title: '', text: l.sellerOrdersDocWeb, tone: StateBarTone.neutral),
        ] else if (loading || action == OrderDocAction.editor) ...[
          const SizedBox(height: 14),
          WideButton(
            label: l.sellerOrdersDocOpen,
            icon: AppIcons.fileDoc,
            // Doim ikkilamchi: sahifaning asosiy amali pastda bitta (v3);
            // majburiyligini kapsuladagi "Majburiy" yozuvi aytadi.
            kind: WideButtonKind.secondary,
            busy: _busy || loading,
            onPressed: _busy || loading ? null : () => _open(recordId),
          ),
        ] else if (action == OrderDocAction.chat) ...[
          const SizedBox(height: 14),
          WideButton(
            label: chat == 'open' ? l.sellerWorkOpenChat : l.sellerWorkViewChat,
            icon: AppIcons.chat,
            kind: WideButtonKind.secondary,
            onPressed: () => openRoute(context, Routes.sellerChat(o.roomId)),
          ),
        ],
      ],
    );
  }
}
