import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';

/// Mijozlar qidiruvi: yumaloq oq maydon, chapda lupa, yozilganda o'ngda "×".
/// Yo'riqnoma — maydonga bir qatorda to'liq sig'adigan eng uzun variant
/// ([HintFit]; "…" bilan kesilmaydi).
class ClientsSearchField extends StatelessWidget {
  const ClientsSearchField({super.key, required this.controller, required this.onChanged, required this.onClear});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  static const height = 50.0;

  /// Lupa joyi (chap 14 + belgi 21 + 10).
  static const _prefix = 45.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(borderRadius: radius, borderSide: side);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: height),
        child: LayoutBuilder(
          builder: (context, c) {
            final hint = HintFit.of(
              context,
              variants: HintFit.variants(l.sellerClientsSearchHints),
              width: c.maxWidth - _prefix - 48,
              style: theme.textTheme.bodyLarge?.merge(theme.inputDecorationTheme.hintStyle),
            );
            return ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                onChanged: onChanged,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: hint.text,
                  hintStyle: hint.style,
                  hintMaxLines: 1,
                  filled: true,
                  fillColor: dark ? cs.surfaceContainerHigh : cs.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: border(),
                  enabledBorder: border(dark ? BorderSide(color: cs.outlineVariant) : BorderSide.none),
                  focusedBorder: border(BorderSide(color: cs.primary, width: 1.4)),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 14, right: 10),
                    child: Icon(AppIcons.search, size: 21, color: cs.onSurfaceVariant),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: _prefix, minHeight: 24),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.commonReset,
                          icon: Icon(AppIcons.close, size: 18, color: cs.onSurfaceVariant),
                          onPressed: onClear,
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
