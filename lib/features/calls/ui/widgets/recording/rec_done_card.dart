import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_prompt_card.dart';

/// "Yozuv saqlandi · 01:23" — qo'ng'iroq ekranidagi karta (yozib olish
/// kartasi o'rnida — audio ko'rinishda katak ustida, video ko'rinishda panel
/// ustida): hajm, qayerda saqlangani, "Ulashish" va yopish (×). Ko'rinishi —
/// [RecCard] bilan bir xil (qorong'i karta). Qo'ng'iroq davomida tinglash
/// yo'q — ovoz suhbatga eshitilib ketardi.
class RecDoneCard extends ConsumerWidget {
  const RecDoneCard({
    super.key,
    required this.done,
    required this.onDismiss,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 8),
  });

  final RecDone done;
  final VoidCallback onDismiss;

  /// Karta atrofidagi joy (qo'ng'iroq ekrani o'zi beradi — nol).
  final EdgeInsets padding;

  /// Yozuvni tushunarli nom bilan ulashadi (xato bo'lsa — qisqa xabar).
  static Future<void> share(BuildContext context, RecordingFiles files, RecDone done) async {
    final l = AppLocalizations.of(context);
    final path = done.path;
    var ok = false;
    if (path != null) {
      try {
        ok = await files.share(
          path,
          name: RecordingText.shareName(done.recording, fallbackTitle: l.recordingsUntitled),
        );
      } catch (_) {
        ok = false;
      }
    }
    if (!ok && context.mounted) showSnack(context, l.recordingsShareFailed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: padding,
      child: FadeSlideIn(
        child: DecoratedBox(
          decoration: RecCard.decoration,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 6, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Icon(AppIcons.waveform, size: 24, color: AppColors.callBlueOnDark),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: LayoutBuilder(
                                builder: (context, c) {
                                  final parts = [l.callRecordingSaved, RecordingText.duration(done.durationMs)];
                                  final style = RecCard.titleStyle.copyWith(
                                    fontSize: 17,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  );
                                  // Katta matnda eng uzun so'z sig'guncha kichrayadi (bo'linmaydi).
                                  final k = FitText.fit(
                                    parts.join(' '),
                                    style,
                                    scaler: MediaQuery.textScalerOf(context),
                                    direction: Directionality.of(context),
                                    maxWidth: c.maxWidth,
                                  ).scale;
                                  return RecMetaText(parts, style: FitText.scaled(style, k));
                                },
                              ),
                            ),
                            const SizedBox(height: 4),
                            RecMetaText([
                              RecordingText.size(done.sizeBytes),
                              l.callRecordingSavedWhere,
                            ], style: RecCard.leadStyle().copyWith(fontSize: 13.5)),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l.commonClose,
                      onPressed: onDismiss,
                      icon: Icon(AppIcons.close, color: AppColors.callOnDark.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: RecCardButton(
                    label: l.callRecordingShare,
                    onPressed: done.path == null
                        ? null
                        : () => unawaited(share(context, ref.read(recordingFilesProvider), done)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Qo'ng'iroq yopilgandan keyin: "Uchrashuv yozuvi saqlandi · 01:23" va
/// "Ochish" (`rootMessengerKey`, H11 — `CallScreen._close` da). [onOpen] —
/// "Uchrashuv yozuvlari" sahifasini ochish (B: `Routes.recordings`).
void showRecordingSavedSnack(
  ScaffoldMessengerState? messenger,
  AppLocalizations l,
  RecDone done, {
  required VoidCallback onOpen,
}) {
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l.callRecordingSavedAfterCall(RecordingText.duration(done.durationMs))),
        action: SnackBarAction(label: l.callRecordingOpen, onPressed: onOpen),
        duration: const Duration(seconds: 6),
      ),
    );
}
