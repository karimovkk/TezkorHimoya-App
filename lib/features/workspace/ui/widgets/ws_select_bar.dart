import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart' show formatVoiceDuration;
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_button_pair.dart';

/// Tanlash rejimidagi pastki panel. 2026-11-28 (egasi: "fayllarni papkalar ichiga ko'chira olish"): har qanday fayl
/// tanlanadi va «Ko'chirish» doim bor; tanlanganlarning hammasi audio yoki video bo'lsa (MOBILE STT §6 "Files
/// screen") — yonida «Matnga o'girish». Bekor qilish — sarlavhadagi "×" (pastda takrorlanmaydi). 429 dan keyin —
/// ustida qolgan vaqt sanog'i ("Biroz kuting"), tugaguncha «Matnga o'girish» nofaol. Panel matni ×1,6 dan
/// oshmaydi — ro'yxatga joy qolsin (oddiy pastki panel kabi).
class WsSelectBar extends StatelessWidget {
  const WsSelectBar({
    super.key,
    required this.onMove,
    this.onConvert,
    this.showConvert = false,
    this.limitedUntil,
    this.onLimitOver,
  });

  /// null — nofaol (hech narsa tanlanmagan).
  final VoidCallback? onMove;

  /// null — nofaol.
  final VoidCallback? onConvert;

  /// «Matnga o'girish» ko'rinadi (tanlanganlarning hammasi audio yoki video).
  final bool showConvert;

  /// 429 — shu vaqtgacha kutiladi.
  final DateTime? limitedUntil;
  final VoidCallback? onLimitOver;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final until = limitedUntil;
    final waiting = showConvert && until != null && until.isAfter(DateTime.now());
    WideButton move({required bool tonal}) => WideButton(
      key: const ValueKey('ws-select-move'),
      label: l.workspaceSelectMove,
      icon: AppIcons.folder,
      kind: tonal ? WideButtonKind.tonal : WideButtonKind.primary,
      onPressed: onMove,
    );
    Widget buttons(bool locked) => showConvert
        ? WsButtonPair(
            first: move(tonal: true),
            second: WideButton(
              key: const ValueKey('ws-stt-convert'),
              label: l.workspaceSttConvert,
              icon: AppIcons.chatText,
              onPressed: locked ? null : onConvert,
            ),
          )
        : move(tonal: false);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: waiting
                ? CaseCountdown(
                    until: until,
                    onExpired: onLimitOver,
                    builder: (context, left) {
                      final locked = left > Duration.zero;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (locked) ...[
                            StateBar(
                              key: const ValueKey('ws-stt-limit'),
                              icon: AppIcons.hourglass,
                              title: l.workspaceSttRateTitle,
                              text: l.workspaceSttRateText,
                              time: formatVoiceDuration(left),
                            ),
                            const SizedBox(height: 10),
                          ],
                          buttons(locked),
                        ],
                      );
                    },
                  )
                : buttons(false),
          ),
        ),
      ),
    );
  }
}
