import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/features/sos/ui/widgets/sos_pulse_ring.dart';

/// Qo'ng'iroq markazi (ishonch telefoni): chapda ko'k dumaloq "qo'ng'iroq"
/// tugmasi (ochilganda atrofida halqa uch marta tarqaladi), yonida "Hoziroq
/// qo'ng'iroq qiling" va raqam. Karta bosilsa — telefon ilovasi ochiladi
/// (`Links.call`); ochilmasa raqamni qo'lda terish so'raladi.
class SosHotlineCard extends StatelessWidget {
  const SosHotlineCard({super.key});

  static const _button = 48.0;

  Future<void> _call(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final ok = await Links.call(Env.hotline);
    if (!ok && context.mounted) showSnack(context, l.sosCallFailed(Env.hotline));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: AppCard(
          onTap: () => _call(context),
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
          child: Row(
            children: [
              SosPulseRing(
                size: _button,
                child: DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary),
                  child: SizedBox.square(
                    dimension: _button,
                    child: Icon(AppIcons.callFill, size: 22, color: cs.onPrimary),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.sosCallNow, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    // Raqam bo'linmaydi: tor ekran yoki katta matnda kichrayadi.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        Env.hotline,
                        maxLines: 1,
                        style: theme.textTheme.titleLarge?.copyWith(color: cs.onSurface, letterSpacing: 0.2),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
