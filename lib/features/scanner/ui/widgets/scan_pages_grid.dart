import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_add_tile.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_tile.dart';

/// Sahifalar to'ri (2–3 ustun): bosilsa — sahifa to'liq ekranda, "⋮" — amallar,
/// bosib turib surilsa — tartib o'zgaradi (boshqa sahifalar silliq joy
/// bo'shatadi, chetga yaqinlashsa sahifa o'zi suriladi). Ekran o'quvchida —
/// "Oldinga/Keyinga surish" amallari. Oxirida skelet (yozilayotgan varaqlar)
/// va "Sahifa qo'shish".
class ScanPagesGrid extends StatefulWidget {
  const ScanPagesGrid({
    super.key,
    required this.pages,
    required this.pending,
    required this.onOpen,
    required this.onMenu,
    required this.onMove,
    this.onAdd,
  });

  final List<ReviewPage> pages;
  final int pending;
  final void Function(ReviewPage page) onOpen;
  final void Function(ReviewPage page) onMenu;
  final void Function(int from, int to) onMove;

  /// null — qo'shib bo'lmaydi (chegara, ish ketmoqda): katak chizilmaydi.
  final VoidCallback? onAdd;

  /// Kataklar orasi.
  static const gap = 12.0;

  /// Ustunlar: telefonda 3 ta katak (≥ 100 pt) sig'sa — 3, aks holda 2; keng
  /// ekranda (yotiq telefon, planshet) katak ~150 pt bo'lguncha — 4–6.
  static int columnsFor(double width) {
    if (width >= 600) return ((width + gap) / (150 + gap)).floor().clamp(4, 6);
    return width >= 3 * 100 + 2 * gap ? 3 : 2;
  }

  @override
  State<ScanPagesGrid> createState() => _ScanPagesGridState();
}

class _ScanPagesGridState extends State<ScanPagesGrid> {
  final _box = GlobalKey();

  /// Surish paytidagi tartib (kalitlar); surilmayotganda — null.
  List<int>? _order;
  int? _dragKey;
  int _dragFrom = -1;

  /// Barmoq (to'r koordinatalarida) va katak ichidagi ushlangan nuqta.
  Offset _finger = Offset.zero;
  Offset _grab = Offset.zero;
  Offset _lastGlobal = Offset.zero;
  Timer? _autoScroll;

  // Oxirgi joylashuv (surishda katak topish uchun).
  int _cols = 3;
  double _tileW = 0;
  double _tileH = 0;

  @override
  void dispose() {
    _autoScroll?.cancel();
    super.dispose();
  }

  List<int> get _keys => _order ?? [for (final p in widget.pages) p.key];

  Offset _slot(int i) =>
      Offset((i % _cols) * (_tileW + ScanPagesGrid.gap), (i ~/ _cols) * (_tileH + ScanPagesGrid.gap));

  Offset _local(Offset global) {
    final box = _box.currentContext?.findRenderObject() as RenderBox?;
    return box == null || !box.attached ? global : box.globalToLocal(global);
  }

  void _start(ReviewPage page, LongPressStartDetails d) {
    final from = widget.pages.indexWhere((p) => p.key == page.key);
    if (from < 0) return;
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _order = [for (final p in widget.pages) p.key];
      _dragKey = page.key;
      _dragFrom = from;
      _grab = d.localPosition;
      _lastGlobal = d.globalPosition;
      _finger = _local(d.globalPosition);
    });
  }

  void _drag(LongPressMoveUpdateDetails d) {
    if (_dragKey == null) return;
    _lastGlobal = d.globalPosition;
    _follow();
    _edgeScroll();
  }

  /// Barmoq ostidagi katakka ko'chiradi.
  void _follow() {
    final key = _dragKey;
    final order = _order;
    if (key == null || order == null) return;
    final finger = _local(_lastGlobal);
    final center = finger - _grab + Offset(_tileW / 2, _tileH / 2);
    final rows = (order.length / _cols).ceil();
    final int col = (center.dx / (_tileW + ScanPagesGrid.gap)).floor().clamp(0, _cols - 1);
    final int row = (center.dy / (_tileH + ScanPagesGrid.gap)).floor().clamp(0, math.max(0, rows - 1));
    final int target = (row * _cols + col).clamp(0, order.length - 1);
    final current = order.indexOf(key);
    setState(() {
      _finger = finger;
      if (current != target && current >= 0) {
        order
          ..removeAt(current)
          ..insert(target, key);
        unawaited(HapticFeedback.selectionClick());
      }
    });
  }

  /// Barmoq ko'rinib turgan joyning chetiga yaqin — sahifa o'zi suriladi.
  void _edgeScroll() {
    final scrollable = Scrollable.maybeOf(context);
    final box = scrollable?.context.findRenderObject() as RenderBox?;
    if (scrollable == null || box == null || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height;
    const zone = 72.0;
    final y = _lastGlobal.dy;
    final speed = y < top + zone
        ? -((top + zone - y) / zone).clamp(0.0, 1.0)
        : y > bottom - zone
        ? ((y - (bottom - zone)) / zone).clamp(0.0, 1.0)
        : 0.0;
    if (speed == 0) {
      _autoScroll?.cancel();
      _autoScroll = null;
      return;
    }
    _autoScroll ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      final position = scrollable.position;
      final y = _lastGlobal.dy;
      final s = y < top + zone
          ? -((top + zone - y) / zone).clamp(0.0, 1.0)
          : y > bottom - zone
          ? ((y - (bottom - zone)) / zone).clamp(0.0, 1.0)
          : 0.0;
      final next = (position.pixels + s * 14).clamp(position.minScrollExtent, position.maxScrollExtent);
      if (s == 0 || next == position.pixels || _dragKey == null) {
        _autoScroll?.cancel();
        _autoScroll = null;
        return;
      }
      position.jumpTo(next);
      _follow();
    });
  }

  void _end() {
    _autoScroll?.cancel();
    _autoScroll = null;
    final key = _dragKey;
    final order = _order;
    final from = _dragFrom;
    if (key == null || order == null) return;
    final to = order.indexOf(key);
    setState(() {
      _dragKey = null;
      _order = null;
      _dragFrom = -1;
    });
    if (from >= 0 && to >= 0 && from != to) widget.onMove(from, to);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reduce = reduceMotionOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        const gap = ScanPagesGrid.gap;
        _cols = ScanPagesGrid.columnsFor(c.maxWidth);
        _tileW = (c.maxWidth - gap * (_cols - 1)) / _cols;
        _tileH = ScanPageTile.heightFor(context, _tileW);
        final keys = _keys;
        final byKey = {for (final p in widget.pages) p.key: p};
        final add = widget.onAdd;
        final count = keys.length + widget.pending + (add == null ? 0 : 1);
        final rows = count == 0 ? 0 : (count / _cols).ceil();
        final height = rows == 0 ? 0.0 : rows * _tileH + (rows - 1) * gap;
        final duration = reduce ? Duration.zero : const Duration(milliseconds: 220);

        Widget positioned(Key key, Offset at, Widget child, {bool follow = false}) => AnimatedPositioned(
          key: key,
          left: at.dx,
          top: at.dy,
          width: _tileW,
          height: _tileH,
          duration: follow ? Duration.zero : duration,
          curve: Curves.easeOutCubic,
          child: child,
        );

        final children = <Widget>[];
        Widget? dragged;
        for (var i = 0; i < keys.length; i++) {
          final page = byKey[keys[i]];
          if (page == null) continue;
          final dragging = page.key == _dragKey;
          final tile = ScanPageTile(
            page: page,
            number: i + 1,
            lifted: dragging,
            onTap: () => widget.onOpen(page),
            onMenu: () => widget.onMenu(page),
            onLongPressStart: (d) => _start(page, d),
            onLongPressMoveUpdate: _drag,
            onLongPressEnd: (_) => _end(),
            onLongPressCancel: _end,
            onMoveEarlier: i > 0 ? () => widget.onMove(i, i - 1) : null,
            onMoveLater: i < keys.length - 1 ? () => widget.onMove(i, i + 1) : null,
            moveEarlierLabel: l.scannerPageMoveEarlier,
            moveLaterLabel: l.scannerPageMoveLater,
          );
          final at = dragging ? _finger - _grab : _slot(i);
          final w = positioned(ValueKey('page-${page.key}'), at, tile, follow: dragging);
          // Surilayotgan sahifa boshqalar ustida chiziladi (kalit bir xil — holati saqlanadi).
          if (dragging) {
            dragged = w;
          } else {
            children.add(w);
          }
        }
        for (var j = 0; j < widget.pending; j++) {
          children.add(
            positioned(
              ValueKey('pending-$j'),
              _slot(keys.length + j),
              ScanPageTile.skeleton(semanticsLabel: l.scannerWriting),
            ),
          );
        }
        if (add != null) {
          children.add(
            positioned(
              const ValueKey('add'),
              _slot(keys.length + widget.pending),
              ScanAddTile(label: l.scannerAddPage, onTap: add),
            ),
          );
        }
        if (dragged != null) children.add(dragged);
        return SizedBox(
          key: _box,
          height: height,
          child: Stack(clipBehavior: Clip.none, children: children),
        );
      },
    );
  }
}
