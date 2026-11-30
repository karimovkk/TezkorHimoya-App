import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Ro'yxat oxiri: keyingi sahifa yuklanmoqda (kichik aylana) yoki xato
/// ("qayta urinish" — och ko'k keng tugma, nomi "…" bilan kesilmaydi).
class DocLoadMore extends StatelessWidget {
  const DocLoadMore({super.key, required this.loading, required this.failed, required this.onRetry});

  final bool loading;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(18),
        child: Center(
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
          ),
        ),
      );
    }
    if (failed) {
      // Nomi kesilmaydi (tor ekran, katta matnda o'raladi).
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: WideButton(
          label: l.documentsLoadMoreFailed,
          icon: AppIcons.refresh,
          kind: WideButtonKind.tonal,
          height: 46,
          onPressed: onRetry,
        ),
      );
    }
    return const SizedBox(height: 8);
  }
}
