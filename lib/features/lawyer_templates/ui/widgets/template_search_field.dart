import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';

/// Yumaloq qidiruv maydoni (Fayllar va mijoz katalogidagi bilan bir xil
/// ko'rinish): yo'riqnoma sig'adigan eng uzun varianti, yozilganda "tozalash".
class TemplateSearchField extends StatelessWidget {
  const TemplateSearchField({super.key, required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: c, width: w),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final hint = HintFit.of(
            context,
            variants: HintFit.variants(l.lawyerTemplatesSearchHints),
            width: c.maxWidth - 48 - 48,
            style: theme.textTheme.bodyLarge,
          );
          return ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => TextField(
              controller: controller,
              onChanged: onChanged,
              inputFormatters: [LengthLimitingTextInputFormatter(120)],
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: hint.text,
                hintStyle: hint.style?.copyWith(
                  color: theme.inputDecorationTheme.hintStyle?.color ?? cs.onSurfaceVariant,
                ),
                hintMaxLines: 1,
                filled: true,
                fillColor: dark ? cs.surfaceContainerLow : cs.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                prefixIcon: const Icon(AppIcons.search, size: 20),
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l.lawyerTemplatesSearchClear,
                        icon: const Icon(AppIcons.close, size: 18),
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                      ),
                border: border(dark ? cs.outlineVariant : cs.surface),
                enabledBorder: border(dark ? cs.outlineVariant : cs.surface),
                focusedBorder: border(cs.primary, 1.4),
              ),
            ),
          );
        },
      ),
    );
  }
}
