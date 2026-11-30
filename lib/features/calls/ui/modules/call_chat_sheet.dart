import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_chat.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';

/// Qo'ng'iroq ichidagi chat oynasini ochadi. [onRoomChat] — xona a'zosiga
/// doimiy chat (fayllar va tarix; null — xona a'zosi emas yoki xona yo'q).
Future<void> showCallChatSheet(BuildContext context, {required CallSession session, VoidCallback? onRoomChat}) =>
    showCallFloatingSheet<void>(
      context,
      builder: (_) => CallChatSheet(session: session, onRoomChat: onRoomChat),
    );

/// Uchrashuv chati (web `CallRoom.tsx` "chat" paneli): LiveKit data kanalida,
/// saqlanmaydi — xona a'zosi bo'lmagan taklif qilingan qatnashchida ham
/// ishlaydi. "X qo'shildi / chiqdi" qatorlari, kontaktlar yuborilmaydi
/// (yozish paytida ogohlantirish, "Yuborish" nofaol). Ochiq turganda kelgan
/// xabarlar o'qilgan hisoblanadi.
class CallChatSheet extends ConsumerStatefulWidget {
  const CallChatSheet({super.key, required this.session, this.onRoomChat});

  final CallSession session;
  final VoidCallback? onRoomChat;

  @override
  ConsumerState<CallChatSheet> createState() => _CallChatSheetState();
}

class _CallChatSheetState extends ConsumerState<CallChatSheet> {
  final _draft = TextEditingController();
  final _scroll = ScrollController();
  late final CallChatController _chat;
  bool _sending = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _chat = ref.read(callChatProvider(widget.session).notifier);
    Future.microtask(() {
      if (mounted) _chat.setOpen(true);
    });
  }

  @override
  void dispose() {
    final chat = _chat;
    Future.microtask(() => chat.setOpen(false));
    _draft.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _failed = false;
    });
    final r = await _chat.send(_draft.text);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _failed = r == CallChatSend.failed;
      if (r == CallChatSend.sent) _draft.clear();
    });
    if (r == CallChatSend.sent) _toEnd();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final messages = ref.watch(callChatProvider(widget.session).select((c) => c.messages));
    ref.listen(callChatProvider(widget.session).select((c) => c.messages.length), (_, _) => _toEnd());
    final check = CallChatController.check(_draft.text);
    final contacts = check == CallChatSend.contacts;
    final canSend = check == CallChatSend.sent && !_sending;
    final room = widget.onRoomChat;
    return CallFloatingSheet(
      expand: true,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sarlavha, izoh va xona chati xabarlar bilan birga suriladi — past
          // ekranda va katta matnda ham yozish maydoni joyida qoladi.
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: 6),
              children: [
                CallSheetHeader(l.callRoomChatTitle),
                const SizedBox(height: 4),
                Text(l.callRoomChatNote, textAlign: TextAlign.center, style: CallSheetText.small()),
                if (room != null) ...[
                  const SizedBox(height: 6),
                  CallSheetRow(
                    icon: AppIcons.chats,
                    title: l.callRoomRoomChat,
                    subtitle: l.callRoomRoomChatHint,
                    chevron: true,
                    onTap: () {
                      Navigator.of(context).pop();
                      room();
                    },
                  ),
                  const CallSheetDivider(indent: 0),
                ],
                const SizedBox(height: 6),
                if (messages.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
                    child: Column(
                      children: [
                        Icon(AppIcons.chatText, size: 34, color: AppColors.callOnDark.withValues(alpha: 0.45)),
                        const SizedBox(height: 10),
                        Text(l.callRoomChatEmpty, textAlign: TextAlign.center, style: CallSheetText.lead(alpha: 0.6)),
                      ],
                    ),
                  )
                else
                  for (final m in messages) CallChatBubble(key: ValueKey(m.id), message: m),
              ],
            ),
          ),
          if (contacts || _failed)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  contacts ? l.callRoomChatContacts : l.callRoomChatFailed,
                  style: CallSheetText.small(alpha: 1, color: AppColors.callMissed),
                ),
              ),
            ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final hintStyle = CallSheetText.row(
                      weight: FontWeight.w400,
                      color: AppColors.callOnDark.withValues(alpha: 0.45),
                    );
                    // Yo'riqnoma bir qatorda sig'adigan eng uzuni ("…" yo'q).
                    final hint = HintFit.of(
                      context,
                      variants: [l.callRoomChatHint, l.callsMessage],
                      // Ichki chetlar (2 × 16) va chegara/zaxira.
                      width: box.maxWidth - 40,
                      style: hintStyle,
                    );
                    return TextField(
                      controller: _draft,
                      onChanged: (_) => setState(() => _failed = false),
                      minLines: 1,
                      maxLines: 4,
                      maxLength: CallChatController.maxLength,
                      textInputAction: TextInputAction.newline,
                      keyboardType: TextInputType.multiline,
                      style: CallSheetText.row(weight: FontWeight.w400),
                      cursorColor: AppColors.callBlueOnDark,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: hint.text,
                        hintMaxLines: 1,
                        hintStyle: hint.style ?? hintStyle,
                        filled: true,
                        fillColor: AppColors.callOnDark.withValues(alpha: 0.08),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: contacts ? AppColors.callMissed : AppColors.callOnDark.withValues(alpha: 0.12),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: contacts ? AppColors.callMissed : AppColors.callOnDark.withValues(alpha: 0.12),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: contacts ? AppColors.callMissed : AppColors.callBlueOnDark),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: l.commonSend,
                child: Semantics(
                  button: true,
                  enabled: canSend,
                  label: l.commonSend,
                  excludeSemantics: true,
                  child: Material(
                    color: canSend ? AppColors.dark.primary : AppColors.callOnDark.withValues(alpha: 0.12),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: canSend ? () => unawaited(_send()) : null,
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: _sending
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.callOnDark),
                                )
                              : Icon(
                                  AppIcons.sendFill,
                                  size: 22,
                                  color: AppColors.callOnDark.withValues(alpha: canSend ? 1 : 0.45),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chat xabari: menikida — o'ngda ko'k, boshqanikida — chapda shisha va ism,
/// tizim qatori ("X qo'shildi") — o'rtada kulrang.
class CallChatBubble extends StatelessWidget {
  const CallChatBubble({super.key, required this.message});

  final CallChatMessage message;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = message;
    final name = m.name.isNotEmpty ? m.name : l.callsSomeone;
    final time = formatTime(m.at);
    if (m.system) {
      final text = m.kind == CallChatKind.joined ? l.callsJoined(name) : l.callsLeft(name);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        child: Text('$text · $time', textAlign: TextAlign.center, style: CallSheetText.small(alpha: 0.5)),
      );
    }
    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.74),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: m.mine ? AppColors.dark.primary : AppColors.callOnDark.withValues(alpha: 0.1),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(m.mine ? 18 : 6),
            bottomRight: Radius.circular(m.mine ? 6 : 18),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!m.mine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: FitText(
                    name,
                    minScale: 0.5,
                    style: TextStyle(
                      fontFamily: AppText.body,
                      fontSize: 13,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: AppColors.callBlueOnDark,
                    ),
                  ),
                ),
              Text(
                m.text,
                style: const TextStyle(
                  fontFamily: AppText.body,
                  fontSize: 15.5,
                  height: 1.35,
                  color: AppColors.callOnDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(time, style: CallSheetText.small(alpha: m.mine ? 0.75 : 0.5).copyWith(fontSize: 11.5)),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Align(alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft, child: bubble),
    );
  }
}
