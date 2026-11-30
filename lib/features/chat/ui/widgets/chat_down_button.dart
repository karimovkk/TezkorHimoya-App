import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

import '../../logic/chat_entry.dart';
import '../../logic/chat_room_controller.dart';
import '../../logic/chat_text.dart';

/// "Pastga" tugmasi (tasma yuqoriga surilganda chiqadi). Tugma chiqqandan
/// keyin suhbatdoshdan kelgan xabarlar sanaladi (web `unseen`: o'zimniki va
/// xona izohlari sanalmaydi) — bo'lsa, doira o'rnida kapsula "↓ N ta yangi".
/// Pastga qaytilganda (tugma yashiringanda) son nolga tushadi.
///
/// Faqat tugma qayta quriladi: tasma va pufakchalar bunga bog'liq emas.
class ChatDownButton extends ConsumerStatefulWidget {
  const ChatDownButton({super.key, required this.roomId, required this.visible, required this.onPressed});

  final String roomId;
  final bool visible;
  final VoidCallback onPressed;

  /// Tugma chiqqandan keyin kelgan, sanaladigan xabarlar.
  static int unseen(List<ChatEntry> entries, Set<String> seen, String me) {
    var n = 0;
    for (final e in entries) {
      if (e is! MessageEntry || seen.contains(e.key)) continue;
      final m = e.message;
      if ((me.isNotEmpty && m.senderId == me) || noticeMessageTypes.contains(m.messageType)) continue;
      if (isSkippedMessage(m)) continue;
      n++;
    }
    return n;
  }

  @override
  ConsumerState<ChatDownButton> createState() => _ChatDownButtonState();
}

class _ChatDownButtonState extends ConsumerState<ChatDownButton> {
  /// Tugma chiqqan paytdagi qatorlar.
  Set<String>? _seen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    var count = 0;
    if (widget.visible) {
      final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
      final entries = ref.watch(chatRoomProvider(widget.roomId).select((v) => v.value?.entries));
      // Tarix hali kelmagan bo'lsa — sanoq boshlanmaydi (tarixdagilar "yangi" emas).
      if (entries != null) {
        final seen = _seen ??= {for (final e in entries) e.key};
        count = ChatDownButton.unseen(entries, seen, me);
      }
    } else {
      _seen = null;
    }
    final motion = motionDurationOf(context, const Duration(milliseconds: 200));
    final tooltip = l.chatScrollDown;
    final Widget button = count == 0
        ? IconButton(
            tooltip: tooltip,
            onPressed: widget.onPressed,
            icon: Icon(AppIcons.arrowDown, size: 20, color: cs.onSurfaceVariant),
          )
        : Semantics(
            button: true,
            label: '${l.chatToolsNewMessages(count)} · $tooltip',
            excludeSemantics: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const ValueKey('chat-down-new'),
                customBorder: const StadiumBorder(),
                onTap: widget.onPressed,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIcons.arrowDown, size: 18, color: cs.primary),
                        const SizedBox(width: 6),
                        Text(
                          l.chatToolsNewMessages(count),
                          style: theme.textTheme.labelLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
    return IgnorePointer(
      ignoring: !widget.visible,
      child: AnimatedScale(
        scale: widget.visible ? 1 : 0.6,
        duration: motion,
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: widget.visible ? 1 : 0,
          duration: motion,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: dark ? cs.surfaceContainerHigh : cs.surface,
              border: dark ? Border.all(color: cs.outlineVariant) : null,
              boxShadow: dark
                  ? null
                  : [BoxShadow(color: cs.shadow.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: button,
          ),
        ),
      ),
    );
  }
}
