import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/language_picker.dart' show LanguageBadge;

/// "Ovozli xabar qaysi tilda?" — pastdan chiqadigan tanlash oynasi (ilova
/// uslubidagi til tanlagichi kabi): O'zbekcha, Ruscha, Inglizcha. Holat
/// telefonning o'z ro'yxatidan ([caps]): bir marta yuklanadigan til — izoh
/// bilan; telefon tanimaydigan til — kulrang va bosilmaydi. Telefonning o'zida
/// o'zbekcha yo'q — Tezkor Himoya o'girmasa, halol "Tez orada" yorlig'i
/// (egasi qarori, 2026-11-21). [serverLangs] dagi tilni Tezkor Himoya o'giradi
/// — u doim tayyor va izoh shunga mos; o'zbekcha ikki qator: lotin va kirill
/// yozuvida (backend STT 2026-11-23). Tanlangani — och ko'k fon va "✓".
/// Yopilsa — null.
/// Qobig'i — [showActionSheet] (ildiz navigatori, tutqich, xavfsiz hudud).
Future<VoiceLang?> showVoiceTextLangSheet(
  BuildContext context, {
  required VoiceTextCaps caps,
  VoiceLang? selected,
  Set<VoiceLang> serverLangs = const {},
}) => showActionSheet<VoiceLang>(
  context,
  padBottom: false,
  builder: (_) => VoiceTextLangSheet(caps: caps, selected: selected, serverLangs: serverLangs),
);

class VoiceTextLangSheet extends StatelessWidget {
  const VoiceTextLangSheet({super.key, required this.caps, this.selected, this.serverLangs = const {}});

  final VoiceTextCaps caps;
  final VoiceLang? selected;

  /// Tezkor Himoya o'giradigan tillar (doim tayyor).
  final Set<VoiceLang> serverLangs;

  VoiceLangStatus _statusOf(VoiceLang lang) => serverLangs.contains(lang) ? VoiceLangStatus.ready : caps.of(lang);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 6), child: SheetTitle(l.voiceTextLangTitle)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(AppIcons.lock, size: 15, color: cs.onSurfaceVariant),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    serverLangs.isEmpty ? l.voiceTextLangLead : l.voiceTextLangLeadServer,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              // 6 + qator ichidagi 14 = 20 pt: til nomi sarlavha bilan bir chiziqda.
              padding: EdgeInsets.fromLTRB(6, 0, 6, 12 + media.padding.bottom),
              children: [
                for (final lang in VoiceLang.values)
                  // Kirill matnni faqat Tezkor Himoya beradi.
                  if (lang != VoiceLang.uzCyrl || serverLangs.contains(lang))
                    _LangRow(
                      lang: lang,
                      label: lang == VoiceLang.uz && serverLangs.contains(VoiceLang.uzCyrl)
                          ? l.voiceTextLangUzLatin
                          : lang.label(l),
                      status: _statusOf(lang),
                      selected: lang == selected && _statusOf(lang).selectable,
                      onTap: () => Navigator.of(context).pop(lang),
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
  const _LangRow({
    required this.lang,
    required this.label,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final VoiceLang lang;
  final String label;
  final VoiceLangStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final enabled = status.selectable;
    // Bugun faqat o'zbekcha telefonda yo'q — "tez orada"; boshqa til yo'q bo'lsa — "bu telefonda yo'q".
    final soon = !enabled && lang == VoiceLang.uz;
    final subtitle = switch (status) {
      VoiceLangStatus.download => l.voiceTextLangDownload,
      VoiceLangStatus.setup => l.voiceTextLangSetup,
      VoiceLangStatus.unsupported when !soon => l.voiceTextLangMissing,
      _ => null,
    };
    final color = !enabled
        ? cs.onSurfaceVariant
        : selected
        ? cs.primary
        : cs.onSurface;
    const radius = BorderRadius.all(Radius.circular(14));
    return Semantics(
      selected: selected,
      button: true,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? cs.primary.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onTap : null,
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
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                label,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: color,
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                ),
                              ),
                              if (soon) LanguageBadge(label: l.voiceTextLangSoon),
                            ],
                          ),
                          if (subtitle != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                              ),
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
