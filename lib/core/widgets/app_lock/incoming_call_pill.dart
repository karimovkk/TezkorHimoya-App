import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';

/// Qulf ekranidagi kiruvchi qo'ng'iroq yozuvi: kim qo'ng'iroq qilayotgani
/// ko'rsatilmaydi (shaxsiy ma'lumot yo'q) — "javob berish uchun qulfni oching".
class IncomingCallPill extends StatelessWidget {
  const IncomingCallPill({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: cs.onPrimary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ExcludeSemantics(child: Icon(AppIcons.callFill, size: 18, color: cs.onPrimary)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      // Ikki qatorga o'tsa — belgi yonidan chapdan (bir qatorda guruh o'rtada).
                      child: Text(
                        l.securityLockIncomingCall,
                        textAlign: TextAlign.start,
                        style: PinPanelText.messageStrong(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
