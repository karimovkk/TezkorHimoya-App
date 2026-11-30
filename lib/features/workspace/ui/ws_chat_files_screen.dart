import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_request_paths.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_api.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/workspace/client_chat_files.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_glyph.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_labels.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_skeleton.dart';

enum _Filter { all, docs, images, voices }

/// Mijoz bilan chatlardagi fayllar (2026-11-26, egasi: "chatdagi hujjat, rasm — mijoz papkasiga; ovozli xabarlar va
/// ularning matni ham chiqib turishi kerak"): filtr «Hammasi» · Hujjatlar · Rasmlar · Ovozli (sonlari bilan; kirishda
/// «Hammasi»). Har qatorda iPhone uslubidagi belgi, nom, "Mijoz yubordi / Siz yubordingiz · hajm · sana". Ovozli
/// xabar ostida — uning matni (tayyor bo'lsa), bo'lmasa "Matnga o'girish". Bosilsa — fayl ochiladi (Bearer bilan,
/// ilova ichidagi ko'ruvchi); "Chat" — o'sha chat. Fayllar nusxalanmaydi — chatdan o'qiladi.
class WsChatFilesScreen extends ConsumerStatefulWidget {
  const WsChatFilesScreen({super.key, required this.clientId, this.title = ''});

  final String clientId;

  /// Mijoz papkasi nomi (sarlavha ostida).
  final String title;

  static Future<void> open(BuildContext context, {required String clientId, String title = ''}) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => WsChatFilesScreen(clientId: clientId, title: title),
        ),
      );

  @override
  ConsumerState<WsChatFilesScreen> createState() => _WsChatFilesScreenState();
}

class _WsChatFilesScreenState extends ConsumerState<WsChatFilesScreen> {
  _Filter _filter = _Filter.all;
  final _opening = <String>{};

  static bool _in(_Filter f, ChatFileItem x) => switch (f) {
    _Filter.all => true,
    _Filter.docs => x.kind == ChatFileKind.document,
    _Filter.images => x.kind == ChatFileKind.image || x.kind == ChatFileKind.video,
    _Filter.voices => x.kind == ChatFileKind.voice,
  };

  Future<void> _open(ChatFileItem f) async {
    final l = AppLocalizations.of(context);
    final path = docRequestFilePath(f.url);
    if (path == null || _opening.contains(f.messageId)) {
      if (path == null) showSnack(context, l.workspaceOpenFailed);
      return;
    }
    setState(() => _opening.add(f.messageId));
    try {
      final file = await ref.read(apiClientProvider).download(path);
      final named = DownloadedFile(
        bytes: file.bytes,
        fileName: f.name,
        contentType: file.contentType ?? (f.mimeType.isEmpty ? null : f.mimeType),
      );
      final ok = await FileOpener.open(named, fallbackName: f.name);
      if (!ok && mounted) showSnack(context, l.workspaceOpenFailed);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _opening.remove(f.messageId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(clientChatFilesProvider(widget.clientId));
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FitText(l.workspaceChatFiles, style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700)),
            if (widget.title.isNotEmpty)
              Text(widget.title, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
      body: async.when(
        skipLoadingOnRefresh: true,
        loading: () => const WsSkeleton(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(clientChatFilesProvider(widget.clientId))),
        data: (all) {
          if (all.isEmpty) {
            return EmptyView(icon: AppIcons.duoChats, message: l.workspaceChatFilesEmpty);
          }
          final shown = [
            for (final f in all)
              if (_in(_filter, f)) f,
          ];
          return RefreshIndicator.adaptive(
            onRefresh: () => ref.refresh(clientChatFilesProvider(widget.clientId).future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(0, 8, 0, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                CapsuleFilterBar<_Filter>(
                  key: const ValueKey('ws-chat-files-filter'),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  value: _filter,
                  onChanged: (f) => setState(() => _filter = f),
                  items: [
                    for (final (f, label) in [
                      (_Filter.all, l.commonAll),
                      (_Filter.docs, l.workspaceChatDocs),
                      (_Filter.images, l.workspaceChatImages),
                      (_Filter.voices, l.workspaceChatVoicesTab),
                    ])
                      CapsuleFilter(value: f, label: label, count: all.where((x) => _in(f, x)).length),
                  ],
                ),
                const SizedBox(height: 14),
                FilterSwitcher(
                  filterKey: _filter,
                  child: shown.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: EmptyView(icon: AppIcons.duoDocument, message: l.workspaceChatFilesNone),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final f in shown)
                              Padding(
                                key: ValueKey('ws-chat-file-${f.roomId}-${f.messageId}'),
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                                child: _Row(
                                  file: f,
                                  opening: _opening.contains(f.messageId),
                                  onOpen: () => unawaited(_open(f)),
                                  onChat: () => openRoute(context, Routes.sellerChat(f.roomId)),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({required this.file, required this.opening, required this.onOpen, required this.onChat});

  final ChatFileItem file;
  final bool opening;
  final VoidCallback onOpen;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final f = file;
    final glyphFile = WorkspaceFile(
      id: f.messageId,
      fileName: f.name,
      mimeType: f.kind == ChatFileKind.voice && f.mimeType.isEmpty ? 'audio/mpeg' : f.mimeType,
      extension: f.extension.isEmpty && f.kind == ChatFileKind.voice ? 'm4a' : f.extension,
      size: f.size,
    );
    final meta = [
      f.fromClient ? l.workspaceChatFromClient : l.workspaceChatFromMe,
      if (f.size > 0) WsLabels.size(l, f.size),
      formatDate(f.createdAt),
    ];
    return AppCard(
      onTap: opening ? null : onOpen,
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 44,
                child: opening
                    ? const Center(
                        child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
                      )
                    : WsGlyph.file(glyphFile),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      f.kind == ChatFileKind.voice ? l.workspaceChatVoiceNote : f.name,
                      minScale: 0.7,
                      style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    RecMetaText(meta, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              IconButton(
                tooltip: l.workspaceChatOpenChat,
                onPressed: onChat,
                icon: Icon(AppIcons.chat, color: cs.primary),
              ),
            ],
          ),
          if (f.kind == ChatFileKind.voice)
            Padding(
              padding: const EdgeInsets.fromLTRB(56, 6, 12, 0),
              child: _VoiceText(file: f),
            ),
        ],
      ),
    );
  }
}

/// Ovozli xabar matni: tayyor — matn; jarayonda — "O'girilmoqda…"; yo'q — "Matnga o'girish" (o'zbekcha).
class _VoiceText extends ConsumerStatefulWidget {
  const _VoiceText({required this.file});

  final ChatFileItem file;

  @override
  ConsumerState<_VoiceText> createState() => _VoiceTextState();
}

class _VoiceTextState extends ConsumerState<_VoiceText> {
  Transcript? _t;
  bool _busy = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    unawaited(_fetch());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final t = await ref.read(transcriptApiProvider).fetchVoice(widget.file.roomId, widget.file.messageId);
      if (!mounted) return;
      setState(() => _t = t);
      if (t.active) _poll = Timer(const Duration(seconds: 5), () => unawaited(_fetch()));
    } catch (_) {
      if (mounted) setState(() => _t = const Transcript());
    }
  }

  Future<void> _request() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final t = await ref
          .read(transcriptApiProvider)
          .requestVoice(widget.file.roomId, widget.file.messageId, lang: 'uz');
      if (!mounted) return;
      setState(() => _t = t);
      if (t.active) _poll = Timer(const Duration(seconds: 5), () => unawaited(_fetch()));
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = _t;
    if (t == null) return const SizedBox(height: 20);
    if (t.ready && t.text.trim().isNotEmpty) {
      return Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
        child: SelectableText(t.text.trim(), style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
      );
    }
    if (t.active || _busy) {
      return Row(
        children: [
          const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 8),
          Text(l.workspaceChatTranscribing, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ],
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: ValueKey('ws-chat-voice-text-${widget.file.messageId}'),
        onPressed: _request,
        style: TextButton.styleFrom(minimumSize: const Size(48, 40)),
        icon: const Icon(AppIcons.textT, size: 18),
        label: Text(l.workspaceChatTranscribe),
      ),
    );
  }
}
