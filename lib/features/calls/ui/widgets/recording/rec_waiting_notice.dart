import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';

/// O'zimning yozib olish so'rovim javobi kutilmoqda — qo'ng'iroq xabarlari
/// qatorida (`CallNotice` ko'rinishida; katak va panel ochiq qoladi —
/// kutish paytida ham "Tugatish" va "Ovozsiz" bosiladi): oq aylana,
/// "Mijoz roziligi kutilmoqda" / "Advokat ruxsati kutilmoqda", qolgan
/// soniyalar va "Bekor qilish". Sig'masa — tugma pastki qatorga o'tadi.
class RecWaitingNotice extends StatelessWidget {
  const RecWaitingNotice({super.key, required this.rec, required this.onCancel});

  final CallRecState rec;
  final VoidCallback onCancel;

  /// Kutish bormi (mening so'rovim — ruxsat yoki rozilik).
  static bool shows(CallRecState rec) => rec.waiting;

  static const maxWidth = 340.0;

  static const _text = TextStyle(
    fontFamily: AppText.body,
    fontSize: 13.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: AppColors.callOnDark,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mine = rec.mine;
    final (String title, int left) = switch (mine) {
      RecRequesting() => (l.callRecordingWaitingPermission, mine.left),
      RecConsenting() => (l.callRecordingWaitingConsent, mine.left),
      _ => ('', 0),
    };
    if (title.isEmpty) return const SizedBox.shrink();
    return Semantics(
      container: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.callShade.withValues(alpha: 0.34),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.12), width: 0.8),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox.square(
                        dimension: 15,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.callOnDark),
                      ),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Yangi kutish ekran o'quvchiga bir marta aytiladi
                            // (soniyalar — har soniyada emas).
                            Semantics(liveRegion: true, child: Text(title, style: _text)),
                            Text(
                              l.callRecordingSeconds(left),
                              style: _text.copyWith(
                                fontWeight: FontWeight.w500,
                                color: AppColors.callOnDark.withValues(alpha: 0.62),
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
                _CancelButton(label: l.commonCancel, onTap: onCancel),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Bekor qilish" — oq-shaffof kapsula, bosiladigan joy 48 pt.
class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.callOnDark.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(label, textAlign: TextAlign.center, style: RecWaitingNotice._text.copyWith(fontSize: 14)),
          ),
        ),
      ),
    ),
  );
}
