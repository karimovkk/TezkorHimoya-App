import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/contact_sla.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_timing.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/live_countdown.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_line.dart';

/// Mijoz bilan bog'lanish muddati (SLA) — ish kartasida holat qatori ostidagi
/// ixcham qator (holat qatori bir marta qoladi):
///
/// - hali bog'lanilmagan — "Mijoz bilan bog'laning · 12:30 qoldi" (bir
///   soatdan ko'p — "2 soat 15 daqiqa qoldi"), ko'k; 5 daqiqadan kam
///   qolganda — qizil; ostida nima bog'lanish hisoblanishi;
/// - muddat o'tdi — "Bog'lanish muddati o'tdi" (qizil). Sanoq ko'z oldida
///   tugasa buyurtma bir marta qayta o'qiladi (buzilishni backend hal qiladi);
/// - bog'lanilgan — "Bog'landingiz: 14:05 · Chat" (kulrang, belgi ko'k).
///
/// Vaqtlar — backenddan (`contact_deadline_at`, `contact_started_at`,
/// `contact_started_channel`). Web: `components/marketplace/order/ContactSla.tsx`.
class ContactSlaLine extends ConsumerWidget {
  const ContactSlaLine({super.key, required this.order});

  final SellerOrder order;

  /// Kanal nomi ('' — aytilmagan).
  static String channelOf(AppLocalizations l, ContactChannel c) => switch (c) {
    ContactChannel.chat => l.sellerOrdersSlaChannelChat,
    ContactChannel.chatFile => l.sellerOrdersSlaChannelFile,
    ContactChannel.audio => l.sellerOrdersSlaChannelAudio,
    ContactChannel.video => l.sellerOrdersSlaChannelVideo,
    ContactChannel.none => '',
  };

  /// Qolgan vaqt: bir soatdan ko'p — soat va daqiqa, aks holda `mm:ss`.
  static String leftText(AppLocalizations l, Duration left) {
    if (left.inHours >= 1) return l.sellerOrdersSlaLeftHours(left.inHours, left.inMinutes % 60);
    return l.sellerOrdersSlaLeftClock(sellerClock(left));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sla = order.contactSla;
    final started = sla.startedAt;
    if (started != null) {
      final now = DateTime.now();
      final local = started.toLocal();
      final today = local.year == now.year && local.month == now.month && local.day == now.day;
      final time = today ? formatTime(started) : formatDateTime(started);
      final channel = channelOf(l, sla.channel);
      return _Line(
        icon: AppIcons.success,
        title: channel.isEmpty ? l.sellerOrdersSlaDoneAt(time) : l.sellerOrdersSlaDone(time, channel),
        muted: true,
      );
    }
    final deadline = sla.deadlineAt;
    if (deadline == null) return const SizedBox.shrink();
    // Ochilganda o'tib bo'lgan muddat uchun qayta o'qish so'ralmaydi.
    return LiveCountdown(
      until: deadline,
      warnBelow: CaseCountdown.lawyerWarn,
      onExpired: () {
        // Buyurtma sahifasida — qayta o'qiladi (boshqa joyda provayder yaratilmaydi).
        if (ref.read(sellerOrderProvider(order.id).exists)) {
          unawaited(ref.read(sellerOrderProvider(order.id).notifier).refresh().catchError((_) {}));
        }
      },
      builder: (context, left) {
        final state = contactSlaStateOf(sla, left);
        final warn = CaseCountdown.warningOf(context);
        if (state == ContactSlaState.late) {
          return _Line(icon: AppIcons.timer, title: l.sellerOrdersSlaLate, hint: l.sellerOrdersSlaHint, danger: true);
        }
        return _Line(
          icon: AppIcons.hourglass,
          title: l.sellerOrdersSlaTitle,
          time: leftText(l, left),
          hint: l.sellerOrdersSlaHint,
          danger: warn,
        );
      },
    );
  }
}

/// Belgi, matn (va vaqt) hamda kulrang izoh — chegarasiz ixcham qator.
class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.title,
    this.time = '',
    this.hint = '',
    this.danger = false,
    this.muted = false,
  });

  final IconData icon;
  final String title;
  final String time;
  final String hint;
  final bool danger;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final accent = danger ? cs.error : blue;
    final base = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: danger ? cs.error : (muted ? cs.onSurfaceVariant : cs.onSurface),
      height: 1.35,
    );
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: TintedGlyph(icon: icon, size: 20, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: title),
                      if (time.isNotEmpty) ...[
                        const TextSpan(text: ' · '),
                        TextSpan(
                          text: time,
                          style: TextStyle(color: accent, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ],
                  ),
                  style: base,
                ),
                if (hint.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
