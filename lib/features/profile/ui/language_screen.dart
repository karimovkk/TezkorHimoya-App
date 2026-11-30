import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/language_picker.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/profile/ui/widgets/group_caption.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/radio_dot.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/theme_mode_card.dart';

/// Ilova tili va mavzu (qurilma / yorug' / qorong'i — kichik ekran namunali
/// kartalar). Faqat qurilmada saqlanadi — backendda UI tili uchun endpoint yo'q.
///
/// Tillar (2026-11-18, foydalanuvchi qarori): o'zbekcha hozirgi lotinda
/// ("eski" yorlig'i, standart), yangi lotin alifbosida ("yangi"), kirillda,
/// ruscha va inglizcha. Har til o'z nomi va yozuvida; o'zbek yozuvlari ostida
/// qisqa izoh. Butun qator bosiladi.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final current = ref.watch(appLanguageProvider);
    final mode = ref.watch(themeModeProvider);
    final themes = {
      ThemeMode.system: l.profileThemeSystem,
      ThemeMode.light: l.profileThemeLight,
      ThemeMode.dark: l.profileThemeDark,
    };
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.profileMenuLanguage)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          FadeSlideIn(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GroupCaption(title: l.profileLanguageSection),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, lang) in AppLanguage.values.indexed) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: 16,
                            endIndent: 16,
                            color: cs.outlineVariant.withValues(alpha: 0.6),
                          ),
                        _LanguageRow(
                          language: lang,
                          selected: lang == current,
                          onTap: () => ref.read(localeProvider.notifier).set(lang.code),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GroupCaption(title: l.profileThemeSection),
                // Kartalar eng balandiga tenglashadi (uzun nom ikki qatorga tushsa ham).
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, e) in themes.entries.indexed) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: ThemeModeCard(
                            mode: e.key,
                            label: e.value,
                            selected: e.key == mode,
                            onTap: () => ref.read(themeModeProvider.notifier).set(e.key),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Til qatori: o'z nomi, yorlig'i ("eski" / "yangi") va izohi, o'ngda tanlov
/// doirasi. Butun qator bosiladi.
class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.language, required this.selected, required this.onTap});

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: LanguageLabel(language: language, selected: selected),
                ),
                const SizedBox(width: 12),
                RadioDot(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
