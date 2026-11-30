import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_notice.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_pulse.dart';

/// Kiruvchi qo'ng'iroqning to'liq ekrani (tasdiqlangan prototip `call_v1`,
/// 01–02 — "iPhone" uslubi): qorong'i ko'k fon, tepada katta avatar
/// (jiringlash davomida to'lqinlar), katta ism, "[TH] Tezkor Himoya · audio
/// qo'ng'iroq", pastda qizil "Rad etish" va yashil "Qabul qilish"; ustida
/// ixtiyoriy kichik tugmalar — "Xabar" ([onMessage]) va video qo'ng'iroqda
/// "Kamerasiz" ([onNoCamera]).
///
/// Jiringlash sahifasi (`IncomingCallScreen`) va ilova qulfi ustidagi
/// qo'ng'iroq qatlami (faqat "Rad etish" / "Qabul qilish") ishlatadi.
/// [tooltips] false — sahifa (Overlay) yo'q joyda (qulf qatlami): tugma
/// yozuvlari `Semantics` da.
class IncomingCallView extends StatelessWidget {
  const IncomingCallView({
    super.key,
    required this.name,
    required this.kind,
    required this.video,
    required this.ringing,
    required this.accepting,
    required this.onDecline,
    required this.onAccept,
    this.avatarName = '',
    this.photoUrl = '',
    this.topic = '',
    this.error,
    this.onMessage,
    this.onNoCamera,
    this.tooltips = true,
  });

  /// Katta ism (yordam xizmatida — xizmat nomi).
  final String name;

  /// Avatar bosh harflari uchun ism ('' — odam belgisi).
  final String avatarName;
  final String photoUrl;

  /// "[TH] Tezkor Himoya · audio qo'ng'iroq" qatori.
  final String kind;

  /// Uchrashuv mavzusi ('' — yo'q), ilova yozuvida.
  final String topic;

  /// Qabul qilishdagi xato matni (jiringlash davom etmoqda).
  final String? error;
  final bool video;
  final bool ringing;
  final bool accepting;
  final VoidCallback? onDecline;
  final VoidCallback? onAccept;
  final VoidCallback? onMessage;
  final VoidCallback? onNoCamera;
  final bool tooltips;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final err = error;
    return LayoutBuilder(
      builder: (context, box) {
        // Prototipdagidek: ekran balandligi bo'yicha.
        final compact = box.maxHeight < 830;
        final tiny = box.maxHeight < 700;
        final big = tiny ? 70.0 : 78.0;
        Widget small(String label, IconData icon, VoidCallback onTap) => RingActionButton(
          label: label,
          icon: icon,
          size: 54,
          iconSize: 24,
          labelWidth: 120,
          tooltip: tooltips,
          onPressed: ringing ? onTap : null,
        );
        final message = onMessage;
        final noCamera = video ? onNoCamera : null;
        return Stack(
          fit: StackFit.expand,
          children: [
            const CallBackdrop(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: Column(
                          children: [
                            SizedBox(height: tiny ? 12 : (compact ? 20 : 34)),
                            CallAvatar(
                              name: avatarName,
                              photoUrl: photoUrl,
                              size: tiny ? 84 : 120,
                              rings: ringing || accepting ? RingStyle.pulse : RingStyle.none,
                            ),
                            const SizedBox(height: 10),
                            CallName(name, size: compact ? 32 : 34),
                            const SizedBox(height: 10),
                            CallKindLine(text: kind),
                            if (topic.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                topic,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppText.body,
                                  fontSize: 15,
                                  height: 1.35,
                                  color: AppColors.callOnDark.withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                            if (err != null && err.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              CallNotice(icon: AppIcons.offline, text: err, live: true),
                            ],
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                    if (message != null || noCamera != null)
                      Row(
                        children: [
                          if (message != null)
                            Expanded(child: Center(child: small(l.callsMessage, AppIcons.chatFill, message))),
                          if (noCamera != null)
                            Expanded(child: Center(child: small(l.callsNoCamera, AppIcons.callVideoOff, noCamera))),
                        ],
                      ),
                    SizedBox(height: tiny ? 18 : (compact ? 26 : 34)),
                    Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: RingActionButton(
                              label: l.callsDecline,
                              kind: CallButtonKind.decline,
                              size: big,
                              glyph: CallHangUpGlyph(size: big * 0.46),
                              tooltip: tooltips,
                              onPressed: onDecline,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: RingActionButton(
                              label: l.callsAccept,
                              kind: CallButtonKind.accept,
                              size: big,
                              icon: video ? AppIcons.videoFill : AppIcons.callFill,
                              iconSize: big * 0.46,
                              loading: accepting,
                              tooltip: tooltips,
                              onPressed: ringing ? onAccept : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: tiny ? 16 : (compact ? 22 : 30)),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
