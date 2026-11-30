import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/protected_content.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Shablon sahifasining "stoli" (2026-11-20, foydalanuvchi: "«ko'rish»
/// tugmasi, bosilganda hujjat to'liq original formatda ochilsin"): kulrang
/// panelda namunaning haqiqiy birinchi varag'i (kichik A4; ko'p varaqli
/// hujjatda orqada keyingi varaq cheti), ostida BITTA asosiy tugma
/// "Hujjatni ko'rish" va izoh "To'liq namuna · N bet".
/// Varaq ham, tugma ham to'liq ekranli ko'ruvchini ochadi ([onOpen]).
///
/// Namuna himoyalangan: varaq [ProtectedContent] ichida (sahifa —
/// `ScreenPrivacyScope`), ekran rasmi va yozuvida ko'rinmaydi. Yuklanayotganda
/// — varaq skeleti; namuna bo'lmasa — bo'sh varaq va "Namunani ko'rsatib
/// bo'lmadi" (tugma baribir ko'ruvchini ochadi — u qayta yuklaydi).
class DocTemplateDesk extends StatelessWidget {
  const DocTemplateDesk({
    super.key,
    required this.sample,
    required this.onOpen,
    this.labels = const {},
    this.pages = 0,
    this.onPageCount,
  });

  /// Namuna matni (`docTemplatePreviewProvider`; '' — ko'rsatib bo'lmadi).
  final AsyncValue<String> sample;

  /// `{{field}}` kalitlarining yorliqlari (anketa).
  final Map<String, String> labels;

  /// Varaqlar soni (0 — hali noma'lum).
  final int pages;
  final ValueChanged<int>? onPageCount;
  final VoidCallback onOpen;

  /// Varaq eni (pt).
  static const sheetWidth = 150.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final text = sample.value;
    final shown = text != null && text.trim().isNotEmpty;
    final failed = !shown && (sample.hasError || text != null);
    final caption = failed
        ? l.documentsPreviewError
        : pages > 0
        ? l.documentsViewerCaption(l.docViewerPages(pages))
        : l.documentsViewerCaptionShort;
    final Widget sheet;
    if (shown) {
      // Bosilsa ham ochiladi (ekran o'quvchiga — faqat tugma, takror emas).
      sheet = ProtectedContent(
        child: Center(
          child: GestureDetector(
            onTap: onOpen,
            excludeFromSemantics: true,
            child: DocPageThumbnail(
              source: DocSource.text(text, labels: labels),
              width: sheetWidth,
              onPageCount: onPageCount,
            ),
          ),
        ),
      );
    } else {
      sheet = Center(
        child: failed ? const _BlankSheet() : Skeleton(width: sheetWidth, height: _sheetHeight, radius: 2),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg + 4),
        border: dark ? Border.all(color: cs.outlineVariant) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sheet,
            const SizedBox(height: 20),
            WideButton(label: l.documentsViewerOpen, icon: AppIcons.visibility, onPressed: onOpen),
            const SizedBox(height: 10),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  /// Varaq bo'yi (A4 nisbatida).
  static final _sheetHeight = DocPageThumbnail.sizeFor(sheetWidth, 1).height;
}

/// Namuna yo'q: bo'sh oq varaq, o'rtasida xira hujjat belgisi.
class _BlankSheet extends StatelessWidget {
  const _BlankSheet();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: DocTemplateDesk.sheetWidth,
      height: DocTemplateDesk._sheetHeight,
      decoration: BoxDecoration(
        color: DocPalette.paper,
        borderRadius: BorderRadius.circular(2),
        boxShadow: DocPalette.sheetShadow(),
      ),
      alignment: Alignment.center,
      child: Icon(AppIcons.document, size: 36, color: DocPalette.ink.withValues(alpha: 0.22)),
    ),
  );
}
