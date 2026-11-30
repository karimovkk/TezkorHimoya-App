import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/md_block.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_inline_text.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_quote_box.dart';

/// AI javobi bloklari: "Qisqa javob" ajratilgan qutida, raqamli qoidalar,
/// iqtiboslar, izohlar va bosiladigan qo'shimcha savollar. HTML yo'q —
/// hammasi matn vidjetlari. Matn ilova yozuvida ([serverText]); qo'shimcha
/// savol bosilganda AI'ga asl (backend) matni yuboriladi.
class AiMarkdownView extends StatelessWidget {
  const AiMarkdownView({super.key, required this.blocks, this.cited = const {}, this.onAsk});

  final List<MdBlock> blocks;
  final Map<String, int> cited;

  /// Qo'shimcha savolni yuborish. null — savollar bosilmaydi (faqat oxirgi
  /// javobda faol).
  final ValueChanged<String>? onAsk;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < blocks.length; i++)
          Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 10), child: _block(context, blocks[i])),
      ],
    );
  }

  Widget _block(BuildContext context, MdBlock b) {
    final theme = Theme.of(context);
    final t = theme.textTheme;
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final body = t.bodyMedium?.copyWith(fontSize: 15, height: 1.5, color: cs.onSurface);
    final muted = body?.copyWith(color: cs.onSurfaceVariant);
    switch (b.type) {
      case MdBlockType.lead:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  serverText(context, b.label).toUpperCase(),
                  style: t.labelMedium?.copyWith(
                    color: dark ? cs.onPrimaryContainer : cs.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 4),
                AiInlineText(
                  b.text,
                  style: body?.copyWith(fontSize: 16, fontWeight: FontWeight.w500, height: 1.45),
                  cited: cited,
                ),
              ],
            ),
          ),
        );
      case MdBlockType.heading:
        return Padding(
          padding: const EdgeInsets.only(top: 2),
          child: AiInlineText(b.text, style: t.titleSmall?.copyWith(fontSize: 15.5, height: 1.35), cited: cited),
        );
      case MdBlockType.paragraph:
        return AiInlineText(b.text, style: body, cited: cited);
      case MdBlockType.quote:
        return AiQuoteBox(child: AiInlineText(b.text, style: muted?.copyWith(fontSize: 14), cited: cited));
      case MdBlockType.note:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(AppIcons.info, size: 17, color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AiInlineText(b.text, style: muted?.copyWith(fontStyle: FontStyle.italic, fontSize: 14), cited: cited),
            ),
          ],
        );
      case MdBlockType.footer:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(AppIcons.shieldCheck, size: 16, color: cs.tertiary),
            ),
            const SizedBox(width: 8),
            Expanded(child: AiInlineText(b.text, style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant), cited: cited)),
          ],
        );
      case MdBlockType.followups:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(serverText(context, b.text), style: t.titleSmall),
            for (final q in b.followups)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _FollowUp(text: q, onTap: onAsk == null ? null : () => onAsk!(q)),
              ),
          ],
        );
      case MdBlockType.list:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = 0; j < b.items.length; j++)
              Padding(
                padding: EdgeInsets.only(top: j == 0 ? 0 : 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 30,
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: b.ordered ? _Number(b.start + j) : const _Bullet(),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final part in b.items[j].parts)
                            part.quote
                                ? AiQuoteBox(child: AiInlineText(part.text, style: muted?.copyWith(fontSize: 14), cited: cited))
                                : AiInlineText(part.text, style: body, cited: cited),
                          for (final sub in b.items[j].sub)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(width: 16, child: Text('–', style: muted)),
                                  Expanded(child: AiInlineText(sub, style: body, cited: cited)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
    }
  }
}

/// Raqamli ro'yxat belgisi: och ko'k doira ichida raqam.
class _Number extends StatelessWidget {
  const _Number(this.n);

  final int n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // Raqamga qarab o'lchanadi (joyni to'ldirmaydi), kamida 22 × 22.
    return Padding(
      padding: const EdgeInsets.only(top: 1),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(11),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                '$n',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: dark ? cs.onPrimaryContainer : cs.primary,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Belgili ro'yxat nuqtasi (birinchi qator o'rtasiga tekislangan).
class _Bullet extends StatelessWidget {
  const _Bullet();

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 9, left: 8),
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
      );
}

/// Bosiladigan qo'shimcha savol ("Aniqroq javob uchun"): och ko'k qator.
/// [onTap] null — oldingi javobniki, bosilmaydi (kulrang).
class _FollowUp extends StatelessWidget {
  const _FollowUp({required this.text, required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = onTap != null;
    final dark = theme.brightness == Brightness.dark;
    final fg = on ? (dark ? cs.onPrimaryContainer : cs.primary) : cs.onSurfaceVariant;
    final radius = BorderRadius.circular(14);
    return Material(
      color: on ? (dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.07)) : cs.surfaceContainer,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  serverText(context, text),
                  style: theme.textTheme.bodyMedium?.copyWith(color: fg, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              Icon(AppIcons.arrowUpRight, size: 16, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
