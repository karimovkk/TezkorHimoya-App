import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'chat_avatar.dart';

/// Sarlavha joylashuvi ([ChatHeaderLayout.of]): nom shrifti koeffitsienti va
/// qatorlari, holat qatorining ko'rinadigan matni ('' — holat qatori yo'q).
class ChatHeaderLayout {
  const ChatHeaderLayout({required this.titleScale, required this.titleLines, required this.subtitle});

  final double titleScale;
  final int titleLines;
  final String subtitle;

  /// Nom bir qatorda shuncha kichrayishi mumkin; undan keyin — ikki qator.
  static const oneLineMin = 0.8;

  /// Ikki qatordagi nomning eng kichik shrifti.
  static const twoLineMin = 0.6;

  /// Holat qatori shu kattalikdan katta matnda ko'rsatilmaydi (nom uchun joy).
  static const subtitleMaxText = 1.3;

  /// Holat qatoridagi belgi va oraliq (13 + 4).
  static const subtitleLead = 17.0;

  static const _sep = ' · ';

  /// Hech narsa "…" bilan kesilmaydi:
  /// - nom bir qatorga sig'masa shrifti [oneLineMin] gacha kichrayadi, shunda
  ///   ham sig'masa — ikki qator ([twoLineMin] gacha), holat qatori yashiriladi;
  /// - holat qatori ("Mijoz · Himoyalangan") sig'masa oxirgi bo'laklari
  ///   tashlanadi (qalqon belgisi qoladi), birinchisi ham sig'masa — yo'q;
  ///   katta matnda ([subtitleMaxText] dan ortiq) — ko'rsatilmaydi.
  static ChatHeaderLayout of({
    required String title,
    required String subtitle,
    required TextStyle titleStyle,
    required TextStyle subtitleStyle,
    required TextScaler scaler,
    required TextDirection direction,
    required double maxWidth,
    required double maxHeight,
  }) {
    final painter = TextPainter(textDirection: direction, textScaler: scaler);
    final width = maxWidth.isFinite ? math.max(0.0, maxWidth) : double.infinity;
    final height = maxHeight.isFinite ? maxHeight : kToolbarHeight;

    ({double w, double h, int lines, double word}) measure(String s, TextStyle style, double k, {double wrap = 0}) {
      painter
        ..text = TextSpan(text: s, style: FitText.scaled(style, k))
        ..layout(maxWidth: wrap > 0 ? wrap : double.infinity);
      final word = painter.minIntrinsicWidth;
      return (w: painter.width, h: painter.height, lines: painter.computeLineMetrics().length, word: word);
    }

    // 1) Nom bir qatorda (kerak bo'lsa kichraytirib).
    var k = 1.0;
    var lines = 1;
    var titleHeight = 0.0;
    final full = measure(title, titleStyle, 1);
    if (full.w > width) {
      k = math.max(oneLineMin, width / full.w * 0.99);
      for (var pass = 0; pass < 3; pass++) {
        final m = measure(title, titleStyle, k);
        if (m.w <= width || k <= oneLineMin) break;
        k = math.max(oneLineMin, k * width / m.w * 0.99);
      }
    }
    final one = measure(title, titleStyle, k);
    if (one.w <= width) {
      titleHeight = one.h;
    } else {
      // 2) Ikki qator: eng katta shrift — so'z kenglikka, ikki qator balandlikka sig'adi.
      lines = 2;
      bool fits(double s) {
        final m = measure(title, titleStyle, s, wrap: width);
        return m.word <= width && m.lines <= 2 && m.h <= height;
      }

      var lo = twoLineMin;
      var hi = 1.0;
      if (fits(hi)) {
        lo = hi;
      } else if (fits(lo)) {
        for (var i = 0; i < 8; i++) {
          final mid = (lo + hi) / 2;
          if (fits(mid)) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
      }
      k = lo;
      titleHeight = measure(title, titleStyle, k, wrap: width).h;
    }

    // 3) Holat qatori: bir qatorga sig'adigan eng uzun boshi.
    var sub = '';
    if (lines == 1 && subtitle.trim().isNotEmpty && scaler.scale(1) <= subtitleMaxText) {
      final parts = subtitle.split(_sep).where((p) => p.trim().isNotEmpty).toList();
      for (var n = parts.length; n > 0 && sub.isEmpty; n--) {
        final s = parts.take(n).join(_sep);
        final m = measure(s, subtitleStyle, 1);
        if (m.w + subtitleLead <= width && titleHeight + m.h <= height) sub = s;
      }
    }
    painter.dispose();
    return ChatHeaderLayout(titleScale: k, titleLines: lines, subtitle: sub);
  }
}

/// Xona sarlavhasi (AppBar ichida): avatar, nom va holat qatori — ulangan
/// bo'lsa ko'k qalqon (ilova rangi: ko'k, to'q, kulrang — yashil emas),
/// ulanayotgan bo'lsa kulrang sinxron belgisi; holat almashganda yumshoq o'tadi.
/// Nom va holat "…" bilan kesilmaydi ([ChatHeaderLayout.of]).
class ChatRoomHeader extends StatelessWidget {
  const ChatRoomHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.avatarName = '',
    this.group = false,
    this.connecting = false,
    this.heroTag,
    this.onTap,
    this.tapLabel = '',
  });

  final String title;
  final String subtitle;
  final String avatarName;
  final bool group;

  /// Xona socketi hali ochilmagan ("Ulanmoqda…").
  final bool connecting;

  /// Avatar suhbatdosh profiliga uchib o'tadi (Telegram'dagidek).
  final Object? heroTag;

  /// Sarlavha bosilsa — suhbatdosh haqida ([tapLabel] — ekran o'quvchi uchun).
  final VoidCallback? onTap;
  final String tapLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final titleStyle = DefaultTextStyle.of(context).style
        .merge(theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700));
    final subtitleStyle = DefaultTextStyle.of(context).style
        .merge(theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant));
    final avatar = ChatAvatar(name: avatarName, group: group, radius: 20);
    final tag = heroTag;
    final row = Row(
      children: [
        if (tag == null)
          avatar
        else
          Hero(
            tag: tag,
            flightShuttleBuilder: (_, _, _, _, to) => FittedBox(child: to.widget),
            child: avatar,
          ),
        const SizedBox(width: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final fit = ChatHeaderLayout.of(
                title: title,
                subtitle: subtitle,
                titleStyle: titleStyle,
                subtitleStyle: subtitleStyle,
                scaler: MediaQuery.textScalerOf(context),
                direction: Directionality.of(context),
                maxWidth: c.maxWidth,
                maxHeight: c.maxHeight,
              );
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: fit.titleLines,
                    softWrap: fit.titleLines > 1,
                    style: FitText.scaled(titleStyle, fit.titleScale),
                  ),
                  if (fit.subtitle.isNotEmpty)
                    AnimatedSwitcher(
                      duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                      layoutBuilder: (current, previous) =>
                          Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                      child: Row(
                        key: ValueKey(fit.subtitle),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            connecting ? AppIcons.sync : AppIcons.shieldCheck,
                            size: 13,
                            color: connecting ? cs.onSurfaceVariant : cs.primary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(child: Text(fit.subtitle, maxLines: 1, softWrap: false, style: subtitleStyle)),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
    final tap = onTap;
    if (tap == null) return row;
    return Semantics(
      button: true,
      label: tapLabel.isEmpty ? null : tapLabel,
      child: InkWell(
        key: const ValueKey('chat-header-open'),
        onTap: tap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: row),
      ),
    );
  }
}
