import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/language_picker.dart';

/// Til tanlagich: "🌐 O'zbekcha ⌄". Kirishdan oldin ham tilni almashtirish
/// mumkin bo'lsin.
///
/// Bosilsa, pastdan til tanlash oynasi chiqadi ([showLanguageSheet]): 5 til —
/// o'zbekcha hozirgi lotinda ("eski", standart), yangi lotin alifbosida
/// ("yangi"), kirillda, ruscha va inglizcha (2026-11-18, foydalanuvchi qarori).
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key, this.enabled = true});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final current = ref.watch(appLanguageProvider);
    final name = current.nativeName(l);
    final color = theme.colorScheme.onSurfaceVariant;

    Future<void> pick() async {
      final lang = await showLanguageSheet(context, current: current);
      if (lang != null && lang != current) await ref.read(localeProvider.notifier).set(lang.code);
    }

    return Semantics(
      button: true,
      label: l.commonLanguage,
      value: name,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: enabled ? pick : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.language, size: 18, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
              ),
              const SizedBox(width: 2),
              Icon(AppIcons.expand, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
