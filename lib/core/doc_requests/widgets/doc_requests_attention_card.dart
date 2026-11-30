import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../doc_request.dart';
import '../doc_request_presets.dart';
import '../doc_request_routes.dart';
import '../doc_requests_controller.dart';
import 'doc_upload_sheet.dart';

/// Mijozga: "Salim Nazarov sizdan hujjat so'radi" (so'ragan bitta va ismi
/// ma'lum bo'lsa; aks holda — "Sizdan hujjat so'raldi": advokat ham, yurist
/// ham so'rashi mumkin) — faqat kutilayotgan so'rov
/// bo'lsa (aks holda va imkoniyat "ishlamayapti" bo'lsa — hech narsa, joy ham
/// olmaydi). Bitta so'rov — nomi va "Hujjatni yuklash" (oyna shu yerda
/// ochiladi); bir nechta — soni, nomlari va "Hujjatlarni ko'rish" (sahifa).
///
/// - Bosh sahifada (argumentsiz) — hamma kutilayotgan so'rovlar, tugma ko'k.
/// - Buyurtma sahifasida ([lawyerUserId]/[lawyerName]) — faqat shu
///   buyurtma advokatining so'rovlari (id bo'yicha, id kelmasa — ism bo'yicha);
///   tugma och ko'k (sahifaning asosiy amali — ish kartasida).
///
/// Karta ko'ringanda (sahifa ochilganda, tab qaytganda) ro'yxat 30 s dan eski
/// bo'lsa — yangilanadi. [padding] — ko'ringandagi tashqi joy.
class DocRequestsAttentionCard extends ConsumerStatefulWidget {
  const DocRequestsAttentionCard({super.key, this.lawyerUserId, this.lawyerName, this.padding = EdgeInsets.zero});

  final String? lawyerUserId;
  final String? lawyerName;
  final EdgeInsetsGeometry padding;

  bool get _scoped => lawyerUserId != null || lawyerName != null;

  /// Ko'rsatiladigan so'rovlar (qoidasi — klass izohida).
  static List<DocRequest> pendingFor(List<DocRequest> items, {String? lawyerUserId, String? lawyerName}) {
    final pending = items.where((r) => r.pending);
    if (lawyerUserId == null && lawyerName == null) return pending.toList();
    final id = (lawyerUserId ?? '').trim();
    final name = _norm(lawyerName ?? '');
    return [
      for (final r in pending)
        if (id.isNotEmpty && r.requestedByUserId.isNotEmpty
            ? r.requestedByUserId == id
            : name.isNotEmpty && _norm(r.requestedByName) == name)
          r,
    ];
  }

  /// Sarlavha: so'raganlar bitta odam va ismi bor — "{ism} sizdan … so'radi";
  /// bo'lmasa — "Sizdan … so'raldi".
  static String titleOf(AppLocalizations l, List<DocRequest> items) {
    final names = {for (final r in items) r.requestedByName.trim()};
    final name = names.length == 1 ? names.single : '';
    if (items.length == 1) return name.isEmpty ? l.docRequestsAttentionOne : l.docRequestsAttentionOneFrom(name);
    return name.isEmpty ? l.docRequestsAttentionMany(items.length) : l.docRequestsAttentionManyFrom(name, items.length);
  }

  static String _norm(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp("[ʻʼ‘’`´]"), "'").replaceAll(RegExp(r'\s+'), ' ');

  @override
  ConsumerState<DocRequestsAttentionCard> createState() => _DocRequestsAttentionCardState();
}

class _DocRequestsAttentionCardState extends ConsumerState<DocRequestsAttentionCard> {
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && !_shown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(docRequestsEnabledProvider)) {
          unawaited(ref.read(incomingDocRequestsProvider.notifier).refreshIfStale(const Duration(seconds: 30)));
        }
      });
    }
    _shown = shown;
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(docRequestsEnabledProvider)) return const SizedBox.shrink();
    final list = ref.watch(incomingDocRequestsProvider).value;
    if (list == null || list.unavailable) return const SizedBox.shrink();
    final items = DocRequestsAttentionCard.pendingFor(
      list.items,
      lawyerUserId: widget.lawyerUserId,
      lawyerName: widget.lawyerName,
    );
    if (items.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final one = items.length == 1;
    final titles = items.map((r) => DocRequestPresets.display(l, r.title)).join(' · ');
    final en = Localizations.localeOf(context).languageCode == 'en';
    final kind = widget._scoped ? WideButtonKind.tonal : WideButtonKind.primary;
    return Padding(
      padding: widget.padding,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconTile(icon: AppIcons.upload, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DocRequestsAttentionCard.titleOf(l, items),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        one ? (en ? '“$titles”' : '«$titles»') : titles,
                        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Bitta so'rov yoki ro'yxat sahifasi router'da yo'q — eng yangisini yuklash.
            one || !DocRequestRoutes.registered(context, Routes.requestedDocs)
                ? WideButton(
                    label: l.docRequestsUpload,
                    icon: AppIcons.upload,
                    kind: kind,
                    onPressed: () => showDocUploadSheet(context, items.first),
                  )
                : WideButton(
                    label: l.docRequestsOpenList,
                    icon: AppIcons.document,
                    kind: kind,
                    onPressed: () => openRoute(context, Routes.requestedDocs),
                  ),
          ],
        ),
      ),
    );
  }
}
