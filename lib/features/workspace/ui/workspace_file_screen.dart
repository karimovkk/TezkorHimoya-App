import 'dart:async';

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/file_comment.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/file_version.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/file_notes_controller.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_controller.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/ws_stt_controller.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_transcript_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/ws_file_opener.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_button_pair.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_labels.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_version_sheet.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_name_text.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_stt_sheet.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_stt_text.dart';

/// Qaysi kapsula ochiq turadi.
enum WsFileFocus { comments, versions }

/// "Fayl haqida": fayl kartasi (nom, tur, hajm, sana, joylashuv), "Ochish" va
/// "Ulashish", kapsulalar — "Izohlar" (`/workspace/files/{id}/comments`,
/// ro'yxat va yangi izoh) va "Versiyalar" (`…/versions`, ro'yxat — bosilsa
/// o'sha versiya ochiladi — va "Versiyani saqlash"). Fayllar ro'yxatidagi
/// "⋮" → "Izohlar" / "Versiyalar" dan ochiladi (ildiz navigatorida).
class WorkspaceFileScreen extends ConsumerWidget {
  const WorkspaceFileScreen({super.key, required this.fileId, this.caseId = '', this.focus = WsFileFocus.comments});

  final String fileId;
  final String caseId;
  final WsFileFocus focus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(workspaceProvider(caseId));
    final tree = async.value;
    Widget body;
    if (tree == null && async.hasError) {
      body = ErrorView(error: async.error, onRetry: () => ref.invalidate(workspaceProvider(caseId)));
    } else if (tree == null) {
      body = const _Loading();
    } else {
      final index = WorkspaceIndex(tree);
      WorkspaceFile? file;
      for (final f in tree.files) {
        if (f.id == fileId) file = f;
      }
      body = file == null
          ? EmptyView(icon: AppIcons.duoDocument, message: l.commonNotFound)
          : _Body(file: file, index: index, caseId: caseId, focus: focus);
    }
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.workspaceFileTitle, maxLines: 1)),
      ),
      body: body,
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.file, required this.index, required this.caseId, required this.focus});

  final WorkspaceFile file;
  final WorkspaceIndex index;
  final String caseId;
  final WsFileFocus focus;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  bool _opening = false;

  Future<void> _run(Future<String?> Function() action) async {
    if (_opening) return;
    setState(() => _opening = true);
    String? msg;
    try {
      msg = await action();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
    if (mounted && msg != null && msg.isNotEmpty) showSnack(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final f = widget.file;
    final repo = ref.read(workspaceRepositoryProvider);
    final item = WsItem.file(f);
    final location = WsLabels.location(l, widget.caseId, widget.index.pathTo(widget.index.parentOf(item)));
    final comments = ref.watch(fileCommentsProvider(f.id));
    final versions = ref.watch(fileVersionsProvider(f.id));
    String count(AsyncValue<List<Object>> v, String Function(int) text) => v.value == null ? '' : text(v.value!.length);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: WsLabels.icon(item), size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WsNameText(f.fileName, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    RecMetaText([
                      f.typeLabel,
                      WsLabels.size(l, f.size),
                      if (f.createdAt != null) l.workspaceFileAdded(formatDate(f.createdAt)),
                    ], style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(
                      WorkspaceNames.breakable(location),
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WsButtonPair(
          first: WideButton(
            key: const ValueKey('ws-file-share'),
            label: l.workspaceMenuShare,
            icon: AppIcons.share,
            kind: WideButtonKind.secondary,
            onPressed: _opening ? null : () => unawaited(_run(() => WsFileOpener.share(context, repo, f))),
          ),
          second: WideButton(
            key: const ValueKey('ws-file-open'),
            label: l.commonOpen,
            icon: AppIcons.visibility,
            busy: _opening,
            onPressed: _opening ? null : () => unawaited(_run(() => WsFileOpener.open(context, repo, f))),
          ),
        ),
        // Yozuv bo'lsa — matni (MOBILE STT): so'ralmagan — til oynasi, qolgani — matn sahifasi.
        if (ref.watch(wsSttAllowedProvider) && f.transcribable) _SttEntry(file: f),
        const SizedBox(height: 18),
        InfoCapsule(
          key: const ValueKey('ws-file-comments'),
          icon: AppIcons.chatText,
          title: l.workspaceMenuComments,
          summary: count(comments, l.workspaceCommentsCount),
          initiallyOpen: widget.focus == WsFileFocus.comments,
          child: _Comments(fileId: f.id),
        ),
        const SizedBox(height: 10),
        InfoCapsule(
          key: const ValueKey('ws-file-versions'),
          icon: AppIcons.history,
          title: l.workspaceMenuVersions,
          summary: count(versions, l.workspaceVersionsCount),
          initiallyOpen: widget.focus == WsFileFocus.versions,
          child: _Versions(file: f),
        ),
      ],
    );
  }
}

/// "Matnga o'girish" yoki "Matnni ko'rish" (holatga qarab); "Audio emas" — yo'q.
class _SttEntry extends ConsumerWidget {
  const _SttEntry({required this.file});

  final WorkspaceFile file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final stt = ref.watch(wsSttProvider);
    if (stt.notAudio.contains(file.id)) return const SizedBox.shrink();
    final status = stt.statusOf(file);
    final fresh = status == WsSttStatus.notRequested;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: InlineAction(
        key: const ValueKey('ws-file-stt'),
        label: fresh ? l.workspaceSttConvert : l.workspaceSttMenuView,
        icon: AppIcons.chatText,
        expand: true,
        onPressed: () => unawaited(fresh ? _convert(context) : _view(context)),
      ),
    );
  }

  Future<void> _view(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WorkspaceTranscriptScreen(fileId: file.id, file: file),
    ),
  );

  Future<void> _convert(BuildContext context) async {
    final r = await showWsSttSheet(context, files: [file]);
    final e = r?.error;
    if (e == null || !context.mounted) return;
    showSnack(context, WsSttText.requestError(AppLocalizations.of(context), e) ?? errorText(context, e));
  }
}

/// Izohlar: ro'yxat (muallif, sana, matn) va yangi izoh maydoni.
class _Comments extends ConsumerStatefulWidget {
  const _Comments({required this.fileId});

  final String fileId;

  @override
  ConsumerState<_Comments> createState() => _CommentsState();
}

class _CommentsState extends ConsumerState<_Comments> {
  final _text = TextEditingController();
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await ref.read(fileCommentsProvider(widget.fileId).notifier).add(text);
      if (!mounted) return;
      _text.clear();
      setState(() => _busy = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is ApiError && e.isAborted ? '' : errorText(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final async = ref.watch(fileCommentsProvider(widget.fileId));
    final list = async.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list == null && async.hasError)
          _InlineError(error: async.error, onRetry: () => ref.invalidate(fileCommentsProvider(widget.fileId)))
        else if (list == null)
          const _Lines()
        else if (list.isEmpty)
          Text(l.workspaceCommentsEmptyText, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant))
        else
          for (final c in list) _CommentRow(comment: c),
        const SizedBox(height: 12),
        AppTextField(
          controller: _text,
          hint: l.workspaceCommentsHint,
          enabled: !_busy,
          minLines: 1,
          maxLines: 4,
          inputFormatters: [LengthLimitingTextInputFormatter(1000)],
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_error.isNotEmpty) setState(() => _error = '');
          },
        ),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(_error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ],
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _text,
          builder: (context, v, _) => InlineAction(
            key: const ValueKey('ws-comment-add'),
            label: l.workspaceCommentAdd,
            icon: AppIcons.send,
            chevron: false,
            expand: true,
            busy: _busy,
            onPressed: v.text.trim().isEmpty ? null : () => unawaited(_send()),
          ),
        ),
      ],
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});

  final FileComment comment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final head = [comment.authorName, formatDateTime(comment.createdAt)];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RecMetaText(
            head,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          SelectableText(comment.text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
        ],
      ),
    );
  }
}

/// Versiyalar: ro'yxat (raqam, sana, izoh; bosilsa — o'sha versiya ochiladi) va "Versiyani saqlash".
class _Versions extends ConsumerStatefulWidget {
  const _Versions({required this.file});

  final WorkspaceFile file;

  @override
  ConsumerState<_Versions> createState() => _VersionsState();
}

class _VersionsState extends ConsumerState<_Versions> {
  String _opening = '';

  Future<void> _open(FileVersion v) async {
    if (_opening.isNotEmpty) return;
    setState(() => _opening = v.id);
    String? msg;
    try {
      msg = await WsFileOpener.openUrl(
        context,
        ref.read(workspaceRepositoryProvider),
        urls: [v.downloadUrl, v.fileUrl],
        name: v.fileName.isNotEmpty ? v.fileName : widget.file.fileName,
      );
    } finally {
      if (mounted) setState(() => _opening = '');
    }
    if (mounted && msg != null && msg.isNotEmpty) showSnack(context, msg);
  }

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final ok = await showWsVersionSheet(
      context,
      onSave: (note) => ref.read(fileVersionsProvider(widget.file.id).notifier).add(note),
    );
    if (ok && mounted) showSnack(context, l.workspaceVersionSaved);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final async = ref.watch(fileVersionsProvider(widget.file.id));
    final list = async.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list == null && async.hasError)
          _InlineError(error: async.error, onRetry: () => ref.invalidate(fileVersionsProvider(widget.file.id)))
        else if (list == null)
          const _Lines()
        else if (list.isEmpty)
          Text(l.workspaceVersionsEmptyText, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant))
        else
          for (final v in list)
            _VersionRow(
              key: ValueKey('ws-version-${v.id}'),
              version: v,
              busy: _opening == v.id,
              onTap: v.downloadUrl.isEmpty && v.fileUrl.isEmpty ? null : () => unawaited(_open(v)),
            ),
        const SizedBox(height: 10),
        InlineAction(
          key: const ValueKey('ws-version-add'),
          label: l.workspaceVersionAdd,
          icon: AppIcons.history,
          chevron: false,
          expand: true,
          onPressed: () => unawaited(_add()),
        ),
      ],
    );
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({super.key, required this.version, required this.busy, required this.onTap});

  final FileVersion version;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final v = version;
    final title = v.version > 0 ? l.workspaceVersionNumber(v.version) : l.workspaceVersionUnnamed;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: busy ? null : onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RecMetaText([
                      title,
                      formatDateTime(v.createdAt),
                    ], style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    if (v.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(v.note, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                busy
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2))
                    : Icon(AppIcons.visibility, size: 20, color: cs.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Kapsula ichidagi xato: matn va "Qayta urinish".
class _InlineError extends StatelessWidget {
  const _InlineError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(errorText(context, error), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
        const SizedBox(height: 8),
        InlineAction(label: l.commonRetry, icon: AppIcons.refresh, chevron: false, onPressed: onRetry),
      ],
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [Skeleton(width: 140, height: 12), SizedBox(height: 8), Skeleton(height: 14), SizedBox(height: 14)],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: const [
      AppCard(
        child: Row(
          children: [
            Skeleton(width: 48, height: 48, radius: 12),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Skeleton(height: 16), SizedBox(height: 8), Skeleton(width: 150, height: 12)],
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: 14),
      Skeleton(height: 52, radius: 14),
      SizedBox(height: 18),
      Skeleton(height: 60, radius: 20),
      SizedBox(height: 10),
      Skeleton(height: 60, radius: 20),
    ],
  );
}
