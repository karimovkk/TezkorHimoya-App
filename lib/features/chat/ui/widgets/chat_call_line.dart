import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import '../../logic/chat_entry.dart';
import 'chat_labels.dart';

/// Tasmadagi qo'ng'iroq — egasi tanlagan prototip (`call_v1`, 2026-11-21):
/// suhbatdosh tomonida (o'zim boshlagan bo'lsam — o'ngda) oq kartochka.
///
/// - Javobsiz: qizil belgi, "Javobsiz qo'ng'iroq", "Audio qo'ng'iroq · 14:05"
///   va pastda to'liq enli "Qayta qo'ng'iroq" (48 pt; [onCallBack] bo'lsa —
///   qo'ng'iroq boshlash huquqi bor va chat yopilmagan).
/// - Bo'lib o'tgan: ko'k belgi, "Audio qo'ng'iroq", "12 daqiqa · 18:40"
///   (javob berilmagan chiquvchi — "Javob berilmadi · 18:40"); bosilsa —
///   qayta qo'ng'iroq ([onCallBack]).
/// - Davom etayotgan: "Qo'ng'iroq boshlandi · 14:05"; bosilsa — qo'shilish
///   ([onJoin]).
///
/// [ChatCallLine.link] — backend yozgan qo'ng'iroq havolasi (Zoom yoki
/// `/secure-chats/.../join`) o'rnida markazdagi kichik "Video qo'ng'iroq
/// boshlandi · 14:05" qatori: havola demo yoki ilovada ochilmaydi.
///
/// [footer] — kartaning pastida, chiziqdan keyin (advokatga Tezkor
/// Himoya'dagi yozuvning "Qo'ng'iroq matni" qatori — `ChatCallTranscriptRow`).
///
/// Matn "…" bilan kesilmaydi: tor ekran va katta matnda qatorga o'tadi.
class ChatCallLine extends StatelessWidget {
  const ChatCallLine({super.key, required CallLineEntry this.entry, this.onCallBack, this.onJoin, this.footer})
    : linkAt = null;

  const ChatCallLine.link({super.key, required DateTime at})
    : entry = null,
      linkAt = at,
      onCallBack = null,
      onJoin = null,
      footer = null;

  final CallLineEntry? entry;

  /// [ChatCallLine.link] dagi xabar vaqti.
  final DateTime? linkAt;

  /// Tugagan qo'ng'iroq: qayta qo'ng'iroq (null — tugma yo'q).
  final VoidCallback? onCallBack;

  /// Davom etayotgan qo'ng'iroq: qo'shilish (null — bosilmaydi).
  final VoidCallback? onJoin;

  /// Kartaning pastki qatori (null — yo'q).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return e == null ? _link(context, linkAt ?? DateTime.now()) : _card(context, e);
  }

  Widget _card(BuildContext context, CallLineEntry e) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final ended = e.kind == CallLineKind.ended;
    final missed = ended && e.missed;
    final kind = e.video ? l.chatVideoCall : l.chatAudioCall;
    final duration = e.duration;
    final state = !ended
        ? l.chatCallLineStarted
        : missed
        ? kind
        : e.noAnswer
        ? l.chatCallNoAnswer
        : duration != null
        ? chatCallDuration(l, duration)
        : l.chatCallLineEnded;
    final callBack = missed ? onCallBack : null;
    final tap = !ended ? onJoin : (missed ? null : onCallBack);
    const big = Radius.circular(18);
    const small = Radius.circular(6);
    final shape = e.outgoing
        ? const BorderRadiusDirectional.only(topStart: big, topEnd: big, bottomStart: big, bottomEnd: small)
        : const BorderRadiusDirectional.only(topStart: big, topEnd: big, bottomEnd: big, bottomStart: small);
    final titleStyle = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 15.5,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: cs.onSurface,
    );
    final subStyle = theme.textTheme.bodyMedium?.copyWith(fontSize: 13, height: 1.3, color: cs.onSurfaceVariant);
    final head = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(14, 12, 18, callBack != null ? 10 : 12),
      child: Row(
        children: [
          Icon(
            missed ? AppIcons.callMissed : (e.video ? AppIcons.videoFill : AppIcons.callFill),
            size: 24,
            color: missed ? cs.error : cs.primary,
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  missed ? l.chatCallMissed : kind,
                  style: _fitWords(context, missed ? l.chatCallMissed : kind, titleStyle!),
                ),
                const SizedBox(height: 1),
                Text('$state · ${formatTime(e.at)}', style: subStyle),
              ],
            ),
          ),
        ],
      ),
    );
    final body = IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          head,
          if (callBack != null) ...[
            Divider(height: 1, thickness: 0.6, color: cs.outlineVariant),
            _CallBackButton(label: l.chatCallBack, onTap: callBack),
          ],
          if (footer case final f?) ...[Divider(height: 1, thickness: 0.6, color: cs.outlineVariant), f],
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Align(
        alignment: e.outgoing ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: math.min(MediaQuery.sizeOf(context).width * 0.78, 440.0)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              boxShadow: dark
                  ? null
                  : [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Material(
              color: dark ? cs.surfaceContainerHigh : cs.surface,
              shape: RoundedRectangleBorder(borderRadius: shape),
              clipBehavior: Clip.antiAlias,
              child: tap == null ? body : InkWell(onTap: tap, child: body),
            ),
          ),
        ),
      ),
    );
  }

  /// Tor ekran va katta matnda uzun so'z ("Аудиозвонок") bo'linmasin: eng
  /// uzun so'z sarlavha joyiga sig'maguncha shrift kichrayadi (0,7 gacha).
  /// `LayoutBuilder` emas — karta `IntrinsicWidth` ichida; joy ekran enidan
  /// hisoblanadi (karta ≤ 78 %, ichki chetlar, belgi).
  static TextStyle _fitWords(BuildContext context, String text, TextStyle style) {
    final room = math.min(MediaQuery.sizeOf(context).width * 0.78, 440.0) - 14 - 18 - 24 - 12;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    var widest = 0.0;
    for (final word in text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    if (widest <= room || widest <= 0) return style;
    return FitText.scaled(style, (room / widest * 0.98).clamp(0.7, 1.0));
  }

  Widget _link(BuildContext context, DateTime at) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.surfaceContainerHigh : cs.surface,
            borderRadius: BorderRadius.circular(999),
            boxShadow: dark
                ? null
                : [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 1))],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.videoFill, size: 15, color: cs.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${l.chatCallStarted} · ${formatTime(at)}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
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

/// "Qayta qo'ng'iroq": kartaning pastida to'liq enli, kamida 48 pt.
class _CallBackButton extends StatelessWidget {
  const _CallBackButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(AppIcons.callFill, size: 19, color: cs.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 15.5,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
