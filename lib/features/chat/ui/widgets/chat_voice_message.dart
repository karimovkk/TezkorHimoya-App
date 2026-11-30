import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart' show voiceTextVisibleProvider;
import 'package:tezkor_himoya_app/core/widgets/voice_text/voice_text_panel.dart';

import '../../logic/chat_entry.dart';
import '../../logic/chat_transcript.dart';
import '../../logic/chat_voice_clip.dart';
import 'chat_labels.dart';

/// Pufakchadagi ovozli xabar: pleer (o'ynatish/pauza, surish, tezlik,
/// davomiylik — [VoiceNotePlayerView]) va ostida "Matnga o'girish" (iOS 26+,
/// telefonning o'zida — [VoiceTextPanel]; ovoz shu pleer yuklagan baytlardan,
/// qayta yuklanmaydi). O'zbekcha (lotin yoki kirill) va ruscha matnni
/// Tezkor Himoya tayyorlaydi ([ChatTranscript.enabled], backend STT
/// 2026-11-23): panel dvigatelsiz telefonda ham chiziladi.
///
/// Yuborilayotgan (yoki yuborilmagan) o'z xabarim — telefondagi faylidan
/// tinglanadi; serverdagisi — Bearer bilan ([chatVoiceClipProvider]).
class ChatVoiceMessage extends ConsumerWidget {
  const ChatVoiceMessage({super.key, required this.roomId, required this.entry, this.mine = false, this.trailing});

  final String roomId;
  final MessageEntry entry;
  final bool mine;

  /// Vaqt qatorining o'ng chetida (pufakchaning vaqti va yuborish holati).
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = entry.message;
    // Mini pleerdagi nom (kim gapiryapti).
    final l = AppLocalizations.of(context);
    final title = mine ? l.chatYouPrefix.replaceAll(':', '').trim() : chatSenderName(l, m.sender?.name);
    final local = entry.localFile;
    final onServer = !entry.isLocal && !entry.isPending && m.id.isNotEmpty;
    if (!onServer) {
      if (local != null && File(local.path).existsSync()) {
        return VoiceNotePlayerView(
          id: chatVoiceKey(roomId, entry.key),
          load: () async => VoiceClip(
            bytes: await File(local.path).readAsBytes(),
            hint: voiceHintOf(local.name),
            duration: local.duration,
          ),
          duration: local.duration,
          levels: local.levels,
          onBrand: mine,
          trailing: trailing,
          title: title,
        );
      }
      return VoiceNotePlayerView(
        id: chatVoiceKey(roomId, entry.key),
        load: null,
        onBrand: mine,
        failed: true,
        trailing: trailing,
      );
    }
    final key = (roomId: roomId, messageId: m.id);
    final clip = ref.watch(chatVoiceClipProvider(key));
    final value = clip.value;
    final player = VoiceNotePlayerView(
      id: chatVoiceKey(roomId, m.id),
      load: value == null ? null : () async => value,
      duration: value?.duration ?? local?.duration,
      levels: local?.levels ?? const [],
      onBrand: mine,
      failed: clip.hasError && !clip.isLoading,
      onRetry: () => ref.invalidate(chatVoiceClipProvider(key)),
      trailing: trailing,
      title: title,
    );
    final server = ref.watch(chatTranscriptEnabledProvider)
        ? ref.read(chatTranscriberProvider).serverFor(roomId, entry)
        : null;
    if (entry.isFailed || (!ref.watch(voiceTextVisibleProvider) && server == null)) return player;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        player,
        const SizedBox(height: 4),
        VoiceTextPanel(
          cacheKey: '$roomId/${m.id}',
          load: () async {
            final c = await ref.read(chatVoiceClipProvider(key).future);
            return DownloadedFile(bytes: c.bytes, fileName: 'voice.${c.hint.isEmpty ? 'webm' : c.hint}');
          },
          onBrand: mine,
          server: server,
        ),
      ],
    );
  }
}
