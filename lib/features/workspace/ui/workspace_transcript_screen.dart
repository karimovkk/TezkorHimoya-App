import 'dart:async';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_playback.dart' show voicePlayableOnIos;
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/ws_stt_controller.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/ws_stt_export.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/ws_file_opener.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_button_pair.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_labels.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_name_text.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_stt_sheet.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_stt_text.dart';

enum _View { text, times }

/// "Yozuv matni" — ish faylining matni (MOBILE STT 2026-11-23 §6
/// "Transcript viewer"):
///
/// - ochilganda matn so'raladi (`GET /workspace/files/{id}/transcript`);
///   navbatda yoki o'girilayotgan bo'lsa — holat va eslatma, sahifa ochiq
///   turganda umumiy so'rovchi va socket hodisasi kuzatadi;
/// - tayyor matn belgilab nusxalanadi (butun ro'yxat bitta `SelectionArea`),
///   pastda "Nusxa olish" va "Ulashish" (`.txt` telefonda yasaladi);
/// - bo'laklar bo'lsa — "Matn | Vaqt bo'yicha"; vaqt belgisi bosilsa pleer
///   o'sha joyga o'tadi, eshitilayotgan bo'lak ajralib turadi (pleer —
///   ilovaning yagona ovoz pleeri; video va juda katta fayllarda yo'q);
/// - "Matn avtomatik tayyorlandi" yozuvi; bo'sh matn — "Nutq topilmadi";
/// - ro'yxat dangasa: uzun yozuv bo'laklarga bo'lib chiziladi.
///
/// [file] — ro'yxatdan ochilganda (nom, tur, hajm); bildirishnomadan ochilsa
/// faqat [fileId] (nom javobdan olinadi).
class WorkspaceTranscriptScreen extends ConsumerStatefulWidget {
  const WorkspaceTranscriptScreen({super.key, required this.fileId, this.file});

  final String fileId;
  final WorkspaceFile? file;

  /// Pleer kalitlari prefiksi (sahifa yopilganda o'sha ovoz to'xtaydi).
  static const playerPrefix = 'ws-stt:';

  /// Shundan katta fayl pleerga yuklanmaydi (baytlar xotirada).
  static const playerMaxBytes = 50 * 1024 * 1024;

  @override
  ConsumerState<WorkspaceTranscriptScreen> createState() => _WorkspaceTranscriptScreenState();
}

class _WorkspaceTranscriptScreenState extends ConsumerState<WorkspaceTranscriptScreen> {
  bool _loading = true;
  Object? _error;
  _View _view = _View.text;
  bool _viewChosen = false;
  bool _sharing = false;
  WsSttController? _stt;
  late final VoicePlayerController _player;

  String get _id => widget.fileId;
  String get _playerId => '${WorkspaceTranscriptScreen.playerPrefix}$_id';

  @override
  void initState() {
    super.initState();
    _player = ref.read(voicePlayerProvider.notifier);
    unawaited(_load(first: true));
  }

  @override
  void dispose() {
    _stt?.unwatch(this);
    _player.stopOwner(_playerId);
    super.dispose();
  }

  Future<void> _load({bool first = false}) async {
    if (!first) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      await ref.read(wsSttProvider.notifier).fetch(_id);
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  /// Fayl (ro'yxatdagisi yoki javobdagi nom bilan).
  WorkspaceFile _fileOf(WsTranscript? t) {
    final f = widget.file;
    if (f != null) return f;
    final name = t?.fileName ?? '';
    return WorkspaceFile(
      id: _id,
      fileName: name,
      extension: WorkspaceFile.extensionOf(name),
      transcribable: true,
      transcript: t,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Faqat shu sahifa so'ragan (yoki hodisa/so'rovchi keltirgan) to'liq matn:
    // daraxtdagi nusxada matn bo'lmasligi mumkin ("Nutq topilmadi" chiqmasin).
    final t = ref.watch(wsSttProvider.select((s) => s.items[_id]));
    final sending = ref.watch(wsSttProvider.select((s) => s.sending.contains(_id)));
    // Umumiy so'rovchi: sahifa ko'rinib turganda shu fayl kuzatiladi.
    final stt = ref.read(wsSttProvider.notifier);
    _stt = stt;
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      stt.watch(this, {_id: widget.file?.transcript});
    } else {
      stt.unwatch(this);
    }
    final ready = t != null && t.ready && !t.noSpeech;
    Widget body;
    if (t == null) {
      body = _loading ? const _Loading() : _errorView(l, _error);
    } else if (sending && (t.status == WsSttStatus.notRequested || t.failed)) {
      body = _status(l, WsSttStatus.queued);
    } else {
      body = switch (t.status) {
        WsSttStatus.notRequested => _notRequested(l, t),
        WsSttStatus.queued || WsSttStatus.processing => _status(l, t.status),
        WsSttStatus.failed => _failed(l, t),
        WsSttStatus.ready =>
          t.noSpeech
              ? _noSpeech(l)
              : _Content(
                  transcript: t,
                  file: _fileOf(t),
                  view: _viewOf(t),
                  onView: (v) => setState(() {
                    _view = v;
                    _viewChosen = true;
                  }),
                  playerId: _playerId,
                  playable: _playable(t),
                  load: () => _clip(t),
                ),
      };
    }
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.workspaceSttTitle, maxLines: 1)),
      ),
      body: body,
      bottomNavigationBar: ready ? _actions(l, t) : null,
    );
  }

  /// Bo'laklar bor bo'lsa ham standart — to'liq matn; tanlansa — o'sha.
  _View _viewOf(WsTranscript t) => t.segments.isEmpty ? _View.text : (_viewChosen ? _view : _View.text);

  Widget _errorView(AppLocalizations l, Object? e) {
    if (e is ApiError && e.status == 404) {
      return EmptyView(icon: AppIcons.duoDocument, title: l.commonNotFound, message: l.workspaceSttFileNotFound);
    }
    if (e is ApiError && e.status == 403) {
      return EmptyView(
        icon: AppIcons.duoLock,
        title: l.workspaceForbiddenTitle,
        message: WsSttText.requestError(l, e) ?? l.workspaceSttForbidden,
      );
    }
    return ErrorView(error: e, onRetry: () => unawaited(_load()));
  }

  Widget _notRequested(AppLocalizations l, WsTranscript t) {
    final file = _fileOf(t);
    final can = ref.watch(wsSttAllowedProvider) && file.transcribable;
    return EmptyView(
      icon: AppIcons.duoChatText,
      title: l.workspaceSttNotRequested,
      message: l.workspaceSttNotRequestedText,
      action: can
          ? WideButton(
              key: const ValueKey('ws-stt-viewer-convert'),
              label: l.workspaceSttConvert,
              icon: AppIcons.chatText,
              onPressed: () => unawaited(_convert(file)),
            )
          : null,
    );
  }

  Widget _status(AppLocalizations l, WsSttStatus s) => EmptyView(
    key: ValueKey('ws-stt-status-${s.name}'),
    icon: AppIcons.duoHourglass,
    title: s == WsSttStatus.processing ? l.workspaceSttProcessingTitle : l.workspaceSttQueuedTitle,
    message: l.workspaceSttHint,
  );

  Widget _failed(AppLocalizations l, WsTranscript t) {
    final file = _fileOf(t);
    final can = ref.watch(wsSttAllowedProvider) && file.transcribable;
    return EmptyView(
      icon: AppIcons.duoWarning,
      title: l.workspaceSttFailedTitle,
      message: WsSttText.failure(l, t.errorCode),
      action: can
          ? WideButton(
              key: const ValueKey('ws-stt-viewer-retry'),
              label: l.commonRetry,
              icon: AppIcons.refresh,
              onPressed: () => unawaited(_retry(file)),
            )
          : null,
    );
  }

  Widget _noSpeech(AppLocalizations l) =>
      EmptyView(icon: AppIcons.duoChatText, title: l.workspaceSttNoSpeech, message: l.workspaceSttNoSpeechText);

  Widget _actions(AppLocalizations l, WsTranscript t) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: WsButtonPair(
              first: WideButton(
                key: const ValueKey('ws-stt-copy'),
                label: l.commonCopy,
                icon: AppIcons.copy,
                kind: WideButtonKind.secondary,
                onPressed: () => unawaited(_copy(t)),
              ),
              second: WideButton(
                key: const ValueKey('ws-stt-share'),
                label: l.workspaceMenuShare,
                icon: AppIcons.share,
                busy: _sharing,
                onPressed: _sharing ? null : () => unawaited(_share(t)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _copy(WsTranscript t) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: t.fullText));
    if (mounted) showSnack(context, l.workspaceSttCopied);
  }

  Future<void> _share(WsTranscript t) async {
    final l = AppLocalizations.of(context);
    final file = _fileOf(t);
    final name = file.fileName.isNotEmpty ? file.fileName : t.fileName;
    final content = WsSttExport.text(
      t,
      title: name,
      machine: l.workspaceSttExportTitle,
      lang: WsSttText.langName(l, t.lang),
      timesLabel: l.workspaceSttTabTimes,
    );
    final base = WsSttExport.baseName(name);
    final out = WsSttExport.file(content, name: base.isEmpty ? l.workspaceSttTitle : l.workspaceSttExportName(base));
    setState(() => _sharing = true);
    var ok = false;
    try {
      ok = await FileOpener.share(out, fallbackName: 'text.txt');
    } catch (_) {
      ok = false;
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
    if (!ok && mounted) showSnack(context, l.workspaceSttShareFailed);
  }

  Future<void> _convert(WorkspaceFile file) async {
    final r = await showWsSttSheet(context, files: [file]);
    if (r == null || !mounted) return;
    final e = r.error;
    if (e != null) showSnack(context, WsSttText.requestError(AppLocalizations.of(context), e) ?? errorText(context, e));
  }

  Future<void> _retry(WorkspaceFile file) async {
    final l = AppLocalizations.of(context);
    final r = await ref.read(wsSttProvider.notifier).retry(file);
    if (!mounted) return;
    final e = r.error;
    final until = r.limitedUntil;
    if (until != null) {
      final left = until.difference(DateTime.now());
      showSnack(
        context,
        '${l.workspaceSttRateText} ${l.workspaceSttRateWait(WsSttText.stamp(left.inMilliseconds / 1000))}',
      );
    } else if (e != null) {
      showSnack(context, WsSttText.requestError(l, e) ?? errorText(context, e));
    }
  }

  /// Pleer: faqat audio (video va juda katta fayl — yo'q); iPhone'da AMR o'ynamaydi.
  bool _playable(WsTranscript t) {
    final f = _fileOf(t);
    if (f.kind != WorkspaceFileKind.audio) return false;
    if (f.size > WorkspaceTranscriptScreen.playerMaxBytes) return false;
    if (Platform.isIOS && f.extension == 'amr') return false;
    return true;
  }

  /// Ovoz baytlari: fayl o'z backendimizdan Bearer bilan; iPhone'da WebM/Ogg
  /// Opus — CAF qutisiga ko'chiriladi (qayta kodlanmaydi).
  Future<VoiceClip> _clip(WsTranscript t) async {
    final file = _fileOf(t);
    final got = await WsFileOpener.fetch(ref.read(workspaceRepositoryProvider), file);
    final playable = await voicePlayableOnIos(got, fallbackName: file.fileName);
    final bytes = playable.bytes is Uint8List ? playable.bytes as Uint8List : Uint8List.fromList(playable.bytes);
    final name = playable.fileName.isNotEmpty ? playable.fileName : file.fileName;
    return VoiceClip(bytes: bytes, hint: voiceHintOf(name), duration: t.duration);
  }
}

/// Tayyor matn: bosh karta (nom, til, davomiylik, "avtomatik" yozuvi, pleer),
/// "Matn | Vaqt bo'yicha" va dangasa ro'yxat — hammasi bitta `SelectionArea`da.
class _Content extends ConsumerWidget {
  const _Content({
    required this.transcript,
    required this.file,
    required this.view,
    required this.onView,
    required this.playerId,
    required this.playable,
    required this.load,
  });

  final WsTranscript transcript;
  final WorkspaceFile file;
  final _View view;
  final ValueChanged<_View> onView;
  final String playerId;
  final bool playable;
  final Future<VoiceClip> Function() load;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = transcript;
    final segments = t.segments;
    final times = view == _View.times && segments.isNotEmpty;
    final paragraphs = times ? const <String>[] : WsSttExport.paragraphs(t.fullText);
    // Eshitilayotgan joy (faqat shu yozuv o'ynayotganda; pauzada ham ajratib turiladi).
    final position = ref.watch(
      voicePlayerProvider.select((p) => p.id == playerId && p.duration > Duration.zero ? p.position : null),
    );
    final total = ref.watch(voicePlayerProvider.select((p) => p.id == playerId ? p.duration : Duration.zero));
    final current = position == null ? -1 : _currentIndex(segments, position.inMilliseconds / 1000);
    final seconds = total > Duration.zero ? total.inMilliseconds / 1000 : (t.durationSeconds ?? 0);
    void seek(WsSttSegment s) {
      if (seconds <= 0) return;
      unawaited(ref.read(voicePlayerProvider.notifier).seekTo(playerId, s.start / seconds, load));
    }

    final head = <Widget>[
      _Head(transcript: t, file: file, playerId: playerId, playable: playable, load: load),
      if (segments.isNotEmpty) ...[
        const SizedBox(height: 14),
        CapsuleFilterBar<_View>(
          value: times ? _View.times : _View.text,
          onChanged: onView,
          items: [
            CapsuleFilter(value: _View.text, label: l.workspaceSttTabText),
            CapsuleFilter(value: _View.times, label: l.workspaceSttTabTimes),
          ],
        ),
      ],
      const SizedBox(height: 12),
    ];
    final count = head.length + (times ? segments.length : paragraphs.length);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SelectionArea(
      child: ListView.builder(
        // Kalit bitta: "Matn | Vaqt bo'yicha" almashganda joy saqlanadi (sarlavha ostida qolmaydi).
        key: const ValueKey('ws-stt-list'),
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottom),
        itemCount: count,
        itemBuilder: (context, i) {
          if (i < head.length) return head[i];
          final k = i - head.length;
          if (times) {
            final s = segments[k];
            return _SegmentRow(
              key: ValueKey('ws-stt-seg-$k'),
              segment: s,
              current: k == current,
              onSeek: playable && seconds > 0 ? () => seek(s) : null,
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(paragraphs[k], style: theme.textTheme.bodyLarge?.copyWith(height: 1.55)),
          );
        },
      ),
    );
  }

  /// Joriy bo'lak: boshi o'tgan, oxiri hali kelmagan (oxirgisi — oxirigacha).
  static int _currentIndex(List<WsSttSegment> segments, double at) {
    for (var i = segments.length - 1; i >= 0; i--) {
      if (segments[i].start <= at) return at < segments[i].end || i == segments.length - 1 ? i : -1;
    }
    return -1;
  }
}

/// Bosh karta: belgi, fayl nomi, til va davomiylik, "avtomatik" yozuvi, pleer.
class _Head extends StatelessWidget {
  const _Head({
    required this.transcript,
    required this.file,
    required this.playerId,
    required this.playable,
    required this.load,
  });

  final WsTranscript transcript;
  final WorkspaceFile file;
  final String playerId;
  final bool playable;
  final Future<VoiceClip> Function() load;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = transcript;
    final name = file.fileName.isNotEmpty ? file.fileName : t.fileName;
    final duration = t.duration;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: WsLabels.icon(WsItem.file(file)), size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (name.isNotEmpty)
                      WsNameText(name, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    RecMetaText([
                      WsSttText.langName(l, t.lang),
                      if (duration != null) WsSttText.stamp(duration.inMilliseconds / 1000),
                    ], style: muted?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(AppIcons.robot, size: 16, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(l.workspaceSttMachine, style: muted)),
            ],
          ),
          if (playable) ...[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) => VoiceNotePlayerView(
                key: const ValueKey('ws-stt-player'),
                id: playerId,
                load: load,
                duration: duration,
                width: c.maxWidth,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Vaqt belgili bo'lak: chapda "0:42" (pleer bo'lsa — bosiladi, 48 pt),
/// o'ngda matn; eshitilayotgani och ko'k fonda.
class _SegmentRow extends StatelessWidget {
  const _SegmentRow({super.key, required this.segment, required this.current, this.onSeek});

  final WsSttSegment segment;
  final bool current;
  final VoidCallback? onSeek;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final stamp = WsSttText.stamp(segment.start);
    final label = Text(
      stamp,
      style: theme.textTheme.labelLarge?.copyWith(
        color: onSeek == null ? cs.onSurfaceVariant : blue,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final seek = onSeek;
    final time = seek == null
        ? Padding(padding: const EdgeInsets.fromLTRB(4, 14, 8, 0), child: label)
        : Semantics(
            button: true,
            label: l.workspaceSttSeek(stamp),
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: seek,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(padding: const EdgeInsets.fromLTRB(4, 14, 8, 8), child: label),
              ),
            ),
          );
    final text = Text(segment.text, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5));
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: current
              ? (dark ? cs.primaryContainer.withValues(alpha: 0.45) : cs.primary.withValues(alpha: 0.07))
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            // Tor joy yoki katta matn: vaqt ustida, matn butun enida (uzun so'z bo'linmasin).
            final narrow = c.maxWidth - 72 < MediaQuery.textScalerOf(context).scale(16) * 14;
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  time,
                  Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 12), child: text),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                time,
                Expanded(
                  child: Padding(padding: const EdgeInsets.fromLTRB(0, 12, 8, 12), child: text),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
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
            Skeleton(width: 44, height: 44, radius: 12),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Skeleton(height: 16), SizedBox(height: 8), Skeleton(width: 120, height: 12)],
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: 18),
      Skeleton(height: 14),
      SizedBox(height: 10),
      Skeleton(height: 14),
      SizedBox(height: 10),
      Skeleton(width: 220, height: 14),
    ],
  );
}
