import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/seller_event_toasts.dart';

/// Advokatning jonli qisqa xabari (buyurtma tasdig'i, shikoyat va bekor
/// qilish qarori, qayta biriktirish …) — tepada turadigan kichik karta, yangi
/// buyurtma banneri ([NewOrderBanner]) bilan bir uslubda: oq karta, fonsiz
/// bir rangli glif, sarlavha, qisqa matn va qaysi buyurtma ekani (xizmat
/// nomi yoki "ISH #raqam"); butun karta bosiladi ([onTap] — buyurtma
/// sahifasi), "×" — yopish. Hech narsa "…" bilan kesilmaydi; ekran o'quvchi
/// bir butun qilib o'qiydi.
class SellerEventToast extends StatelessWidget {
  const SellerEventToast({super.key, required this.toast, required this.onTap, required this.onClose});

  final SellerToast toast;
  final VoidCallback onTap;
  final VoidCallback onClose;

  /// Bosilganda ochiladigan sahifa: buyurtma; id yo'q bo'lsa — Buyurtmalar
  /// ("Faol"). Qaytarib olingan buyurtma endi advokatniki emas — Buyurtmalar
  /// "Yangi" ro'yxati.
  static String routeOf(SellerToast t) {
    final s = t.signal;
    if (s.kind == SellerToastKind.revoked) return Routes.sellerRequestsAt(Routes.sectionNew);
    if (s.orderId.isNotEmpty) return Routes.sellerOrder(s.orderId);
    return Routes.sellerRequestsAt(Routes.sectionActive);
  }

  static IconData iconOf(SellerToastKind k) => switch (k) {
    SellerToastKind.orderReady => AppIcons.success,
    SellerToastKind.complaintRework => AppIcons.refresh,
    SellerToastKind.complaintClosed => AppIcons.shieldCheck,
    SellerToastKind.complaintOther => AppIcons.report,
    SellerToastKind.reviewCreated => AppIcons.hourglass,
    SellerToastKind.reviewContinue ||
    SellerToastKind.reviewCancel ||
    SellerToastKind.reviewReassign ||
    SellerToastKind.reviewOther => AppIcons.gavel,
    SellerToastKind.reviewChatOpened => AppIcons.chat,
    SellerToastKind.reviewChatClosed => AppIcons.lock,
    SellerToastKind.reassigned => AppIcons.group,
    SellerToastKind.revoked => AppIcons.group,
  };

  static String titleOf(AppLocalizations l, SellerToastKind k) => switch (k) {
    SellerToastKind.orderReady => l.sellerWorkToastReadyTitle,
    SellerToastKind.complaintRework => l.sellerWorkToastReworkTitle,
    SellerToastKind.complaintClosed => l.sellerWorkToastComplaintClosedTitle,
    SellerToastKind.complaintOther => l.sellerWorkToastComplaintOtherTitle,
    SellerToastKind.reviewCreated => l.sellerWorkToastReviewCreatedTitle,
    SellerToastKind.reviewContinue ||
    SellerToastKind.reviewCancel ||
    SellerToastKind.reviewReassign ||
    SellerToastKind.reviewOther => l.sellerWorkToastReviewResolvedTitle,
    SellerToastKind.reviewChatOpened => l.sellerWorkToastChatOpenedTitle,
    SellerToastKind.reviewChatClosed => l.sellerWorkToastChatClosedTitle,
    SellerToastKind.reassigned => l.sellerWorkToastReassignTitle,
    SellerToastKind.revoked => l.newOrderLiveReassigned,
  };

  /// Matn; bekor qilish qarorida operator alohida chat ochgan bo'lsa — shu
  /// haqda ham.
  static String textOf(AppLocalizations l, SellerEventSignal s) {
    final text = switch (s.kind) {
      SellerToastKind.orderReady => l.sellerWorkToastReadyText,
      SellerToastKind.complaintRework => l.sellerWorkToastReworkText,
      SellerToastKind.complaintClosed => l.sellerWorkToastComplaintClosedText,
      SellerToastKind.complaintOther => l.sellerWorkToastComplaintOtherText,
      SellerToastKind.reviewCreated => l.sellerWorkToastReviewCreatedText,
      SellerToastKind.reviewContinue => l.sellerWorkToastReviewContinue,
      SellerToastKind.reviewCancel => l.sellerWorkToastReviewCancel,
      SellerToastKind.reviewReassign => l.sellerWorkToastReviewReassign,
      SellerToastKind.reviewOther => l.sellerWorkToastReviewOther,
      SellerToastKind.reviewChatOpened => l.sellerWorkToastChatOpenedText,
      SellerToastKind.reviewChatClosed => l.sellerWorkToastChatClosedText,
      SellerToastKind.reassigned => l.sellerWorkToastReassignText,
      SellerToastKind.revoked => l.newOrderRevokedText,
    };
    return s.groupChat ? '$text ${l.sellerWorkToastReviewChat}' : text;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final s = toast.signal;
    final title = titleOf(l, s.kind);
    final text = textOf(l, s);
    final service = s.serviceTitle.trim();
    final work = s.workId.trim();
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final strong = muted!.copyWith(fontWeight: FontWeight.w600);
    // Qaysi buyurtma: xizmat nomi (katalog matni — tanlangan yozuvda), bo'lmasa
    // ish raqami (bir qatorda, kerak bo'lsa biroz kichrayadi — bo'linmaydi).
    final Widget? which = service.isNotEmpty
        ? FitText('«${serverText(context, service)}»', minScale: 0.7, style: strong)
        : work.isNotEmpty
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${l.sellerOrdersCase} '),
                  TextSpan(
                    text: '#$work',
                    style: TextStyle(
                      color: dark ? cs.onPrimaryContainer : cs.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              style: strong,
              maxLines: 1,
              softWrap: false,
            ),
          )
        : null;
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.15;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerHigh : cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: dark ? Border.all(color: cs.outlineVariant) : null,
          boxShadow: [
            BoxShadow(
              color: cs.shadow.withValues(alpha: dark ? 0.4 : 0.14),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  onTapHint: l.commonOpen,
                  child: InkWell(
                    key: ValueKey('seller-toast-${s.kind.name}'),
                    onTap: onTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
                        child: Row(
                          children: [
                            IconTile(icon: iconOf(s.kind), size: 36),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Tor ekran va katta matnda so'z bo'linmaydi — shrift biroz kichrayadi.
                                  FitText(
                                    title,
                                    minScale: 0.6,
                                    style: theme.textTheme.titleSmall!.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: cs.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  FitText(text, minScale: 0.7, style: muted),
                                  if (which != null) ...[const SizedBox(height: 3), which],
                                ],
                              ),
                            ),
                            // Katta matnda "›" yo'q — matnga joy (butun karta baribir bosiladi).
                            if (!large) ...[
                              const SizedBox(width: 4),
                              Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: l.commonClose,
                excludeSemantics: true,
                child: IconButton(
                  key: const ValueKey('seller-toast-close'),
                  onPressed: onClose,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
