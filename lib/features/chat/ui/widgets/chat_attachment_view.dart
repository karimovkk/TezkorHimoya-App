import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_playback.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart' show voiceTextVisibleProvider;
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/voice_text/voice_text_panel.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

import '../../logic/chat_entry.dart';
import '../../logic/chat_image_provider.dart';
import '../../logic/chat_sent_images.dart';
import '../../logic/chat_room_controller.dart';
import '../../logic/chat_text.dart';
import '../../logic/chat_transcript.dart';
import 'chat_image_viewer.dart';

/// Pufakchadagi fayl, rasm yoki ovozli xabar.
///
/// Fayl endpointi faqat ishtirokchilarga va faqat Bearer token bilan
/// ishlaydi: hech narsa oddiy havola sifatida ochilmaydi. Rasm baytlari
/// yuklab olinib ilova ichida ko'rsatiladi; boshqa fayllar yuklab olinib
/// tizim ilovasida ochiladi ([FileOpener]). [mine] — ko'k pufakcha ichida
/// (ranglar shunga moslanadi).
///
/// Ovozli xabar ostida — "Matnga o'girish" ([VoiceTextPanel], iOS 26+,
/// telefonning o'zida; boshqa joyda karta o'zgarishsiz). iPhone'da WebM/Ogg
/// ovozli xabar (Chrome, Firefox) CAF qutisida ochiladi — aks holda tizim
/// uni umuman o'ynata olmaydi ([voicePlayableOnIos]).
class ChatAttachmentView extends ConsumerStatefulWidget {
  const ChatAttachmentView({
    super.key,
    required this.roomId,
    required this.entry,
    this.mine = false,
    this.bare = false,
  });

  final String roomId;
  final MessageEntry entry;
  final bool mine;

  /// Rasm — Telegram'dagidek (2026-11-28, egasi): pufakchani chetigacha to'ldiradi (burchaklarini pufakcha
  /// kesadi), nom va yuklab olish qatori yo'q (yuklab olish — ko'rish sahifasida), yuborilayotganda o'rtada
  /// aylana. Vaqtni pufakcha rasm ustiga qo'yadi.
  final bool bare;

  /// Telegram'dagi rasm o'lchamlari: eni ≤ 280, bo'yi ≤ 340 (nisbat saqlanadi), juda kichigi ham ko'rinadi.
  static const photoMax = Size(280, 340);
  static const photoMin = Size(150, 110);

  @override
  ConsumerState<ChatAttachmentView> createState() => _ChatAttachmentViewState();
}

class _ChatAttachmentViewState extends ConsumerState<ChatAttachmentView> {
  bool _busy = false;

  MessageEntry get _entry => widget.entry;

  bool get _canFetch => !_entry.isLocal && !_entry.isPending && _entry.message.id.isNotEmpty;

  String _name(AppLocalizations l) {
    final name = _entry.message.file?.fileName ?? '';
    if (name.isNotEmpty) return name;
    return _entry.message.messageType == 'voice' ? l.chatVoiceNote : l.chatFileGeneric;
  }

  /// Kamera bergan ma'nosiz nom o'rniga "Fayl · PDF".
  String _displayName(AppLocalizations l) {
    final name = _name(l);
    if (!isMachineFileName(name)) return name;
    // Web'dan kelgan "voice-1732….webm" — "Ovozli xabar" ("Fayl · WEBM" emas).
    if (_entry.message.messageType == 'voice') return l.chatVoiceNote;
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : '';
    return ext.isEmpty ? l.chatFileGeneric : '${l.chatFileGeneric} · $ext';
  }

  Future<void> _download() async {
    if (_busy || !_canFetch) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final file = await ref.read(chatRoomProvider(widget.roomId).notifier).download(_entry.message.id);
      await _open(file, l);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openBytes(Uint8List bytes) async {
    final l = AppLocalizations.of(context);
    await _open(DownloadedFile(bytes: bytes, fileName: _name(l)), l);
  }

  /// Ovozli xabar yoki audio fayl (matnga o'girish va iPhone'da ochish uchun).
  bool get _audio => _entry.message.messageType == 'voice' || _entry.message.file?.preview?.kind == 'audio';

  Future<void> _open(DownloadedFile file, AppLocalizations l) async {
    var ok = false;
    try {
      final playable = _audio ? await voicePlayableOnIos(file, fallbackName: _name(l)) : file;
      ok = await FileOpener.open(playable, fallbackName: FileOpener.safeName(_name(l)));
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) showSnack(context, l.commonOpenFailed);
  }

  /// Rasmni to'liq ekranda ko'rish — ildiz navigatorida oddiy sahifa (pastdan
  /// chiqadi, "×" bilan yopiladi; Material `Dialog.fullscreen` emas): pastki
  /// menyu va chat ustida, iOS'da chetdan surib ham yopiladi.
  void _view(ImageProvider image, {Uint8List? bytes}) {
    final l = AppLocalizations.of(context);
    unawaited(
      Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => ChatImageViewer(
            image: image,
            title: isMachineFileName(_name(l)) ? l.chatImageGeneric : _name(l),
            onDownload: bytes == null ? null : () => _openBytes(bytes),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = _entry.message;
    final voice = m.messageType == 'voice';
    final image = !voice && (m.file?.isImage ?? false);
    if (image) {
      // Yuborilayotgan yoki shu telefondan yuborilgan rasm — telefondagi fayldan (Telegram'dagidek darhol).
      final local = _entry.localFile?.path ?? ref.read(chatSentImagesProvider).pathOf(widget.roomId, m.id);
      if (local != null && File(local).existsSync()) return _imageTile(l, FileImage(File(local)));
      if (_canFetch) {
        final bytes = ref.watch(chatImageBytesProvider((roomId: widget.roomId, messageId: m.id)));
        return bytes.when(
          data: (b) => _imageTile(l, MemoryImage(b), bytes: b),
          loading: () => _placeholder(
            SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: _fg)),
          ),
          error: (_, _) => InkWell(
            onTap: () => ref.invalidate(chatImageBytesProvider((roomId: widget.roomId, messageId: m.id))),
            child: _placeholder(Icon(AppIcons.brokenImage, color: _muted)),
          ),
        );
      }
    }
    return _withVoiceText(_fileCard(l, voice));
  }

  /// Ovozli xabar kartasi ostida "Matnga o'girish" (dvigatel ham, Tezkor
  /// Himoya'dagi o'zbekcha o'girish ham bo'lmasa — faqat karta).
  Widget _withVoiceText(Widget card) {
    final m = _entry.message;
    final server = ref.watch(chatTranscriptEnabledProvider)
        ? ref.read(chatTranscriberProvider).serverFor(widget.roomId, _entry)
        : null;
    final visible = ref.watch(voiceTextVisibleProvider) || server != null;
    if (!_audio || !_canFetch || _entry.isFailed || !visible) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        card,
        const SizedBox(height: 4),
        VoiceTextPanel(
          cacheKey: '${widget.roomId}/${m.id}',
          load: () => ref.read(chatRoomProvider(widget.roomId).notifier).download(m.id),
          onBrand: widget.mine,
          server: server,
        ),
      ],
    );
  }

  ColorScheme get _cs => Theme.of(context).colorScheme;

  Color get _fg => widget.mine ? _cs.onPrimary : _cs.onSurface;

  Color get _muted => widget.mine ? _cs.onPrimary.withValues(alpha: 0.75) : _cs.onSurfaceVariant;

  /// Fayl kartasining foni (pufakcha ichida).
  Color get _tileBg {
    if (widget.mine) return _cs.onPrimary.withValues(alpha: 0.15);
    return Theme.of(context).brightness == Brightness.dark ? _cs.surfaceContainerHighest : _cs.surfaceContainerLow;
  }

  Widget _placeholder(Widget child) => Container(
    width: widget.bare ? 240 : 220,
    height: widget.bare ? 180 : 160,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: _tileBg, borderRadius: widget.bare ? null : BorderRadius.circular(12)),
    child: child,
  );

  /// Telegram'dagi rasm: chetigacha, burchaklarini pufakcha kesadi; yuborilayotganda — xira qatlam va aylana.
  Widget _barePhoto(AppLocalizations l, ImageProvider provider, {Uint8List? bytes}) {
    final image = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: ChatAttachmentView.photoMax.width,
        maxHeight: ChatAttachmentView.photoMax.height,
        minWidth: ChatAttachmentView.photoMin.width,
        minHeight: ChatAttachmentView.photoMin.height,
      ),
      child: Image(
        // Pufakcha o'lchamida yechiladi (12 MP surat xotirani to'ldirmasin); to'liq ekranda — asl rasm.
        image: ResizeImage.resizeIfNeeded(
          (ChatAttachmentView.photoMax.width * MediaQuery.devicePixelRatioOf(context)).round(),
          null,
          provider,
        ),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, sync) => sync
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                curve: Curves.easeOut,
                child: child,
              ),
        errorBuilder: (_, _, _) => _placeholder(Icon(AppIcons.brokenImage, color: _muted)),
      ),
    );
    if (_entry.isPending) {
      return Stack(
        alignment: Alignment.center,
        children: [
          image,
          Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: 0.22))),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), shape: BoxShape.circle),
            padding: const EdgeInsets.all(12),
            child: const CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      label: l.chatImageOpen,
      child: GestureDetector(
        onTap: () => _view(provider, bytes: bytes),
        child: image,
      ),
    );
  }

  Widget _imageTile(AppLocalizations l, ImageProvider provider, {Uint8List? bytes}) {
    if (widget.bare) return _barePhoto(l, provider, bytes: bytes);
    final name = _name(l);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: l.chatImageOpen,
          child: GestureDetector(
            onTap: () => _view(provider, bytes: bytes),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240, maxHeight: 280, minWidth: 120, minHeight: 80),
                child: Image(image: provider, fit: BoxFit.cover, errorBuilder: (_, _, _) => _fileCard(l, false)),
              ),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isMachineFileName(name))
              Flexible(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: _muted),
                  ),
                ),
              ),
            if (_entry.isPending)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(l.chatAttachSending, style: theme.textTheme.labelSmall?.copyWith(color: _muted)),
              )
            else if (_canFetch)
              _downloadButton(l, bytes == null ? _download : () => _openBytes(bytes)),
          ],
        ),
      ],
    );
  }

  Widget _downloadButton(AppLocalizations l, VoidCallback onPressed) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
    child: _busy
        ? Padding(
            key: const ValueKey('busy'),
            // Tugma bilan bir o'lchamda (48 pt) — almashganda qator sakramaydi.
            padding: const EdgeInsets.all(15),
            child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _fg)),
          )
        : IconButton(
            key: const ValueKey('download'),
            tooltip: l.chatAttachDownload,
            style: IconButton.styleFrom(foregroundColor: widget.mine ? _cs.onPrimary : _cs.primary),
            onPressed: onPressed,
            icon: const Icon(AppIcons.download, size: 20),
          ),
  );

  /// Fayl turi belgisi.
  IconData _icon(bool voice) {
    if (voice) return AppIcons.mic;
    final name = (_entry.message.file?.fileName ?? '').toLowerCase();
    if (name.endsWith('.pdf')) return AppIcons.filePdf;
    if (name.endsWith('.doc') || name.endsWith('.docx')) return AppIcons.fileDoc;
    if (imageNamePattern.hasMatch(name)) return AppIcons.image;
    return AppIcons.file;
  }

  Widget _fileCard(AppLocalizations l, bool voice) {
    final theme = Theme.of(context);
    final cs = _cs;
    final size = formatFileSize(_entry.message.file?.size ?? 0);
    final status = _entry.isFailed
        ? l.chatAttachFailed
        : _entry.isPending
        ? l.chatAttachSending
        : size;
    final radius = BorderRadius.circular(12);
    return Material(
      color: _tileBg,
      borderRadius: radius,
      child: InkWell(
        onTap: _canFetch && !_busy ? _download : null,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Fonsiz belgi; o'z (ko'k) pufakda — oq.
              if (widget.mine)
                SizedBox.square(dimension: 40, child: Icon(_icon(voice), size: 26, color: cs.onPrimary))
              else
                IconTile(icon: _icon(voice), size: 40),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _displayName(l),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      // "Голосовое сообщение" 320 pt va 200 % matnda so'z o'rtasidan bo'linmasin.
                      textScaler: voice ? MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5) : null,
                      style: theme.textTheme.bodyMedium?.copyWith(color: _fg, fontWeight: FontWeight.w600),
                    ),
                    if (status.isNotEmpty)
                      Text(
                        status,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: _entry.isFailed && !widget.mine ? cs.error : _muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (_canFetch) _downloadButton(l, _download) else const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}
