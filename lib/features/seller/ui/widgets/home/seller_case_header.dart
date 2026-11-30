import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

/// Advokat va yurist ish kartalarining boshi — hamma kartada BITTA tuzilma
/// (2026-11-27, dizayn tahlili A1–A2: avval ko'k qalin raqam kartaning eng
/// kuchli elementi edi, kartalar mijoz ismi uzunligiga qarab 3 xil joylashardi):
///
/// 1. kichik kulrang "ISH #MP-…" (raqam bo'lmasa — [fallback], masalan
///    "Taklif"); [onCopy] berilsa — bosilsa nusxalanadi (≥ 48 pt, belgi bilan);
/// 2. [title] — xizmat nomi (`titleMedium` w700, 2 qatorgacha, "…" yo'q);
/// 3. bitta qator: avatar va mijoz ismi (ism noma'lum — qator yo'q).
///
/// Mijozning ish kartasi ([CaseHeader]) o'zgarmaydi — bu faqat advokat tomoni.
class SellerCaseHeader extends StatelessWidget {
  const SellerCaseHeader({
    super.key,
    required this.workId,
    required this.client,
    this.fallback = '',
    this.title = '',
    this.titleWidget,
    this.onCopy,
  });

  final String workId;

  /// Mijoz ismi ('' — noma'lum).
  final String client;

  /// Raqam bo'lmasa tepadagi kichik yozuv (ilova matni).
  final String fallback;

  /// Xizmat nomi (allaqachon ilova yozuviga o'girilgan); '' — yo'q (sahifada
  /// nom sarlavhada turadi).
  final String title;

  /// [title] o'rnida tayyor vidjet (masalan, kirill qo'shma so'zni chiziqchadan
  /// bo'luvchi `HyphenWrapText`).
  final Widget? titleWidget;

  /// Raqamni nusxalash (sahifada).
  final VoidCallback? onCopy;

  static const avatarSize = 30.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final id = workId.trim();
    final name = client.trim().isEmpty ? '' : personName(client.trim());
    final eyebrow = id.isNotEmpty ? '${l.sellerOrdersCase} #$id' : fallback.trim();
    final eyebrowStyle = theme.textTheme.bodySmall!.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final copy = onCopy;
    Widget? top;
    if (eyebrow.isNotEmpty) {
      top = FitText(eyebrow, style: eyebrowStyle, minScale: 0.7);
      if (copy != null && id.isNotEmpty) {
        top = Semantics(
          button: true,
          label: '$eyebrow, ${l.commonCopy}',
          excludeSemantics: true,
          child: InkWell(
            key: const ValueKey('seller-case-copy'),
            onTap: copy,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Flexible(child: top),
                  const SizedBox(width: 6),
                  Icon(AppIcons.copy, size: 16, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
        );
      }
    }
    final head = title.trim();
    final Widget? name0 =
        titleWidget ??
        (head.isEmpty
            ? null
            : LineFitText(
                head,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
              ));
    final meta = name.isEmpty ? null : _Client(name: name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?top,
        if (name0 != null) ...[SizedBox(height: top == null || copy != null ? 0 : 6), name0],
        if (meta != null) ...[SizedBox(height: name0 == null ? (top == null ? 0 : 6) : 12), meta],
      ],
    );
  }
}

/// Mijoz: avatar va ism bir qatorda.
class _Client extends StatelessWidget {
  const _Client({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameStyle = theme.textTheme.bodyMedium!.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurface,
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PersonAvatar(name: name, size: SellerCaseHeader.avatarSize),
          const SizedBox(width: 10),
          Flexible(child: FitText(name, style: nameStyle, minScale: 0.7)),
        ],
      ),
    );
  }
}
