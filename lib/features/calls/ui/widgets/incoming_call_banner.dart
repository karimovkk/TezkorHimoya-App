import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';

/// Ilova ochiq turganda kiruvchi qo'ng'iroq — tepada ixcham qora kapsula
/// (tasdiqlangan prototip `call_v1`, 03 — iPhone'dagi "Banner" kabi): avatar,
/// ism, "[TH] Audio qo'ng'iroq", qizil "Rad etish" va yashil "Qabul qilish"
/// doiralari (48 pt). Ism va turi bir qatorga sig'masa (tor ekran, katta
/// matn) — tugmalar ostida, nomi bilan. Ism "…" bilan kesilmaydi.
/// Kapsulaning o'zi bosilsa — to'liq ekranli jiringlash sahifasi ([onOpen]).
///
/// Qo'ng'iroq xostida (`CallHost`, router ustida — Overlay yo'q): tooltip
/// yo'q, tugma yozuvlari `Semantics` da.
class IncomingCallBanner extends StatelessWidget {
  const IncomingCallBanner({
    super.key,
    required this.name,
    required this.kind,
    required this.video,
    required this.onAccept,
    required this.onDecline,
    required this.onOpen,
    this.photoUrl = '',
    this.busy = false,
  });

  /// Chaqiruvchi ismi (yordam xizmatida — xizmat nomi).
  final String name;

  /// Turi: "Audio qo'ng'iroq", "Video uchrashuvga taklif".
  final String kind;
  final bool video;
  final String photoUrl;

  /// Qabul qilinmoqda: tugmalar nofaol, qabul tugmasida aylana.
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onOpen;

  static const _avatar = 50.0;
  static const _button = 48.0;
  static const _kindSize = 13.5;

  static const _nameStyle = TextStyle(
    fontFamily: AppText.display,
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.callOnDark,
  );

  /// Turi oldidagi logo eni (matn o'lchami bo'yicha, `CallKindLine` dagidek).
  static double _logoWidth(double fontSize) => fontSize * 1.1 * 460 / 512 + 7;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kindStyle = CallKindLine.defaultStyle(size: _kindSize, alpha: 0.66);
    const declineGlyph = CallHangUpGlyph(size: 24);
    final acceptGlyph = busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.callOnDark),
          )
        : Icon(video ? AppIcons.videoFill : AppIcons.callFill, size: 24, color: AppColors.callOnDark);
    Widget texts() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, style: _nameStyle),
        const SizedBox(height: 2),
        CallKindLine(text: kind, align: TextAlign.start, style: kindStyle),
      ],
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : onOpen,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.callBanner,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.08), width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: AppColors.callShade.withValues(alpha: 0.28),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                // Ism va turi bir qatorga sig'sa — iPhone'dagidek bitta qator;
                // sig'masa — tugmalar ostida, nomi bilan.
                final textWidth = box.maxWidth - _avatar - 12 - 8 - _button * 2 - 12;
                final scaler = MediaQuery.textScalerOf(context);
                double width(String s, TextStyle style) {
                  final tp = TextPainter(
                    text: TextSpan(text: s, style: style),
                    textDirection: Directionality.of(context),
                    textScaler: scaler,
                    maxLines: 1,
                  )..layout();
                  final w = tp.width;
                  tp.dispose();
                  return w;
                }

                final oneRow =
                    width(name, _nameStyle) <= textWidth &&
                    width(kind, kindStyle) + _logoWidth(scaler.scale(_kindSize)) <= textWidth;
                if (oneRow) {
                  return Row(
                    children: [
                      CallAvatar(name: name, photoUrl: photoUrl, size: _avatar, reserve: false),
                      const SizedBox(width: 12),
                      Expanded(child: texts()),
                      const SizedBox(width: 8),
                      _RoundButton(
                        label: l.callsDecline,
                        color: AppColors.callDecline,
                        glyph: declineGlyph,
                        onTap: busy ? null : onDecline,
                      ),
                      const SizedBox(width: 12),
                      _RoundButton(
                        label: l.callsAccept,
                        color: AppColors.callAccept,
                        glyph: acceptGlyph,
                        onTap: busy ? null : onAccept,
                      ),
                    ],
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        CallAvatar(name: name, photoUrl: photoUrl, size: 44, reserve: false),
                        const SizedBox(width: 12),
                        Expanded(child: texts()),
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
                              color: AppColors.callAccept,
                              glyph: acceptGlyph,
                              onTap: busy ? null : onAccept,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Dumaloq tugma (48 pt): rangli doira, oq belgi; yozuvi — ekran o'quvchida.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.label, required this.color, required this.glyph, required this.onTap});

  final String label;
  final Color color;
  final Widget glyph;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    excludeSemantics: true,
    child: Opacity(
      opacity: onTap == null ? 0.7 : 1,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.callShade.withValues(alpha: 0.14),
          child: SizedBox.square(
            dimension: IncomingCallBanner._button,
            child: Center(child: glyph),
          ),
        ),
      ),
    ),
  );
}

/// Kapsula tugma (tor ekran, katta matn): rangli fon, oq belgi va yozuv.
class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.color, required this.glyph, required this.onTap});

  final String label;
  final Color color;
  final Widget glyph;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    excludeSemantics: true,
    child: Opacity(
      opacity: onTap == null ? 0.7 : 1,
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
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: AppText.display,
                        fontSize: 15.5,
                        height: 1.2,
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
      ),
    ),
  );
}
