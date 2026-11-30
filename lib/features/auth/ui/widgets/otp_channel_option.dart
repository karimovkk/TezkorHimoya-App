import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_channel_text.dart';

/// Kod kanali kartasi: chapda belgi, o'rtada nomi va qisqa izohi, o'ngda
/// tanlov doirasi.
///
/// Belgi fonsiz va bir rangli (`IconTile`, foydalanuvchi talabi: to'rtburchak
/// fon yo'q, rang-barang emas). Tanlanganda karta ko'k ramka oladi, belgi
/// to'liq ko'k bo'ladi (tanlanmaganda — xiraroq), doira ichidagi nuqta
/// sakrab chiqadi.
///
/// Tor kartada (300 pt dan kam — kichik telefon) va katta matnda (×1,6 dan)
/// belgi ko'rsatilmaydi — nom va izohga joy qoladi, ikkala kanal oynada
/// ko'rinib turadi; nom va izoh so'z o'rtasidan bo'linmaydi ([FitText]).
class OtpChannelOption extends StatelessWidget {
  const OtpChannelOption({
    super.key,
    required this.channel,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final OtpChannel channel;
  final bool selected;

  /// null — bosib bo'lmaydi (so'rov ketmoqda).
  final VoidCallback? onTap;

  /// Tanlov doirasi o'rniga boshqa vidjet.
  final Widget? trailing;

  static const _duration = Duration(milliseconds: 220);
  static const _radius = BorderRadius.all(Radius.circular(18));

  /// Shundan tor kartada belgi yo'q (ro'yxatdan o'tishdagi rol joyi bilan bir xil chegara).
  static const _iconMinWidth = 300.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = onTap != null;
    final d = MediaQuery.disableAnimationsOf(context) ? Duration.zero : _duration;
    final big = MediaQuery.textScalerOf(context).scale(14) / 14 >= 1.6;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: trailing == null,
      enabled: enabled,
      child: AnimatedOpacity(
        duration: d,
        opacity: enabled ? 1 : 0.55,
        child: PressScale(
          enabled: enabled,
          child: AnimatedContainer(
            duration: d,
            curve: Curves.ease,
            decoration: BoxDecoration(
              // Tanlanmagani — oyna foni (qorong'i temada karta "chuqur" bo'lib qolmasin).
              color: selected
                  ? cs.primary.withValues(alpha: dark ? 0.14 : 0.05)
                  : (dark ? cs.surfaceContainerLow : cs.surface),
              borderRadius: _radius,
              border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 1.8 : 1.2),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: _radius,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                  child: LayoutBuilder(
                    builder: (context, c) => Row(
                      children: [
                        if (!big && c.maxWidth + 30 >= _iconMinWidth) ...[
                          IconTile(icon: otpChannelIcon(channel), size: 44, selected: selected),
                          const SizedBox(width: 14),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FitText(
                                otpChannelName(l, channel),
                                style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                minScale: 0.8,
                              ),
                              const SizedBox(height: 3),
                              FitText(
                                otpChannelDescription(l, channel),
                                style: (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                                  color: cs.onSurfaceVariant,
                                  height: 1.4,
                                ),
                                minScale: 0.8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        trailing ?? _RadioDot(selected: selected, duration: d),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tanlov doirasi: tanlanganda ichki nuqta "sakrab" chiqadi.
class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected, required this.duration});

  final bool selected;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: duration,
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? cs.primary : cs.outline, width: 2),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: duration,
        curve: Curves.easeOutBack,
        child: DecoratedBox(
          decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 10),
        ),
      ),
    );
  }
}
