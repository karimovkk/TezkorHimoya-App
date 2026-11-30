import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/core/widgets/transcript/call_transcript_screen.dart';

import '../../logic/chat_entry.dart';

/// Tugagan qo'ng'iroq kartasining pastki qatori (faqat advokat va yuristga,
/// faqat Tezkor Himoya'dagi to'xtagan yozuvda): "Qo'ng'iroq matni ›" —
/// bosilsa matn sahifasi ([openCallTranscript]). Ish ketayotgan bo'lsa
/// (shu qurilmada so'ralgan, `Prefs` dagi yozuv) — qum soat va "Matnga
/// o'girilmoqda" (harakatsiz: kutish 20 daqiqadan oshishi mumkin, chat ochiq
/// turganda kadr so'ralmaydi). Qator tarmoq so'rovi yubormaydi; holat sahifada
/// o'qiladi.
class ChatCallTranscriptRow extends ConsumerWidget {
  const ChatCallTranscriptRow({super.key, required this.roomId, required this.callId, this.subtitle = ''});

  final String roomId;
  final String callId;

  /// Sahifa sarlavhasi ostidagi izoh ("Audio qo'ng'iroq · 14:05").
  final String subtitle;

  /// Tasmadagi qo'ng'iroq qatori uchun: tugagan, Tezkor Himoya'dagi yozuvi
  /// to'xtagan va men advokat/yurist bo'lsam — qator, aks holda null.
  static Widget? forLine(WidgetRef ref, {required String roomId, required CallLineEntry entry, String subtitle = ''}) {
    if (entry.kind != CallLineKind.ended || entry.callId.isEmpty || roomId.isEmpty) return null;
    if (!entry.recording.transcribable(callOver: true)) return null;
    final user = ref.read(sessionProvider).user;
    if (user == null || !user.isSeller) return null;
    return ChatCallTranscriptRow(roomId: roomId, callId: entry.callId, subtitle: subtitle);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final running = ref.watch(
      transcriptJobsProvider.select(
        (jobs) => jobs.containsKey(TranscriptJobRecord.keyOf(TranscriptSource.callRecording, roomId, callId)),
      ),
    );
    final style = theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: cs.primary, height: 1.25);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => openCallTranscript(context, roomId: roomId, callId: callId, subtitle: subtitle),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 10, 8),
            child: Row(
              children: [
                Icon(running ? AppIcons.hourglass : AppIcons.chatText, size: 20, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(child: Text(running ? l.transcriptProcessing : l.transcriptCallTitle, style: style)),
                const SizedBox(width: 4),
                Icon(AppIcons.chevronRight, size: 16, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
