import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category_counts.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_filter.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/motion.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_labels.dart';

/// Bo'lim filtri (2026-11-18, foydalanuvchi talabi: oddiy va tushunarli):
/// Hammasi, Buyurtmalar, Xabarlar, Hujjatlar — to'rttasi ham doim
/// ko'rinadi (surish shart emas). Buyurtmalar sahifasidagi filtr kabi: kulrang
/// asos ustida tanlangan bo'lak ostidagi oq "tugma" silliq suriladi. Har
/// bo'lakda belgi (nimaligi bir qarashda ko'rinsin), ostida nomi, belgi
/// burchagida o'qilmaganlar soni. "O'qilmagan" almashtirgichi, "Tizim" va
/// "Marketing" bo'limlari olib tashlangan (ular "Hammasi"da ko'rinadi).
class NotificationFilterBar extends StatelessWidget {
  const NotificationFilterBar({super.key, required this.selected, required this.counts, required this.onSelected});

  /// Tanlangan bo'lim (null — hammasi).
  final NotificationCategory? selected;

  /// null — hali yuklanmagan (sonlar ko'rsatilmaydi).
  final NotificationCategoryCounts? counts;
  final ValueChanged<NotificationCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final dur = motionOf(context, const Duration(milliseconds: 240));
    final sections = <NotificationCategory?>[null, ...notificationFilterCategories];
    final index = sections.indexOf(selected).clamp(0, sections.length - 1);
    int count(NotificationCategory? c) => counts == null ? 0 : (c == null ? counts!.total : counts!.of(c));
    // Pastki menyudagi kabi: katta matnda ham nomlar bo'lakdan chiqib ketmasin.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerHighest.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              // Bo'laklar nomiga qarab kengayadi (uzun "Buyurtmalar" — kengroq),
              // nomlar hamma joyda bir xil o'lchamda; sig'masa birdek kichrayadi.
              // Yorliq — Onest (dizayn tizimi: tugma va yorliqlar), harflar orasi zich.
              final labelStyle = (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
                fontSize: 12.5,
                letterSpacing: 0,
              );
              final labels = [for (final s in sections) notificationCategoryLabel(l, s)];
              final fit = _fitLabels(
                labels,
                labelStyle.copyWith(fontWeight: FontWeight.w700),
                c.maxWidth,
                MediaQuery.textScalerOf(context),
              );
              final style = labelStyle.copyWith(fontSize: (labelStyle.fontSize ?? 12) * fit.scale);
              final widths = fit.widths;
              final start = widths.take(index).fold(0.0, (a, b) => a + b);
              final ring = Color.alphaBlend(
                dark ? cs.surfaceContainerHigh : cs.surfaceContainerHighest.withValues(alpha: 0.7),
                theme.scaffoldBackgroundColor,
              );
              final thumb = dark ? cs.surfaceContainerHighest : cs.surface;
              return Stack(
                children: [
                  AnimatedPositionedDirectional(
                    duration: dur,
                    curve: Curves.easeOutCubic,
                    start: start,
                    top: 0,
                    bottom: 0,
                    width: widths[index],
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: thumb,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: dark
                            ? null
                            : [
                                BoxShadow(
                                  color: cs.shadow.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final (i, s) in sections.indexed)
                        SizedBox(
                          width: widths[i],
                          child: _Segment(
                            label: labels[i],
                            labelStyle: style,
                            icon: notificationFilterIcon(s, selected: s == selected),
                            count: count(s),
                            ring: s == selected ? thumb : ring,
                            selected: s == selected,
                            duration: dur,
                            onTap: () => onSelected(s),
                          ),
                        ),
                    ],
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

/// Bo'laklar kengligi va nom shrifti koeffitsienti: har bo'lak — o'z nomi
/// (qalin uslubda o'lchanadi) va ikki chetida kamida [_minPad] joy; ortgan joy
/// bo'laklarga teng bo'linadi. Nomlar sig'masa — hammasi birdek kichrayadi
/// (kamida [_minScale]: 320 pt da katta matn ham oddiy matn o'lchamida
/// qoladi); undan ham tor joyda bo'laklar teng.
({double scale, List<double> widths}) _fitLabels(
  List<String> labels,
  TextStyle style,
  double maxWidth,
  TextScaler scaler,
) {
  final n = labels.length;
  if (!maxWidth.isFinite || maxWidth <= 0) return (scale: 1, widths: List.filled(n, 0));
  final painter = TextPainter(textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1);
  final natural = [
    for (final label in labels)
      (painter
            ..text = TextSpan(text: label, style: style)
            ..layout())
          .width,
  ];
  painter.dispose();
  final room = maxWidth - 2 * _minPad * n;
  final total = natural.fold(0.0, (a, b) => a + b);
  var scale = 1.0;
  if (total > room) scale = room <= 0 ? _minScale : (room / total * 0.97).clamp(_minScale, 1.0);
  final labelWidths = [for (final w in natural) w * scale];
  final extra = (maxWidth - labelWidths.fold(0.0, (a, b) => a + b)) / n;
  // Kichraytirish ham yetmasa (juda tor joy) — bo'laklar teng, uzun nom "…" bilan tugaydi
  // (matn kattalashuvi 1,3 bilan cheklangan — 320 pt da ham bu holatga yetmaydi).
  if (extra < _minPad) return (scale: scale, widths: List.filled(n, maxWidth / n));
  return (scale: scale, widths: [for (final w in labelWidths) w + extra]);
}

/// Bo'lak ichida nomning ikki chetidagi eng kam joy.
const _minPad = 5.0;

/// Nom shrifti shundan kichraymaydi (12,5 → ~6,9; 320 pt va ×1,3 matnda ~10 pt).
const _minScale = 0.55;

/// Bitta bo'lak: belgi (o'qilmaganlar soni burchagida — ko'k, tinch) va
/// ostida nom. Tanlangani ko'k va qalin, qolganlari kulrang. Nomlar hamma
/// bo'lakda bir xil o'lchamda ([labelStyle]); juda uzun bo'lsa ham bo'linmaydi.
class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.labelStyle,
    required this.icon,
    required this.count,
    required this.ring,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final String label;
  final TextStyle labelStyle;
  final IconData icon;
  final int count;

  /// Son belgisi atrofidagi halqa — ostidagi fon rangida (belgidan ajralib tursin).
  final Color ring;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final fg = selected ? cs.primary : cs.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      value: count > 0 ? l.notificationsUnreadCount(count) : null,
      // Ichki matnlar o'rniga bitta tugma: nom, son va bosish amali.
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: fg),
                    duration: duration,
                    builder: (context, color, _) => Icon(icon, size: 22, color: color),
                  ),
                  if (count > 0)
                    PositionedDirectional(
                      start: 13,
                      top: -7,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 19),
                        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: ring, width: 2),
                        ),
                        child: Text(
                          count > 99 ? '99+' : '$count',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onPrimary,
                            fontSize: 10,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              AnimatedDefaultTextStyle(
                duration: duration,
                style: labelStyle.copyWith(color: fg, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                child: Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
