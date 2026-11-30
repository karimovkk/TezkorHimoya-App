import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_source.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/source_title.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_quote_box.dart';

/// Bitta manba: raqam, hujjat, modda va sarlavha; iqtibos (uzun bo'lsa
/// yig'iladi). Havola faqat `https://` bo'lsa ochiladi.
class AiSourceTile extends StatefulWidget {
  const AiSourceTile({super.key, required this.source, required this.number});

  final AiSource source;
  final int number;

  @override
  State<AiSourceTile> createState() => _AiSourceTileState();
}

class _AiSourceTileState extends State<AiSourceTile> {
  static const _clipAt = 220;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = theme.textTheme;
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final s = widget.source;
    final title = SourceTitle.parse(s.title.isNotEmpty ? s.title : (s.url ?? ''));
    // Manba nomi va iqtibosi (lex.uz) — ilova yozuvida; havola bo'lsa (nom yo'q) — o'zgarmaydi.
    final doc = s.title.isNotEmpty ? serverText(context, title.doc) : title.doc;
    final meta = [
      title.article,
      title.heading,
    ].where((x) => x.isNotEmpty).map((x) => serverText(context, x)).join(' · ');
    final url = s.url != null && Links.isHttps(s.url!) ? s.url!.trim() : null;
    final snippet = serverText(context, (s.snippet ?? '').trim());
    final long = snippet.length > _clipAt;
    final clipped = long && !_expanded;
    final radius = BorderRadius.circular(14);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: url == null ? null : () => _open(url),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: dark ? AppColors.brandBlue : cs.primary, shape: BoxShape.circle),
                      child: Text(
                        '${widget.number}',
                        style: t.labelSmall?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w700, height: 1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(doc, style: t.titleSmall?.copyWith(fontSize: 14)),
                          if (meta.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(meta, style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                          ],
                        ],
                      ),
                    ),
                    if (url != null) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: l.aiOpenSource,
                        child: Icon(AppIcons.arrowUpRight, size: 18, color: cs.primary),
                      ),
                    ],
                  ],
                ),
                if (snippet.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  AiQuoteBox(
                    child: Text(
                      snippet,
                      style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.45),
                      maxLines: clipped ? 4 : null,
                      overflow: clipped ? TextOverflow.ellipsis : null,
                    ),
                  ),
                  if (long)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: const Size(0, 36),
                        ),
                        onPressed: () => setState(() => _expanded = !_expanded),
                        child: Text(_expanded ? l.aiShowLess : l.aiShowMore),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(String url) async {
    final ok = await Links.openHttps(url);
    if (!ok && mounted) showSnack(context, AppLocalizations.of(context).commonLinkFailed);
  }
}
