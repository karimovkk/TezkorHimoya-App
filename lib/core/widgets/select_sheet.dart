import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';

/// Tanlash oynasidagi bitta variant.
class SelectOption<T> {
  const SelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.destructive = false,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? subtitle;

  /// Chapdagi belgi (ixtiyoriy): doim ko'k; [destructive] — qizil, nofaol — kulrang.
  final IconData? icon;

  /// Xavfli amal (masalan, "O'chirish"): qizil rangda. Faqat amallar ro'yxati uchun.
  final bool destructive;

  /// false — variant kulrang va bosilmaydi.
  final bool enabled;
}

/// Ilova uslubidagi tanlash oynasi — oddiy Material ochiladigan ro'yxat
/// (dropdown, popup menu) o'rniga (foydalanuvchi so'rovi, 2026-11-14).
///
/// - Pastdan chiqadi ([showActionSheet] qobig'ida: ildiz navigatori —
///   pastki menyuni yopadi, tutqich), balandligi variantlar soniga qarab:
///   kam bo'lsa ixcham, ko'p bo'lsa ekranning ko'pi bilan 80%.
/// - Tepada sarlavha ([SheetTitle], chekkadan 20 pt — variantlar matni ham
///   shu chiziqda). Variantlar 8 tadan ko'p bo'lsa, qidiruv maydoni ham bor.
/// - Tanlangan qator ko'k fon va "✓" bilan. Belgilar doim ko'k (xavfli
///   amal — qizil, nofaol variant — kulrang).
/// - Bosilgan variant qaytariladi; oyna yopilsa null.
///
/// [selected] null bo'lsa (amallar ro'yxati) "✓" ko'rsatilmaydi.
Future<T?> showSelectSheet<T>(
  BuildContext context, {
  required String title,
  required List<SelectOption<T>> options,
  T? selected,
  bool? searchable,
  bool useRootNavigator = true,
}) => showActionSheet<T>(
  context,
  useRootNavigator: useRootNavigator,
  // Ro'yxat uy chizig'i ostidan surilib o'tadi — xavfsiz hudud ro'yxat ichida.
  padBottom: false,
  builder: (_) =>
      _SelectSheet<T>(title: title, options: options, selected: selected, searchable: searchable ?? options.length > 8),
);

class _SelectSheet<T> extends StatefulWidget {
  const _SelectSheet({required this.title, required this.options, required this.selected, required this.searchable});

  final String title;
  final List<SelectOption<T>> options;
  final T? selected;
  final bool searchable;

  @override
  State<_SelectSheet<T>> createState() => _SelectSheetState<T>();
}

class _SelectSheetState<T> extends State<_SelectSheet<T>> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<SelectOption<T>> get _visible {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return widget.options;
    return [
      for (final o in widget.options)
        if (o.label.toLowerCase().contains(q) || (o.subtitle ?? '').toLowerCase().contains(q)) o,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final visible = _visible;
    return Padding(
      // Qidiruvda klaviatura ochilsa oyna uning ustiga ko'tariladi.
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: SheetTitle(widget.title)),
            if (widget.searchable)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l.commonSearch,
                    prefixIcon: const Icon(AppIcons.search, size: 20),
                    isDense: true,
                    filled: true,
                    fillColor: cs.surfaceContainerHigh.withValues(alpha: 0.6),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: cs.primary, width: 1.4),
                    ),
                  ),
                ),
              ),
            Flexible(
              child: visible.isEmpty
                  ? Padding(
                      padding: EdgeInsets.fromLTRB(20, 24, 20, 32 + (keyboard > 0 ? 0 : media.padding.bottom)),
                      child: Text(
                        l.commonEmpty,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      // 6 + qator ichidagi 14 = 20 pt: matn sarlavha bilan bir chiziqda.
                      padding: EdgeInsets.fromLTRB(6, 0, 6, 12 + (keyboard > 0 ? 0 : media.padding.bottom)),
                      itemCount: visible.length,
                      itemBuilder: (context, i) {
                        final o = visible[i];
                        return _OptionRow<T>(
                          option: o,
                          selected: widget.selected != null && o.value == widget.selected,
                          onTap: o.enabled ? () => Navigator.of(context).pop(o.value) : null,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bitta variant qatori (≥ 52 pt): belgi (ko'k; xavfli — qizil, nofaol —
/// kulrang), nom va izoh, tanlangani — och ko'k fon va "✓".
class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({required this.option, required this.selected, required this.onTap});

  final SelectOption<T> option;
  final bool selected;

  /// null — nofaol.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final enabled = option.enabled;
    final color = !enabled
        ? cs.onSurfaceVariant
        : option.destructive
        ? cs.error
        : selected
        ? cs.primary
        : cs.onSurface;
    final iconColor = !enabled
        ? cs.onSurfaceVariant.withValues(alpha: 0.6)
        : option.destructive
        ? cs.error
        : cs.primary;
    const radius = BorderRadius.all(Radius.circular(14));
    return Semantics(
      selected: selected,
      button: true,
      enabled: enabled,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? cs.primary.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    if (option.icon != null) ...[
                      Icon(option.icon, size: 22, color: iconColor),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            option.label,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: color,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          if (option.subtitle != null && option.subtitle!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                option.subtitle!,
                                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 12),
                      DecoratedBox(
                        decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(AppIcons.check, size: 14, color: cs.onPrimary),
                        ),
                      ),
                    ],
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
