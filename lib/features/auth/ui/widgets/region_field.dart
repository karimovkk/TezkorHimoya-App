import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';
import 'package:tezkor_himoya_app/core/regions/regions_provider.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';

/// Viloyat nomi ilova tilida ([regionLabelOf]: bugun — qisqa nom; egasi
/// qarori 4 bilan [regionFullLabels] yoqilsa — backend nomi `GET /regions`).
String uzRegionLabel(AppLocalizations l, UzRegion r) => regionLabelOf(l, r.wire);

/// Viloyat tanlash (majburiy maydon). Bosilsa, pastdan 14 ta viloyat ro'yxati
/// chiqadi (qidiruv bilan) — oddiy ochiladigan menyu emas. Uzun nom
/// ("Qoraqalpog'iston Respublikasi") "…" bilan kesilmaydi — o'raladi.
///
/// Nomlar [regionLabelOf] dan; backend nomlari ([regionsProvider]) kelganda
/// qayta chiziladi. Ro'yxatdan o'tish oflayn ham ishlaydi — kalitlar
/// mahalliy, nomlar ARB'da.
class RegionField extends ConsumerWidget {
  const RegionField({super.key, required this.value, required this.onChanged, this.errorText, this.enabled = true});

  final UzRegion? value;
  final ValueChanged<UzRegion?> onChanged;

  /// Server (422) xatosi.
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Nomlar kelganda qayta chiziladi.
    ref.watch(regionsProvider);
    final l = AppLocalizations.of(context);
    return AppSelectField<UzRegion>(
      value: value,
      label: l.authRegion,
      errorText: errorText,
      onChanged: enabled ? onChanged : null,
      validator: (v) => v == null ? l.commonRequired : null,
      fitValue: true,
      options: [for (final r in UzRegion.values) SelectOption(value: r, label: uzRegionLabel(l, r))],
    );
  }
}
