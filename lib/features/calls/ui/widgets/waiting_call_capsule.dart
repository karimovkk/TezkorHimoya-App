import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';

/// Qo'ng'iroq paytida kelgan ikkinchi qo'ng'iroq (band holat, tasdiqlangan
/// prototip `call_v1`): tepada qora karta — kim qo'ng'iroq qilyapti va ikki
/// teng tugma: qizil "Rad etish" va yashil "Qabul qilish · hozirgisi tugaydi"
/// (hozirgisi tugab, yangisi ulanadi — [WaitingCallController.endAndAccept]).
///
/// Qo'ng'iroq xostida (`CallHost`, router ustida) — sahifa (Overlay) yo'q,
/// shuning uchun tugma yozuvlari `Semantics` da. Ism "…" bilan kesilmaydi.
class WaitingCallCapsule extends StatelessWidget {
  const WaitingCallCapsule({super.key, required this.waiting, required this.onDecline, required this.onAccept});

  final WaitingCall waiting;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final call = waiting.call;
    final busy = waiting.busy;
    final name = call.isSupport
        ? l.callRingSupport
        : (call.callerName.trim().isNotEmpty ? call.callerName.trim() : l.callsSomeone);
    final kind = call.isMeeting
        ? (call.isVideo ? l.callsIncomingMeet : l.callsIncomingMeetAudio)
        : (call.isVideo ? l.callsIncomingVideo : l.callsIncomingAudio);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.callBanner,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.08), width: 0.8),
            boxShadow: [
              BoxShadow(color: AppColors.callShade.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CallAvatar(
                    name: call.isSupport ? '' : name,
                    photoUrl: call.callerAvatarUrl,
                    size: 44,
                    reserve: false,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontFamily: AppText.display,
                            fontSize: 17,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: AppColors.callOnDark,
                          ),
                        ),
                        const SizedBox(height: 1),
                        CallKindLine(
                          text: kind,
                          align: TextAlign.start,
                          style: CallKindLine.defaultStyle(size: 13.5, alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _PillButton(
                        label: l.callsDecline,
                        color: AppColors.callDecline,
                        glyph: const CallHangUpGlyph(size: 20),
                        onTap: busy ? null : onDecline,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PillButton(
                        label: l.callsAccept,
                        sub: l.callsEndsCurrent,
                        color: AppColors.callAccept,
                        glyph: busy
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.callOnDark),
                              )
                            : Icon(
                                call.isVideo ? AppIcons.videoFill : AppIcons.callFill,
                                size: 19,
                                color: AppColors.callOnDark,
                              ),
                        onTap: busy ? null : onAccept,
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

/// Kapsula tugma: rangli fon, oq belgi va yozuv; [sub] — ostida izoh.
class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.color, required this.glyph, required this.onTap, this.sub});

  final String label;
  final String? sub;
  final Color color;
  final Widget glyph;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: sub == null ? label : '$label, $sub',
    excludeSemantics: true,
    child: Opacity(
      opacity: onTap == null ? 0.6 : 1,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.callShade.withValues(alpha: 0.14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  glyph,
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppText.display,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1,
                            color: AppColors.callOnDark,
                          ),
                        ),
                        if (sub != null)
                          Text(
                            sub!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppText.body,
                              fontSize: 12.5,
                              height: 1.25,
                              color: AppColors.callOnDark.withValues(alpha: 0.86),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
