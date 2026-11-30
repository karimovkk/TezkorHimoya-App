import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_area_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/practice_areas.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/practice_area_label.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// Kasbiy yo'nalishlarni tanlash sahifasini ochadi (2026-11-21 — to'liq
/// ekranli Material oyna o'rniga oddiy sahifa, ildiz navigatorida). Natija —
/// tanlangan kalitlar; null — o'zgarishsiz qaytildi.
Future<List<String>?> openPracticeAreaPicker(
  BuildContext context, {
  required List<String> selected,
  required bool advocate,
}) => Navigator.of(context, rootNavigator: true).push<List<String>>(
  MaterialPageRoute<List<String>>(
    settings: const RouteSettings(name: PracticeAreaPickerScreen.routeName),
    builder: (_) => PracticeAreaPickerScreen(selected: selected, advocate: advocate),
  ),
);

/// Kasbiy yo'nalishlar (web `LegalServicePicker`): tepada qidiruv va
/// tanlanganlar soni, ostida guruhlar — har biri oq karta (bosilsa ochiladi:
/// "Hammasini tanlash" va yo'nalishlar katakchalari). Yurist faqat advokatga
/// xos bo'lmagan yo'nalishlarni tanlay oladi — yopiq guruh qulf bilan.
/// Pastda "Tayyor"; o'zgarish bilan orqaga qaytilsa — tasdiq so'raladi.
class PracticeAreaPickerScreen extends StatefulWidget {
  const PracticeAreaPickerScreen({super.key, required this.selected, required this.advocate});

  static const routeName = 'seller-practice-areas';

  final List<String> selected;
  final bool advocate;

  @override
  State<PracticeAreaPickerScreen> createState() => _PracticeAreaPickerScreenState();
}

class _PracticeAreaPickerScreenState extends State<PracticeAreaPickerScreen> {
  late final List<String> _sel = [...widget.selected];
  final _open = <String>{};
  String _q = '';
  bool _changed = false;
  bool _leaving = false;

  void _toggle(String key) => setState(() {
    _sel.contains(key) ? _sel.remove(key) : _sel.add(key);
    _changed = true;
  });

  void _toggleAll(List<String> keys) => setState(() {
    final allOn = keys.isNotEmpty && keys.every(_sel.contains);
    if (allOn) {
      _sel.removeWhere(keys.contains);
    } else {
      for (final k in keys) {
        if (!_sel.contains(k)) _sel.add(k);
      }
    }
    _changed = true;
  });

  void _done() {
    setState(() => _leaving = true);
    Navigator.of(context).pop(_sel);
  }

  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final q = _q.trim().toLowerCase();
    final cards = <Widget>[];
    for (final g in practiceAreaGroups) {
      final locked = g.advocateOnly && !widget.advocate;
      final label = practiceAreaLabel(l, g.key);
      final groupMatches = q.isEmpty || label.toLowerCase().contains(q);
      final eligible = g.areasFor(advocate: widget.advocate);
      final shown = eligible.where((k) => groupMatches || practiceAreaLabel(l, k).toLowerCase().contains(q)).toList();
      if (locked) {
        if (groupMatches) cards.add(_LockedGroup(title: label));
        continue;
      }
      if (shown.isEmpty) continue;
      cards.add(
        _GroupCard(
          group: g,
          title: label,
          chosen: eligible.where(_sel.contains).length,
          open: q.isNotEmpty || _open.contains(g.key),
          areas: shown,
          allOn: eligible.isNotEmpty && eligible.every(_sel.contains),
          selected: _sel,
          onHeader: () => setState(() => _open.contains(g.key) ? _open.remove(g.key) : _open.add(g.key)),
          onToggle: _toggle,
          onToggleAll: () => _toggleAll(eligible),
          blue: blue,
        ),
      );
    }
    return PopScope(
      canPop: _leaving || !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerCabinetAreasTitle)),
        bottomNavigationBar: CabinetBottomBar(
          child: WideButton(label: l.commonDone, onPressed: _done),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: AppTextField(
                hint: l.sellerCabinetAreasSearch,
                prefix: const Icon(AppIcons.search, size: 20),
                textInputAction: TextInputAction.search,
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Text(
                l.sellerCabinetAreasSelected(_sel.length),
                style: theme.textTheme.labelLarge?.copyWith(color: blue, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: cards.isEmpty
                  ? EmptyView(icon: AppIcons.duoSearch, message: l.commonEmpty)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: cards.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => cards[i],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bitta guruh: sarlavha (nomi va "N ta tanlandi"), bosilsa ochiladi —
/// "Hammasini tanlash" va yo'nalishlar katakchalari.
class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.title,
    required this.chosen,
    required this.open,
    required this.areas,
    required this.allOn,
    required this.selected,
    required this.onHeader,
    required this.onToggle,
    required this.onToggleAll,
    required this.blue,
  });

  final PracticeAreaGroup group;
  final String title;
  final int chosen;
  final bool open;
  final List<String> areas;
  final bool allOn;
  final List<String> selected;
  final VoidCallback onHeader;
  final ValueChanged<String> onToggle;
  final VoidCallback onToggleAll;
  final Color blue;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onHeader,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FitText(
                              title,
                              minScale: 0.6,
                              style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (chosen > 0) ...[
                              const SizedBox(height: 2),
                              Text(
                                l.sellerCabinetAreasSelected(chosen),
                                style: theme.textTheme.labelMedium?.copyWith(color: blue, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                        child: Icon(AppIcons.expand, size: 20, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SmoothSize(
            child: !open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
                        const SizedBox(height: 4),
                        TickCheckbox(
                          value: allOn,
                          onChanged: (_) => onToggleAll(),
                          label: FitText(
                            l.sellerProfileV3AreasAll,
                            minScale: 0.6,
                            style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        for (final k in areas)
                          TickCheckbox(
                            value: selected.contains(k),
                            onChanged: (_) => onToggle(k),
                            label: FitText(practiceAreaLabel(l, k), minScale: 0.6, style: const TextStyle()),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Faqat advokatlar uchun guruh (yurist tanlay olmaydi): qulf, nomi, izoh.
class _LockedGroup extends StatelessWidget {
  const _LockedGroup({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          IconTile(icon: AppIcons.lock, size: 34, color: cs.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(title, minScale: 0.6, style: theme.textTheme.titleSmall!.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(
                  l.sellerCabinetAreasAdvocateOnly,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
