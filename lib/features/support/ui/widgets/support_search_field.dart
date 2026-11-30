import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/support/logic/support_search.dart';

/// Yordam ro'yxatidagi qidiruv maydoni ([supportSearchProvider]): yozilganda
/// suhbatlar darhol toraytiriladi; "×" — tozalash.
class SupportSearchField extends ConsumerStatefulWidget {
  const SupportSearchField({super.key});

  @override
  ConsumerState<SupportSearchField> createState() => _SupportSearchFieldState();
}

class _SupportSearchFieldState extends ConsumerState<SupportSearchField> {
  late final _text = TextEditingController(text: ref.read(supportSearchProvider));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // Tashqaridan tozalansa ("Qidiruvni tozalash") — maydon ham bo'shaydi.
    ref.listen<String>(supportSearchProvider, (_, next) {
      if (next != _text.text) _text.text = next;
    });
    final query = ref.watch(supportSearchProvider);
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: side);
    return TextField(
      controller: _text,
      onChanged: ref.read(supportSearchProvider.notifier).set,
      textInputAction: TextInputAction.search,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        hintText: l.supportSearchHint,
        hintMaxLines: 2,
        isDense: true,
        filled: true,
        fillColor: dark ? cs.surfaceContainerLow : cs.surface,
        prefixIcon: Icon(AppIcons.search, size: 20, color: cs.onSurfaceVariant),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: l.supportSearchClear,
                icon: const Icon(AppIcons.close, size: 18),
                onPressed: () {
                  _text.clear();
                  ref.read(supportSearchProvider.notifier).clear();
                },
              ),
        border: border(),
        enabledBorder: dark ? border(BorderSide(color: cs.outlineVariant)) : border(),
        focusedBorder: border(BorderSide(color: cs.primary, width: 1.4)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
