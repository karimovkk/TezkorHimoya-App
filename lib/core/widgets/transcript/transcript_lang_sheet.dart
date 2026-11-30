import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_transcript.dart' show CallTranscriptLang;
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// "Yozuv qaysi tilda?" — qo'ng'iroq yozuvini matnga o'girishdan oldin
/// (§6 "Files screen" / "Calls"): Avtomatik (standart), O'zbekcha, Русский
/// va izoh "Yozuv rus tilida bo'lsa, «Русский»ni tanlang". Avtomatik
/// aniqlash o'zbekchaga moyil — shuning uchun ruscha alohida taklif qilinadi.
/// Qator bosilsa — o'sha til, yopilsa — null.
Future<CallTranscriptLang?> showCallTranscriptLangSheet(
  BuildContext context, {
  CallTranscriptLang selected = CallTranscriptLang.auto,
}) => showActionSheet<CallTranscriptLang>(
  context,
  padBottom: false,
  builder: (_) => CallTranscriptLangSheet(selected: selected),
);

class CallTranscriptLangSheet extends StatelessWidget {
  const CallTranscriptLangSheet({super.key, this.selected = CallTranscriptLang.auto});

  final CallTranscriptLang selected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final media = MediaQuery.of(context);
    String label(CallTranscriptLang v) => switch (v) {
      CallTranscriptLang.auto => l.transcriptLangAuto,
      CallTranscriptLang.uz => l.transcriptLangUz,
      CallTranscriptLang.ru => l.transcriptLangRu,
    };
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 6), child: SheetTitle(l.transcriptLangTitle)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(AppIcons.info, size: 15, color: cs.onSurfaceVariant),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l.transcriptLangHint,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.fromLTRB(6, 0, 6, 12 + media.padding.bottom),
              children: [
                for (final v in CallTranscriptLang.values)
                  _LangRow(
                    label: label(v),
                    note: v == CallTranscriptLang.auto ? l.transcriptLangAutoNote : null,
                    selected: v == selected,
                    onTap: () => Navigator.of(context).pop(v),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LangRow extends StatelessWidget {
  const _LangRow({required this.label, required this.selected, required this.onTap, this.note});

  final String label;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    const radius = BorderRadius.all(Radius.circular(14));
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? cs.primary.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Tor ekran va katta matnda uzun so'z bo'linmaydi — shrift biroz kichrayadi.
                          FitText(
                            label,
                            style: theme.textTheme.bodyLarge!.copyWith(
                              color: selected ? cs.primary : cs.onSurface,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                            minScale: 0.7,
                          ),
                          if (note case final n?)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(n, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    AnimatedOpacity(
                      opacity: selected ? 1 : 0,
                      duration: motionDurationOf(context, const Duration(milliseconds: 160)),
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(AppIcons.check, size: 14, color: cs.onPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
