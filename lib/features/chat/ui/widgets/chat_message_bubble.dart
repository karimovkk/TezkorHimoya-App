import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

import '../../data/models/secure_message.dart';
import '../../logic/chat_entry.dart';
import '../../logic/chat_text.dart';
import 'chat_attachment_view.dart';
import 'chat_call_line.dart';
import 'chat_jump.dart';
import 'chat_labels.dart';
import 'chat_voice_message.dart';

/// Bitta xabar pufakchasi: iqtibos, fayl, matn (kontaktlar `•••`), vaqt va
/// yuborish holati (soat → ikki belgi), bloklangan xabar izohi va
/// "yuborilmadi" amallari. Faqat qo'ng'iroq havolasidan iborat xabar —
/// pufakcha emas, "Video qo'ng'iroq boshlandi" qatori ([ChatCallLine.link]).
///
/// Meniki — o'ngda, brend ko'k; suhbatdoshniki — chapda, oq karta. Bir
/// odamning ketma-ket xabarlari ([joinsPrev]) bir-biriga yopishadi: "dum"
/// tomonidagi burchaklar kichik.
///
/// Ovozli xabar — pufak ichidagi pleer ([ChatVoiceMessage]). Iqtibos bosilsa —
/// asl xabarga o'tadi va u yoritiladi ([jumpToChatMessage]); har server
/// xabari shuning uchun langar ([ChatJumpAnchor]).
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.roomId,
    required this.entry,
    required this.mine,
    this.senderLabel,
    this.quoteName,
    this.quoteText,
    this.onLongPress,
    this.onReact,
    this.onRetry,
    this.onDiscard,
    this.joinsPrev = false,
    this.tail = false,
  });

  final String roomId;
  final MessageEntry entry;
  final bool mine;

  /// Guruh xonasida kelgan xabar ustidagi "Ism · Rol" (null — ko'rsatilmaydi).
  final String? senderLabel;
  final String? quoteName;
  final String? quoteText;
  final VoidCallback? onLongPress;

  /// Reaksiya chipini bosish (null — chat faqat o'qish uchun).
  final ValueChanged<String>? onReact;
  final VoidCallback? onRetry;
  final VoidCallback? onDiscard;

  /// Oldingi xabar ham shu odamniki (5 daqiqa ichida) — bitta navbat.
  final bool joinsPrev;

  /// Navbatning oxirgi xabari: pastki burchakda Telegram'dagidek "dum".
  final bool tail;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final m = entry.message;
    // Hamma uchun o'chirilgan (MD 2026-11-26 §12): o'rnida "Xabar o'chirildi" (fayl va ovoz ko'rsatilmaydi).
    final deleted = m.isDeleted;
    final voice = !deleted && m.messageType == 'voice';
    final media = !deleted && (voice || m.messageType == 'file' || m.file != null);
    // Rasm — Telegram'dagidek (2026-11-28, egasi): pufakchani chetigacha to'ldiradi, vaqt rasm ustida.
    final photo = media && !voice && (m.file?.isImage ?? false);
    final raw = deleted ? metadataOnly : bodyTextOf(m);
    // Faylda "[metadata_only]" kerak emas: kartaning o'zi nima ekanini aytadi.
    final body = media && raw == metadataOnly ? '' : raw;
    // Backend qo'ng'iroq boshlanganda yozadigan havola (Zoom yoki
    // `/secure-chats/.../join`) — pufakcha emas, "Video qo'ng'iroq boshlandi"
    // qatori (web `callOnly`). Iqtibosli yoki yuborilmagan xabar — pufakcha.
    if (!media && quoteText == null && !entry.isPending && !entry.isFailed && isCallLinkOnly(body)) {
      return ChatCallLine.link(at: m.createdAt ?? entry.at);
    }
    // Qorong'i temada ham oq matn kontrasti yetarli bo'lsin (tugmalar kabi).
    final bg = mine ? (dark ? AppColors.brandBlue : cs.primary) : (dark ? cs.surfaceContainerHigh : cs.surface);
    final fg = mine ? cs.onPrimary : cs.onSurface;
    final muted = mine ? cs.onPrimary.withValues(alpha: 0.75) : cs.onSurfaceVariant;
    final maxWidth = math.min(MediaQuery.sizeOf(context).width * 0.78, 440.0);
    final lang = Localizations.localeOf(context).languageCode;
    const big = Radius.circular(18);
    const small = Radius.circular(6);
    final shape = mine
        ? BorderRadiusDirectional.only(
            topStart: big,
            bottomStart: big,
            topEnd: joinsPrev ? small : big,
            bottomEnd: tail ? const Radius.circular(3) : small,
          )
        : BorderRadiusDirectional.only(
            topEnd: big,
            bottomEnd: big,
            topStart: joinsPrev ? small : big,
            bottomStart: tail ? const Radius.circular(3) : small,
          );
    final textStyle = theme.textTheme.bodyLarge?.copyWith(color: fg, fontSize: 15.5, height: 1.38);

    // Tahrirlangan xabar: vaqt oldida "tahrirlangan" (Telegram kabi).
    final time = [if (m.editedAt != null && !deleted) l.chatEdited, formatTime(m.createdAt ?? entry.at)].join(' ');
    final timeStyle = theme.textTheme.labelSmall?.copyWith(color: muted, fontSize: 11, fontWeight: FontWeight.w500);
    final stamp = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(time, style: timeStyle),
        if (mine) ...[
          const SizedBox(width: 3),
          Icon(
            entry.isFailed
                ? AppIcons.error
                : entry.isPending
                ? AppIcons.schedule
                : AppIcons.checks,
            size: 15,
            color: muted,
          ),
        ],
      ],
    );

    final hidden = textStyle?.copyWith(fontStyle: FontStyle.italic, color: muted);
    final hiddenText = deleted ? l.chatMessageDeletedPlaceholder : l.chatHiddenContent;
    final InlineSpan? span = body == metadataOnly
        ? TextSpan(text: hiddenText, style: hidden)
        : body.isNotEmpty
        ? _MessageText.spanOf(maskContacts(body), l.chatCallStarted, textStyle)
        : null;
    final Widget? text = body == metadataOnly
        ? Text(hiddenText, style: hidden)
        : body.isNotEmpty
        ? _MessageText(text: maskContacts(body), callLabel: l.chatCallStarted, style: textStyle)
        : null;
    final quote = quoteText;
    final Widget content;
    final barePhoto = photo && quote == null;
    if (barePhoto) {
      // Rasm chetigacha; izohsiz — vaqt va belgi rasm ustida qorong'i kapsulada, izohli — izoh ostida.
      final picture = ChatAttachmentView(roomId: roomId, entry: entry, mine: mine, bare: true);
      content = IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (text == null)
              Stack(
                children: [
                  picture,
                  PositionedDirectional(
                    end: 6,
                    bottom: 6,
                    child: _PhotoStamp(time: time, mine: mine, failed: entry.isFailed, pending: entry.isPending),
                  ),
                ],
              )
            else ...[
              picture,
              Padding(padding: const EdgeInsets.fromLTRB(10, 6, 10, 0), child: text),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 8, 6),
                child: Align(alignment: AlignmentDirectional.centerEnd, child: stamp),
              ),
            ],
          ],
        ),
      );
    } else if (quote == null && !media && text != null && span != null) {
      // Faqat matn: vaqt oxirgi qatorga sig'sa — o'sha qatorda, aks holda pastda.
      content = _StampedText(
        text: text,
        span: span,
        style: textStyle,
        stamp: stamp,
        stampWidth: _textWidth(context, time, timeStyle) + (mine ? 18 : 0),
      );
    } else {
      content = IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (quote != null)
              _Quote(
                name: quoteName ?? '',
                text: quote,
                mine: mine,
                onTap: _quoteTarget.isEmpty
                    ? null
                    : () => jumpToChatMessage(context, roomId: roomId, messageId: _quoteTarget),
              ),
            // Ovozli xabarda vaqt pleerning o'z qatorida (davomiylik bilan yonma-yon).
            if (voice)
              ChatVoiceMessage(roomId: roomId, entry: entry, mine: mine, trailing: text == null ? stamp : null)
            else if (media)
              ChatAttachmentView(roomId: roomId, entry: entry, mine: mine),
            if (text != null)
              Padding(
                padding: EdgeInsets.only(top: media ? 6 : 0),
                child: text,
              ),
            if (!voice || text != null) ...[
              const SizedBox(height: 2),
              Align(alignment: AlignmentDirectional.centerEnd, child: stamp),
            ],
          ],
        ),
      );
    }

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: barePhoto ? EdgeInsets.zero : EdgeInsets.fromLTRB(media ? 6 : 12, media ? 6 : 8, media ? 8 : 10, 6),
      clipBehavior: barePhoto ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: shape,
        border: entry.isFailed ? Border.all(color: cs.error, width: 1.5) : null,
        boxShadow: mine || dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: content,
    );

    final error = cs.error;
    final row = Padding(
      padding: EdgeInsets.only(top: joinsPrev ? 2 : 10),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (senderLabel != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, bottom: 3),
              child: Text(
                senderLabel!,
                style: theme.textTheme.labelMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
              ),
            ),
          GestureDetector(
            onLongPress: onLongPress == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onLongPress!();
                  },
            child: tail && !entry.isFailed && !barePhoto
                ? CustomPaint(
                    painter: _TailPainter(color: bg, mine: mine, rtl: Directionality.of(context) == TextDirection.rtl),
                    child: bubble,
                  )
                : bubble,
          ),
          // Reaksiyalar (MD §13): bosilsa — o'zimnikini qo'yish/olish.
          if (m.reactions.isNotEmpty && !deleted)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                alignment: mine ? WrapAlignment.end : WrapAlignment.start,
                children: [
                  for (final r in m.reactions)
                    _ReactionChip(reaction: r, onTap: onReact == null ? null : () => onReact!(r.emoji)),
                ],
              ),
            ),
          if (m.isBlocked)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.block, size: 14, color: error),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      m.blockReason.trim().isNotEmpty ? localizeServerText(m.blockReason, lang) : l.chatBlocked,
                      style: theme.textTheme.labelSmall?.copyWith(color: error),
                    ),
                  ),
                ],
              ),
            ),
          if (entry.isFailed)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Wrap(
                alignment: mine ? WrapAlignment.end : WrapAlignment.start,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIcons.warning, size: 15, color: error),
                        const SizedBox(width: 4),
                        Text(l.chatSendFailed, style: theme.textTheme.labelMedium?.copyWith(color: error)),
                      ],
                    ),
                  ),
                  if (onRetry != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: onRetry,
                      icon: const Icon(AppIcons.refresh, size: 16),
                      label: Text(l.chatRetrySend),
                    ),
                  if (onDiscard != null)
                    IconButton(
                      tooltip: l.chatDiscard,
                      onPressed: onDiscard,
                      icon: Icon(AppIcons.delete, size: 18, color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    // Iqtibosdan o'tish uchun langar (faqat serverdagi xabar — iqtibos server id'siga bog'lanadi).
    if (entry.isLocal || m.id.isEmpty) return row;
    return ChatJumpAnchor(messageId: m.id, at: entry.at, child: row);
  }

  /// Iqtibos qaysi xabarga ('' — noma'lum).
  String get _quoteTarget {
    final m = entry.message;
    final id = m.replyTo?.id ?? '';
    return id.isNotEmpty ? id : m.replyToId;
  }
}

/// Iqtibos (javob berilgan xabar): pufakcha ichida chap chiziqli quti.
class _Quote extends StatelessWidget {
  const _Quote({required this.name, required this.text, required this.mine, this.onTap});

  final String name;
  final String text;
  final bool mine;

  /// Bosilsa — asl xabarga o'tish (null — bosilmaydi).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final bar = mine ? cs.onPrimary.withValues(alpha: 0.85) : cs.primary;
    final bg = mine
        ? cs.onPrimary.withValues(alpha: 0.15)
        : (dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.07));
    final title = mine ? cs.onPrimary : (dark ? cs.onPrimaryContainer : cs.primary);
    final tap = onTap;
    final decoration = BoxDecoration(
      color: bg,
      border: BorderDirectional(start: BorderSide(color: bar, width: 3)),
    );
    final content = ConstrainedBox(
      // Bosiladigan iqtibos — kamida 48 pt.
      constraints: BoxConstraints(minHeight: tap == null ? 0 : 48),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(9, 6, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ism "…" bilan kesilmaydi (tor pufak, katta matn — ikkinchi qatorga o'tadi).
            Text(
              name,
              style: theme.textTheme.labelMedium?.copyWith(color: title, fontWeight: FontWeight.w700),
            ),
            Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: mine ? cs.onPrimary.withValues(alpha: 0.85) : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
    final Widget box = tap == null
        ? DecoratedBox(decoration: decoration, child: content)
        : Semantics(
            button: true,
            hint: AppLocalizations.of(context).chatToolsQuoteOpen,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: tap,
                child: Ink(decoration: decoration, child: content),
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ClipRRect(borderRadius: BorderRadius.circular(10), child: box),
    );
  }
}

/// Matn; har qo'ng'iroq havolasi ("Video qo'ng'iroq boshlandi" belgisi bilan)
/// almashtiriladi — Zoom havolalari namunaviy, ilova ichidagi qo'ng'iroq
/// esa alohida tugma orqali ochiladi.
class _MessageText extends StatelessWidget {
  const _MessageText({required this.text, required this.callLabel, required this.style});

  final String text;
  final String callLabel;
  final TextStyle? style;

  /// Ko'rsatiladigan matn bo'lagi (o'lchash uchun ham).
  static InlineSpan spanOf(String text, String callLabel, TextStyle? style) {
    final matches = callLinkPattern.allMatches(text).toList();
    if (matches.isEmpty) return TextSpan(text: text);
    final parts = <InlineSpan>[];
    var at = 0;
    for (final match in matches) {
      final before = text.substring(at, match.start).trim();
      if (before.isNotEmpty) parts.add(TextSpan(text: '$before '));
      parts
        ..add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: Icon(AppIcons.video, size: 16, color: style?.color),
            ),
          ),
        )
        ..add(
          TextSpan(
            text: callLabel,
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      at = match.end;
      if (at < text.length) parts.add(const TextSpan(text: ' '));
    }
    final after = text.substring(at).trim();
    if (after.isNotEmpty) parts.add(TextSpan(text: after));
    return TextSpan(children: parts);
  }

  @override
  Widget build(BuildContext context) {
    if (!callLinkPattern.hasMatch(text)) return Text(text, style: style);
    return Text.rich(spanOf(text, callLabel, style), style: style);
  }
}

/// Matn bitta qatordagi kengligi.
double _textWidth(BuildContext context, String text, TextStyle? style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Matn va vaqt (Telegram kabi): vaqt oxirgi qatorga sig'sa — o'sha qatorda
/// o'ngda, sig'masa — keyingi qatorda. Matnning o'zi o'zgarmaydi ([text]),
/// [span] faqat oxirgi qator kengligini o'lchash uchun.
class _StampedText extends StatelessWidget {
  const _StampedText({
    required this.text,
    required this.span,
    required this.style,
    required this.stamp,
    required this.stampWidth,
  });

  final Widget text;
  final InlineSpan span;
  final TextStyle? style;
  final Widget stamp;
  final double stampWidth;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(style: DefaultTextStyle.of(context).style.merge(style), children: [span]),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final lines = painter.computeLineMetrics();
        final last = lines.isEmpty ? 0.0 : lines.last.width;
        final width = painter.width;
        painter.dispose();
        final inline = last + _gap + stampWidth;
        if (inline <= box.maxWidth) {
          return SizedBox(
            width: math.max(width, inline),
            child: Stack(
              children: [
                text,
                PositionedDirectional(end: 0, bottom: 0, child: stamp),
              ],
            ),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [text, const SizedBox(height: 2), stamp],
        );
      },
    );
  }
}

/// Telegram'dagi pufakcha "dumi": pastki burchakdan tashqariga egilgan kichik ilmoq (pufak rangida).
class _TailPainter extends CustomPainter {
  const _TailPainter({required this.color, required this.mine, required this.rtl});

  final Color color;
  final bool mine;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final right = mine != rtl;
    final h = size.height;
    final x = right ? size.width : 0.0;
    final d = right ? 1.0 : -1.0;
    final path = Path()
      ..moveTo(x - d * 10, h)
      ..lineTo(x + d * 6, h)
      ..quadraticBezierTo(x + d * 1, h - 2, x, h - 12)
      ..lineTo(x - d * 10, h - 12)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.color != color || old.mine != mine || old.rtl != rtl;
}

/// Reaksiya: emoji va son; o'zimniki — ko'k chegara.
/// Rasm ustidagi vaqt (Telegram'dagidek): oq matn va belgi qorong'i shaffof kapsulada.
class _PhotoStamp extends StatelessWidget {
  const _PhotoStamp({required this.time, required this.mine, required this.failed, required this.pending});

  final String time;
  final bool mine;
  final bool failed;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Colors.white,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.42), borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(7, 2, 6, 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(time, style: style),
            if (mine) ...[
              const SizedBox(width: 3),
              Icon(
                failed
                    ? AppIcons.error
                    : pending
                    ? AppIcons.schedule
                    : AppIcons.checks,
                size: 14,
                color: Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({required this.reaction, this.onTap});

  final MessageReaction reaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = reaction.mine;
    return Material(
      color: on ? cs.primary.withValues(alpha: 0.14) : cs.surface,
      shape: StadiumBorder(
        side: BorderSide(color: on ? cs.primary : cs.outlineVariant, width: on ? 1.4 : 0.8),
      ),
      child: InkWell(
        key: ValueKey('chat-reaction-${reaction.emoji}'),
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            '${reaction.emoji} ${reaction.count}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: on ? cs.primary : cs.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
