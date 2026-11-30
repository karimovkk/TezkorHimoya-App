import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';

/// Qo'ng'iroq ekranidagi xabar — qorong'i shaffof kapsula (tasdiqlangan
/// prototip `call_v1`, `CallV1Pill`): belgi va oq matn. Uzun matn (ruxsat
/// yo'q, pauza) bir necha qatorga o'tadi — "…" bilan kesilmaydi.
///
/// Doimiy holatlar (pauza, tashkilotchi ovozsiz qildi, ruxsat yo'q, bo'sh
/// xona sanog'i) va qisqa xabarlar ("X qo'shildi", "Qo'ng'iroq video rejimga
/// o'tdi") uchun bitta ko'rinish.
class CallNotice extends StatelessWidget {
  const CallNotice({super.key, required this.icon, required this.text, this.live = false});

  final IconData icon;
  final String text;

  /// Ekran o'quvchiga darhol aytiladi (qisqa xabarlar).
  final bool live;

  static const maxWidth = 340.0;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: live,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.callShade.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.12), width: 0.8),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: ExcludeSemantics(child: Icon(icon, size: 16, color: AppColors.callOnDark)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontFamily: AppText.body,
                    fontSize: 13.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: AppColors.callOnDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
