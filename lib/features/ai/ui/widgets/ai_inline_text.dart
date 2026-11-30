import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/md_inline.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/source_title.dart';

/// AI javobidagi bitta matn qismi: **qalin**, *kursiv* va havolalar bilan.
/// Havola faqat `https://` bo'lsa bosiladi ([Links.openHttps]); manbalar
/// ro'yxatidagi havola bo'lsa, yoniga manba raqami qo'yiladi.
///
/// Matn bo'laklari ilova yozuvida ([serverText] — kirill, yangi lotin):
/// faqat oddiy matn, belgilash (`**`, havola manzili) va `kod` o'zgarmaydi.
class AiInlineText extends StatefulWidget {
  const AiInlineText(this.text, {super.key, this.style, this.cited = const {}});

  final String text;
  final TextStyle? style;

  /// Manba havolasi → manba raqami (javob ostidagi ro'yxat tartibi).
  final Map<String, int> cited;

  @override
  State<AiInlineText> createState() => _AiInlineTextState();
}

class _AiInlineTextState extends State<AiInlineText> {
  final _recognizers = <TapGestureRecognizer>[];

  void _release() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _release();
    final scheme = Theme.of(context).colorScheme;
    return Text.rich(
      TextSpan(style: widget.style, children: _spans(parseInline(widget.text), scheme, null)),
    );
  }

  List<InlineSpan> _spans(List<MdInline> parts, ColorScheme scheme, TapGestureRecognizer? tap) => [
        for (final p in parts) ..._span(p, scheme, tap),
      ];

  // Bosish faqat barg (eng ichki) bo'lakda ishlaydi, shuning uchun havola
  // tanigichi ichidagi har bir bo'lakka uzatiladi.
  List<InlineSpan> _span(MdInline p, ColorScheme scheme, TapGestureRecognizer? tap) {
    switch (p.type) {
      case MdInlineType.text:
        return [TextSpan(text: serverText(context, p.text), recognizer: tap)];
      case MdInlineType.code:
        return [TextSpan(text: p.text, recognizer: tap)];
      case MdInlineType.bold:
        return [
          TextSpan(style: const TextStyle(fontWeight: FontWeight.w600), children: _spans(p.children, scheme, tap)),
        ];
      case MdInlineType.italic:
        return [
          TextSpan(style: const TextStyle(fontStyle: FontStyle.italic), children: _spans(p.children, scheme, tap)),
        ];
      case MdInlineType.link:
        final number = widget.cited[normSourceUrl(p.url)];
        if (!Links.isHttps(p.url)) {
          return [..._spans(p.children, scheme, tap), if (number != null) TextSpan(text: ' [$number]')];
        }
        final r = TapGestureRecognizer()..onTap = () => _open(p.url);
        _recognizers.add(r);
        return [
          TextSpan(
            style: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.underline,
              decorationColor: scheme.primary.withValues(alpha: 0.4),
            ),
            children: [
              ..._spans(p.children, scheme, r),
              if (number != null) TextSpan(text: ' [$number]', recognizer: r),
            ],
          ),
        ];
    }
  }

  Future<void> _open(String url) async {
    final ok = await Links.openHttps(url);
    if (!ok && mounted) showSnack(context, AppLocalizations.of(context).commonLinkFailed);
  }
}
