import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../logic/chat_gallery.dart';
import '../../logic/picked_chat_file.dart';

/// 📎 oynasidan nima tanlandi.
enum ChatAttachAction { gallery, camera, file, scan, docRequest, systemGallery }

class ChatAttachSheetResult {
  const ChatAttachSheetResult(this.action, [this.files = const []]);

  final ChatAttachAction action;

  /// [ChatAttachAction.gallery] — tanlangan rasm/videolar (tanlash tartibida).
  final List<PickedChatFile> files;
}

/// Bir yuborishda ko'pi bilan.
const chatAttachMaxPick = 10;

/// 📎 — Telegram'dagidek oyna (2026-11-28, egasi: "Telegram'dagidek tartibli ketma-ketlikda, dizayni chiroyli"):
/// tepada × va albom ("So'nggilar ▾"), galereya to'ri (birinchi katak — Kamera; har rasmda tanlash doirasi,
/// tanlanganlar raqamlanadi, videoda davomiylik), pastda suzuvchi panel — Galereya · Fayl · Skaner ·
/// Hujjat so'rash; rasm tanlansa panel o'rnida «Yuborish · N». Oyna tortilsa kattalashadi.
/// iOS cheklangan ruxsat — "Boshqa rasmlarni tanlash"; ruxsat yo'q — tushuntirish va "Sozlamalarni ochish";
/// Android (galereya ruxsati so'ralmaydi) — Kamera va "Galereyani ochish" (tizim tanlovchisi).
Future<ChatAttachSheetResult?> showChatAttachSheet(
  BuildContext context, {
  required bool canScan,
  required bool canAskDoc,
}) => showModalBottomSheet<ChatAttachSheetResult>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  // Tutqich oynaning o'zida (ilova temasi tashqarida ikkinchisini chizardi).
  showDragHandle: false,
  sheetAnimationStyle: sheetMotionOf(context),
  builder: (_) => ChatAttachSheet(canScan: canScan, canAskDoc: canAskDoc),
);

class ChatAttachSheet extends ConsumerStatefulWidget {
  const ChatAttachSheet({super.key, required this.canScan, required this.canAskDoc});

  final bool canScan;
  final bool canAskDoc;

  static const cameraKey = ValueKey('attach-camera');
  static const sendKey = ValueKey('attach-send');
  static const closeKey = ValueKey('attach-close');

  @override
  ConsumerState<ChatAttachSheet> createState() => _ChatAttachSheetState();
}

class _ChatAttachSheetState extends ConsumerState<ChatAttachSheet> {
  static const _pageSize = 60;

  GalleryAccess? _access;
  List<GalleryAlbum> _albums = const [];
  GalleryAlbum? _album;
  final _items = <GalleryItem>[];
  final _picked = <String>[];
  int _page = 0;
  bool _loading = false;
  bool _done = false;
  bool _sending = false;

  ChatGallery get _gallery => ref.read(chatGalleryProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    GalleryAccess access;
    try {
      access = await _gallery.request();
    } catch (_) {
      access = GalleryAccess.unsupported;
    }
    if (!mounted) return;
    setState(() => _access = access);
    if (access == GalleryAccess.full || access == GalleryAccess.limited) await _loadAlbums();
  }

  Future<void> _loadAlbums() async {
    List<GalleryAlbum> albums;
    try {
      albums = await _gallery.albums();
    } catch (_) {
      albums = const [];
    }
    if (!mounted) return;
    setState(() {
      _albums = albums;
      _album = albums.isEmpty ? null : albums.first;
      _items.clear();
      _page = 0;
      _done = albums.isEmpty;
    });
    await _more();
  }

  Future<void> _more() async {
    final album = _album;
    if (_loading || _done || album == null) return;
    _loading = true;
    try {
      final next = await _gallery.page(album.id, page: _page, size: _pageSize);
      if (!mounted || album != _album) return;
      setState(() {
        _items.addAll(next);
        _page++;
        _done = next.length < _pageSize;
      });
    } catch (_) {
      if (mounted) setState(() => _done = true);
    } finally {
      _loading = false;
    }
  }

  void _toggle(GalleryItem item) {
    final l = AppLocalizations.of(context);
    setState(() {
      if (_picked.remove(item.id)) return;
      if (_picked.length >= chatAttachMaxPick) {
        showSnack(context, l.chatAttachLimit(chatAttachMaxPick));
        return;
      }
      _picked.add(item.id);
    });
    unawaited(HapticFeedback.selectionClick());
  }

  Future<void> _pickAlbum() async {
    final l = AppLocalizations.of(context);
    if (_albums.length < 2) return;
    final chosen = await showSelectSheet<GalleryAlbum>(
      context,
      title: l.chatAttachGallery,
      selected: _album,
      options: [
        for (final a in _albums)
          SelectOption(value: a, label: a.all ? l.chatAttachRecents : a.name, subtitle: '${a.count}'),
      ],
    );
    if (chosen == null || chosen == _album || !mounted) return;
    setState(() {
      _album = chosen;
      _items.clear();
      _page = 0;
      _done = false;
    });
    await _more();
  }

  Future<void> _send() async {
    if (_sending || _picked.isEmpty) return;
    setState(() => _sending = true);
    final byId = {for (final i in _items) i.id: i};
    final files = <PickedChatFile>[];
    for (final id in _picked) {
      final item = byId[id];
      if (item == null) continue;
      try {
        final f = await _gallery.fileOf(item);
        if (f != null) files.add(f);
      } catch (_) {
        // O'qilmagan fayl o'tkazib yuboriladi.
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(ChatAttachSheetResult(ChatAttachAction.gallery, files));
  }

  void _close(ChatAttachAction action) => Navigator.of(context).pop(ChatAttachSheetResult(action));

  Future<void> _morePhotos() async {
    await _gallery.moreAccess();
    if (mounted) await _loadAlbums();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Galereyasiz (Android) — ixcham oyna: Kamera va "Galereyani ochish" bitta qatorda.
    final grid = _gallery.supported;
    final noGrid = _access == GalleryAccess.unsupported || _access == GalleryAccess.denied;
    final title = noGrid ? l.chatAttach : (_album == null || _album!.all ? l.chatAttachRecents : _album!.name);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: grid ? 0.66 : 0.42,
      minChildSize: grid ? 0.4 : 0.3,
      maxChildSize: grid ? 0.94 : 0.42,
      snap: grid,
      snapSizes: grid ? const [0.66] : null,
      builder: (context, scroll) => Material(
        color: theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 600) unawaited(_more());
                return false;
              },
              child: CustomScrollView(
                controller: scroll,
                slivers: [
                  SliverToBoxAdapter(
                    child: _Header(title: title, albums: _albums.length > 1, onAlbum: _pickAlbum),
                  ),
                  if (_access == GalleryAccess.limited)
                    SliverToBoxAdapter(
                      child: _LinkRow(label: l.chatAttachMorePhotos, icon: AppIcons.add, onTap: _morePhotos),
                    ),
                  ..._body(l),
                  SliverToBoxAdapter(child: SizedBox(height: 96 + bottom)),
                ],
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 10 + bottom,
              child: AnimatedSwitcher(
                duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: _picked.isEmpty
                    ? _TabBar(
                        key: const ValueKey('tabs'),
                        items: [
                          _Tab(AppIcons.galleryFill, l.chatAttachGallery, selected: true, onTap: () {}),
                          _Tab(AppIcons.documentFill, l.chatAttachFile, onTap: () => _close(ChatAttachAction.file)),
                          if (widget.canScan)
                            _Tab(AppIcons.scan, l.chatAttachScanShort, onTap: () => _close(ChatAttachAction.scan)),
                          if (widget.canAskDoc)
                            _Tab(
                              AppIcons.documentAdd,
                              l.chatAttachAskDoc,
                              onTap: () => _close(ChatAttachAction.docRequest),
                            ),
                        ],
                      )
                    : WideButton(
                        key: ChatAttachSheet.sendKey,
                        label: l.chatAttachSendN(_picked.length),
                        icon: AppIcons.send,
                        busy: _sending,
                        onPressed: _sending ? null : _send,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(AppLocalizations l) {
    final access = _access;
    final camera = _CameraTile(onTap: () => _close(ChatAttachAction.camera));
    SliverGrid grid(int count, Widget Function(int) cell, {int columns = 3, double ratio = 1}) => SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        childAspectRatio: ratio,
      ),
      delegate: SliverChildBuilderDelegate((context, i) => cell(i), childCount: count),
    );
    if (access == null || (access != GalleryAccess.unsupported && access != GalleryAccess.denied && _album == null)) {
      // Yuklanmoqda: kamera va xira kataklar.
      return [grid(12, (i) => i == 0 ? camera : const _CellSkeleton())];
    }
    if (access == GalleryAccess.unsupported || access == GalleryAccess.denied) {
      return [
        // Ikki katak — bitta to'la qator (yetim katak yo'q).
        grid(
          2,
          (i) => i == 0 ? camera : _OpenGalleryTile(onTap: () => _close(ChatAttachAction.systemGallery)),
          columns: 2,
          ratio: 1.4,
        ),
        if (access == GalleryAccess.denied)
          SliverToBoxAdapter(child: _NoAccess(onSettings: () => unawaited(_gallery.openSettings()))),
      ];
    }
    if (_items.isEmpty && _done) {
      return [
        grid(1, (_) => camera),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
            child: Text(
              l.chatAttachEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      ];
    }
    return [
      grid(_items.length + 1, (i) {
        if (i == 0) return camera;
        final item = _items[i - 1];
        final order = _picked.indexOf(item.id) + 1;
        return _GalleryCell(key: ValueKey('attach-${item.id}'), item: item, order: order, onTap: () => _toggle(item));
      }),
    ];
  }
}

/// Tepa: tutqich, × va albom nomi ("So'nggilar ▾").
class _Header extends StatelessWidget {
  const _Header({required this.title, required this.albums, required this.onAlbum});

  final String title;
  final bool albums;
  final VoidCallback onAlbum;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              IconButton(
                key: ChatAttachSheet.closeKey,
                tooltip: l.commonClose,
                style: IconButton.styleFrom(
                  backgroundColor: cs.surfaceContainerHighest,
                  minimumSize: const Size.square(40),
                ),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(AppIcons.close, size: 20),
              ),
              Expanded(
                child: Center(
                  child: InkWell(
                    onTap: albums ? onAlbum : null,
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              // Sarlavha kesilmaydi: sig'masa kichrayadi.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            if (albums) ...[const SizedBox(width: 4), Icon(AppIcons.expand, size: 18)],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ],
      ),
    );
  }
}

/// Birinchi katak — kamera (Telegram'dagidek to'q katak).
class _CameraTile extends StatelessWidget {
  const _CameraTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: l.chatToolsCamera,
      excludeSemantics: true,
      child: Material(
        key: ChatAttachSheet.cameraKey,
        color: theme.brightness == Brightness.dark ? theme.colorScheme.surfaceContainerHighest : AppColors.brandInk,
        child: InkWell(
          onTap: onTap,
          child: _CellContent(
            icon: AppIcons.cameraFill,
            label: l.chatToolsCamera,
            color: Colors.white,
            style: theme.textTheme.labelMedium,
          ),
        ),
      ),
    );
  }
}

/// Android / ruxsatsiz: tizim galereyasini ochish katagi.
class _OpenGalleryTile extends StatelessWidget {
  const _OpenGalleryTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: cs.primary.withValues(alpha: 0.08),
      child: InkWell(
        onTap: onTap,
        child: _CellContent(
          icon: AppIcons.galleryFill,
          label: l.chatAttachOpenGallery,
          color: cs.primary,
          style: theme.textTheme.labelMedium,
        ),
      ),
    );
  }
}

/// Katak ichidagi belgi va nom: nom katak enida (ko'pi bilan 2 qator), katta matnda ham katakka sig'adi
/// (mazmun kichrayadi, kesilmaydi).
class _CellContent extends StatelessWidget {
  const _CellContent({required this.icon, required this.label, required this.color, required this.style});

  final IconData icon;
  final String label;
  final Color color;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final textStyle = style?.copyWith(color: color, fontWeight: FontWeight.w600);
      // Eng uzun so'z ham bo'linmasin: kerak bo'lsa ustun kengayadi, keyin butun mazmun kichrayadi.
      final probe = TextPainter(
        text: TextSpan(text: label, style: textStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final word = probe.minIntrinsicWidth.ceilToDouble() + 1;
      probe.dispose();
      final width = math.max((c.maxWidth - 16).clamp(40.0, double.infinity), word);
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 30),
                  const SizedBox(height: 6),
                  Text(label, textAlign: TextAlign.center, maxLines: 2, style: textStyle),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _CellSkeleton extends StatelessWidget {
  const _CellSkeleton();

  @override
  Widget build(BuildContext context) => ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest);
}

/// Galereya katagi: kichik nusxa (yumshoq paydo bo'ladi), videoda davomiylik, o'ng tepada tanlash doirasi
/// (tanlangani — ko'k, ichida tartib raqami); tanlangan rasm biroz kichrayadi.
class _GalleryCell extends ConsumerStatefulWidget {
  const _GalleryCell({super.key, required this.item, required this.order, required this.onTap});

  final GalleryItem item;

  /// 0 — tanlanmagan; 1.. — tanlash tartibi.
  final int order;
  final VoidCallback onTap;

  @override
  ConsumerState<_GalleryCell> createState() => _GalleryCellState();
}

class _GalleryCellState extends ConsumerState<_GalleryCell> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final b = await ref.read(chatGalleryProvider).thumbnail(widget.item);
      if (mounted && b != null) setState(() => _bytes = b);
    } catch (_) {
      // Kichik nusxa bo'lmasa — kulrang katak.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final picked = widget.order > 0;
    final motion = motionDurationOf(context, const Duration(milliseconds: 180));
    final bytes = _bytes;
    final item = widget.item;
    return Semantics(
      button: true,
      selected: picked,
      label: item.video ? l.chatAttachMedia : l.chatImageGeneric,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onTap,
        child: ColoredBox(
          color: cs.surfaceContainerHighest,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedScale(
                scale: picked ? 0.88 : 1,
                duration: motion,
                curve: Curves.easeOutBack,
                child: bytes == null
                    ? const SizedBox.expand()
                    : Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        frameBuilder: (context, child, frame, sync) => sync
                            ? child
                            : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: motion, child: child),
                      ),
              ),
              if (item.video)
                PositionedDirectional(
                  start: 6,
                  bottom: 6,
                  child: _Pill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(AppIcons.playFill, size: 11, color: Colors.white),
                        const SizedBox(width: 3),
                        Text(
                          _clock(item.duration),
                          style: theme.textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              PositionedDirectional(
                top: 6,
                end: 6,
                child: AnimatedContainer(
                  duration: motion,
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: picked ? cs.primary : Colors.black.withValues(alpha: 0.12),
                    border: Border.all(color: Colors.white, width: 1.6),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 4)],
                  ),
                  child: picked
                      ? Text(
                          '${widget.order}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _clock(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(8)),
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), child: child),
  );
}

/// iOS cheklangan ruxsat: "Boshqa rasmlarni tanlash ›".
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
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
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(icon, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(AppIcons.chevronRight, size: 16, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ruxsat yo'q: tushuntirish va "Sozlamalarni ochish".
class _NoAccess extends StatelessWidget {
  const _NoAccess({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        children: [
          Text(
            l.chatAttachNoAccessTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            l.chatAttachNoAccessText,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          WideButton(label: l.scannerOpenSettings, kind: WideButtonKind.tonal, onPressed: onSettings),
        ],
      ),
    );
  }
}

class _Tab {
  const _Tab(this.icon, this.label, {required this.onTap, this.selected = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
}

/// Pastdagi suzuvchi panel (Telegram'dagi shisha panel): o'rtada ixcham kapsula, har band — belgi va nom,
/// tanlangani — och ko'k fonli. Bandlar kam bo'lsa panel cho'zilmaydi.
class _TabBar extends StatelessWidget {
  const _TabBar({super.key, required this.items});

  final List<_Tab> items;

  /// Bitta bandning eng katta eni.
  static const _itemMax = 84.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, c) {
        final each = math.min(_itemMax, (c.maxWidth - 10) / items.length);
        return Center(
          child: Material(
            color: (dark ? cs.surfaceContainerHigh : cs.surface).withValues(alpha: 0.97),
            elevation: 6,
            shadowColor: Colors.black.withValues(alpha: 0.25),
            shape: StadiumBorder(side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6))),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final t in items)
                    SizedBox(
                      width: each,
                      child: Semantics(
                        button: true,
                        selected: t.selected,
                        label: t.label,
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: t.onTap,
                          customBorder: const StadiumBorder(),
                          child: Ink(
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              color: t.selected ? cs.primary.withValues(alpha: 0.12) : Colors.transparent,
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 52),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(t.icon, size: 22, color: t.selected ? cs.primary : cs.onSurface),
                                    const SizedBox(height: 3),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        t.label,
                                        maxLines: 1,
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          fontSize: 11,
                                          color: t.selected ? cs.primary : cs.onSurface,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
