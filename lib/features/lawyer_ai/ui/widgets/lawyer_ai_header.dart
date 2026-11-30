import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_avatar.dart';

/// Sahifa sarlavhasi: avatar, "TH AI" va ostida — "Ishlar va mijozlar bo'yicha
/// yordamchi" yoki javob kutilayotganda "Javob tayyorlanmoqda…". Panel
/// balandligi o'zgarmaydi: matn kattaligi sarlavhada 1,3 baravardan oshmaydi;
/// ikkinchi qator sig'masa biroz kichrayadi, juda tor bo'lsa — ko'rsatilmaydi
/// (u holat javob kartasida ham bor). "…" bilan kesilmaydi.
class LawyerAiHeader extends StatelessWidget {
  const LawyerAiHeader({super.key, required this.typing});

  final bool typing;

  /// Sarlavhadagi matn kattaligining chegarasi.
  static const maxTextScale = 1.3;

  /// Ikkinchi qator shundan ko'p kichraymaydi (aks holda yashiriladi).
  static const minSubtitleScale = 0.85;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = typing ? l.lawyerAiThinking : l.lawyerAiTagline;
    // "Tungi" sahifada ko'k biroz ochroq — qora-ko'k fonda o'qilsin.
    final blue = theme.brightness == Brightness.dark ? Color.lerp(cs.primary, cs.onPrimary, 0.35)! : cs.primary;
    final style = theme.textTheme.bodySmall?.copyWith(color: typing ? blue : cs.onSurfaceVariant);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: Row(
        children: [
          const LawyerAiAvatar(size: 36),
          const SizedBox(width: 10),
          Flexible(
            child: LayoutBuilder(
              builder: (context, box) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.lawyerAiTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  if (_fits(context, text, style, box.maxWidth / minSubtitleScale))
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: AnimatedSwitcher(
                        duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 220),
                        layoutBuilder: (current, previous) =>
                            Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                        child: Text(text, key: ValueKey(typing), style: style),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// [text] bir qatorda [width] ga sig'adimi (joriy matn kattaligi bilan).
  static bool _fits(BuildContext context, String text, TextStyle? style, double width) {
    if (!width.isFinite) return true;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final ok = painter.width <= width;
    painter.dispose();
    return ok;
  }
}
