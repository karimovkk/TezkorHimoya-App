import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'chat_avatar.dart';

/// Xonada boshqa ishtirokchi boshlagan qo'ng'iroq — egasi tanlagan prototip
/// (`call_v1`, ilova ichidagi banner): deyarli qora kapsula, avatar, ism va
/// "[TH] Audio qo'ng'iroq", qizil "Rad etish" va yashil "Qabul qilish"
/// doiralari (egasi qarori 2026-11-21: qabul — yashil, rad — qizil, ko'k
/// rangdan yagona istisno — `AppColors.callAccept` / `callDecline`). Ism va
/// turi bir qatorga sig'masa (tor ekran, katta matn) — tugmalar ostida, nomi
/// bilan. Ism "…" bilan kesilmaydi.
class ChatCallBanner extends StatelessWidget {
  const ChatCallBanner({
    super.key,
    required this.name,
    required this.video,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  /// Chaqiruvchi ismi ('' — "Kiruvchi qo'ng'iroq").
  final String name;
  final bool video;

  /// Qo'shilish so'rovi ketyapti: tugmalar nofaol, qabul tugmasida aylanma.
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  static const _avatar = 50.0;
  static const _button = 48.0;
  static const _kindSize = 13.5;

  /// Turi oldidagi logo eni (matn o'lchami bo'yicha).
  static double _logoWidth(double fontSize) => fontSize * 1.1 * 460 / 512 + 7;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final white = cs.onPrimary;
    final title = name.trim().isEmpty ? l.chatIncomingCall : name.trim();
    final kind = video ? l.chatVideoCall : l.chatAudioCall;
    final nameStyle = theme.textTheme.titleMedium?.copyWith(
      fontSize: 17,
      height: 1.2,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      color: white,
    );
    final kindStyle = theme.textTheme.bodyMedium?.copyWith(
      fontSize: _kindSize,
      height: 1.3,
      color: white.withValues(alpha: 0.66),
    );
    final declineGlyph = Transform.rotate(
      angle: math.pi * 0.75,
      child: Icon(AppIcons.callFill, size: 24, color: white),
    );
    final acceptGlyph = busy
        ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: white))
        : Icon(video ? AppIcons.videoFill : AppIcons.callFill, size: 24, color: white);
    Widget texts() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: nameStyle),
        const SizedBox(height: 2),
        _KindLine(text: kind, style: kindStyle),
      ],
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: dark ? AppColors.nightBar(cs) : Color.lerp(AppColors.brandInk, cs.shadow, 0.3),
            borderRadius: BorderRadius.circular(30),
            border: dark ? Border.all(color: cs.outlineVariant) : null,
            boxShadow: [
              BoxShadow(color: cs.shadow.withValues(alpha: 0.28), blurRadius: 26, offset: const Offset(0, 10)),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              // Ism va turi bir qatorga sig'sa — iPhone'dagidek bitta qator;
              // sig'masa — tugmalar ostida, nomi bilan.
              final textWidth = box.maxWidth - _avatar - 12 - 8 - _button * 2 - 12;
              final scaler = MediaQuery.textScalerOf(context);
              double width(String s, TextStyle? style) {
                final tp = TextPainter(
                  text: TextSpan(text: s, style: DefaultTextStyle.of(context).style.merge(style)),
                  textDirection: Directionality.of(context),
                  textScaler: scaler,
                  maxLines: 1,
                )..layout();
                final w = tp.width;
                tp.dispose();
                return w;
              }

              final oneRow =
                  width(title, nameStyle) <= textWidth &&
                  width(kind, kindStyle) + _logoWidth(scaler.scale(_kindSize)) <= textWidth;
              if (oneRow) {
                return Row(
                  children: [
                    ChatAvatar(name: name, radius: _avatar / 2),
                    const SizedBox(width: 12),
                    Expanded(child: texts()),
                    const SizedBox(width: 8),
                    _RoundButton(
                      label: l.chatCallDismiss,
                      color: AppColors.callDecline,
                      glyph: declineGlyph,
                      onTap: busy ? null : onDecline,
                    ),
                    const SizedBox(width: 12),
                    _RoundButton(
                      label: l.chatCallAccept,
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
                      ChatAvatar(name: name, radius: 22),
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
                            label: l.chatCallDismiss,
                            color: AppColors.callDecline,
                            glyph: declineGlyph,
                            onTap: busy ? null : onDecline,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _PillButton(
                            label: l.chatCallAccept,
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
    );
  }
}

/// "[TH] Audio qo'ng'iroq": kichik logo matn bilan bir oqimda (ikki qatorga
/// o'tsa ham logo matn yonida qoladi).
class _KindLine extends StatelessWidget {
  const _KindLine({required this.text, required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final h = (style?.fontSize ?? 13.5) * 1.1;
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 7),
              child: ExcludeSemantics(
                child: Image.asset('assets/images/logo/mark_dark.png', height: h, width: h * 460 / 512),
              ),
            ),
          ),
          TextSpan(text: text),
        ],
      ),
      style: style,
    );
  }
}

/// Dumaloq tugma (48 pt): rangli doira, oq belgi; yozuvi — ekran o'quvchi va
/// bosib turilganda.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.label, required this.color, required this.glyph, required this.onTap});

  final String label;
  final Color color;
  final Widget glyph;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: color,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: ChatCallBanner._button,
          child: Center(child: glyph),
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final white = theme.colorScheme.onPrimary;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(child: glyph),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 15.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                      color: white,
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
}
