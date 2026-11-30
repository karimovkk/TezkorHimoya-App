import 'dart:async';
import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_image_page.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_mode_switch.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_page_counter.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_pages_view.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_reading_view.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_action_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_args.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_header.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/protected_content.dart';
import 'package:tezkor_himoya_app/core/widgets/screen_privacy_scope.dart';

/// Hujjatni alohida to'liq sahifada ochadi: ildiz navigatorida (pastki
/// menyusiz), ochilgan joyning ustida. Sahifa yopilganda tugaydi.
///
/// Sahifa GoRouter yo'li emas (`extra` bilan `push` emas — 2026-11-20
/// tekshiruvi): router yangilanganda (sessiya, rozilik, ilova fondan
/// qaytganda) go_router `extra` ni yo'qotadi va `push` kelajagi hech qachon
/// tugamaydi — hujjat o'rnida bo'sh sahifa qolardi. Oddiy sahifa ostidagi
/// sahifaga bog'langan: u yopilsa (chiqish, yo'naltirish) — ko'ruvchi ham.
/// "Orqaga" (tugma, Android, iOS surishi) — ochilgan joyga.
Future<void> openDocViewer(BuildContext context, DocViewerArgs args) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: Routes.docViewer),
        builder: (_) => DocViewerScreen(args: args),
      ),
    );

/// Hujjat ko'ruvchisi (2026-11-20, "Varaq + O'qish"): asl ko'rinishdagi oq A4
/// varaqlar (barmoq bilan 1–4×, ikki marta bosish — matn eniga) va bir
/// bosishda "O'qish" — telefon eniga oqizilgan, kattalashadigan matn.
///
/// - Tepada: orqaga, nom (o'raladi) va "Namuna · 2 bet".
/// - Pastda suzib turadi: "Varaq · 1/2 | O'qish" (PDF'da — faqat "1 / 2");
///   pastga surilganda yashirinadi, tepaga surilganda qaytadi.
/// - Pastki panel — [DocViewerArgs.actions].
/// - [DocViewerArgs.protected]: hujjat `ProtectedContent` ichida (ekran rasmi,
///   yozuvi va uzatishdan himoya), ulashish/saqlash tugmalari yo'q.
/// - [DocSource.load]: yuklanguncha varaq skeleti, xatoda "Qayta urinish";
///   faylni ochib bo'lmasa (`DocFileException`: eski `.doc`, parol, buzilgan,
///   juda katta) — "Faylni ochib bo'lmadi", sababi va (ulashish bo'lsa)
///   "Ulashish"ga ishora; qayta urinish yo'q (o'sha baytlar yana o'qilardi).
/// - Pastga surilganda sarlavha ixchamlashadi (izoh va qo'shimcha qator
///   yig'iladi), tepaga surilganda — qaytadi.
/// - [args] yo'q (tashqi havola, tiklangan holat) — sahifa o'zini yopadi.
///   Birinchi kelgan [args] saqlanadi: keyin null kelsa ham hujjat joyida.
class DocViewerScreen extends StatefulWidget {
  const DocViewerScreen({super.key, required this.args});

  final DocViewerArgs? args;

  /// Juda uzun hujjat (shuncha belgidan ko'p) sahifa ochilish animatsiyasi
  /// tugagach, bo'lib-bo'lib bo'linadi ([DocLayout.build]) — animatsiya ham,
  /// keyingi kadrlar ham qotmasin; shu payt varaq skeleti.
  static const heavyChars = DocLayout.heavyChars;

  /// Eng ko'p varaq: undan uzun hujjat ilovada ko'rsatilmaydi ("juda katta",
  /// faylda — "Ulashish") — telefon xotirasi va ochilish tezligi uchun.
  static const maxPages = 500;

  @override
  State<DocViewerScreen> createState() => _DocViewerScreenState();
}

class _DocViewerScreenState extends State<DocViewerScreen> {
  /// Oxirgi kelgan [DocViewerScreen.args] (null kelsa — avvalgisi qoladi).
  late DocViewerArgs? _args = widget.args;

  bool _started = false;
  bool _loading = true;
  Object? _error;
  DocLayout? _layout;
  List<DocBlock> _blocks = const [];
  DocPageSpec _spec = DocPageSpec.a4;
  DocPageImages? _images;
  int _token = 0;

  late DocViewerMode _mode = _args?.initialMode ?? DocViewerMode.pages;
  final _page = ValueNotifier<int>(0);
  final _chrome = ValueNotifier<bool>(true);

  /// Surilish ulushi (0..1) — rejim almashganda joy saqlanadi.
  double _fraction = 0;
  double _travel = 0;
  ScrollController? _reading;

  bool get _canRead => _images == null && _layout != null;
  int get _pageCount => _images?.pageCount ?? _layout?.pageCount ?? 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final args = _args;
    if (args == null) {
      _closeSoon();
      return;
    }
    _resolve(args.source, sync: true);
  }

  @override
  void didUpdateWidget(DocViewerScreen old) {
    super.didUpdateWidget(old);
    // Nom, izoh va banner yangilanishi mumkin (masalan, hujjat yuklangach);
    // manba bir marta o'qiladi. null — avvalgisi qoladi.
    final next = widget.args;
    if (next != null) _args = next;
  }

  @override
  void dispose() {
    _token++;
    _layout?.dispose();
    _images?.dispose();
    _reading?.dispose();
    _page.dispose();
    _chrome.dispose();
    super.dispose();
  }

  // ── Manba ──────────────────────────────────────────────────────────

  /// [sync] — `didChangeDependencies` dan (qurilish keyin keladi, `setState` kerak emas).
  void _update(bool sync, VoidCallback fn) => sync ? fn() : setState(fn);

  void _resolve(DocSource source, {bool sync = false, int depth = 0}) {
    final token = ++_token;
    switch (source) {
      case DocLoadSource(:final loader):
        _update(sync, () {
          _loading = true;
          _error = null;
        });
        unawaited(_load(loader, token, depth));
      case final DocTextSource s:
        _setBlocks(s.parse(), DocPageSpec.a4, sync: sync, token: token);
      case DocBlocksSource(:final blocks, :final spec):
        _setBlocks(blocks, spec, sync: sync, token: token);
      case DocPagesSource(:final images):
        _update(sync, () {
          final old = _layout;
          _layout = null;
          _blocks = const [];
          if (!identical(_images, images)) _images?.dispose();
          _images = images;
          _mode = DocViewerMode.pages;
          _loading = false;
          _error = null;
          _disposeLater(old);
        });
    }
  }

  Future<void> _load(Future<DocSource> Function() loader, int token, int depth) async {
    final DocSource next;
    try {
      next = await loader();
      if (next is DocLoadSource && depth >= 3) throw StateError('DocSource.load: too many nested loaders');
    } catch (e) {
      if (!mounted || token != _token) return;
      setState(() {
        _loading = false;
        _error = e;
      });
      return;
    }
    if (!mounted || token != _token) {
      // Sahifa yopilgan yoki boshqa yuklash boshlangan — PDF manbasi bo'shatiladi.
      if (next is DocPagesSource) next.images.dispose();
      return;
    }
    _resolve(next, depth: depth + 1);
  }

  void _setBlocks(List<DocBlock> blocks, DocPageSpec spec, {required bool sync, required int token}) {
    if (blocks.isEmpty || DocLayout.charCount(blocks) <= DocViewerScreen.heavyChars) {
      final layout = blocks.isEmpty ? null : DocLayout.of(blocks, spec: spec, maxPages: DocViewerScreen.maxPages + 1);
      _update(sync, () => _apply(blocks, spec, layout));
      return;
    }
    // Katta hujjat: skelet (shu varaq o'lchamida), sahifa ochilgach — bo'lib-bo'lib.
    _update(sync, () {
      _loading = true;
      _error = null;
      _spec = spec;
    });
    _afterTransition(() {
      if (mounted && token == _token) unawaited(_layOut(blocks, spec, token));
    });
  }

  /// Katta hujjatni kadrlar orasida bo'ladi; sahifa yopilsa yoki boshqa manba
  /// kelsa — to'xtaydi (o'lchangan matnlar bo'shatiladi).
  Future<void> _layOut(List<DocBlock> blocks, DocPageSpec spec, int token) async {
    final layout = await DocLayout.build(
      blocks,
      spec: spec,
      maxPages: DocViewerScreen.maxPages + 1,
      cancelled: () => !mounted || token != _token,
    );
    if (layout == null) return;
    if (!mounted || token != _token) {
      layout.dispose();
      return;
    }
    setState(() => _apply(blocks, spec, layout));
  }

  /// Tayyor bo'linishni ko'rsatadi; [DocViewerScreen.maxPages] dan uzun — "juda katta".
  void _apply(List<DocBlock> blocks, DocPageSpec spec, DocLayout? layout) {
    final old = _layout;
    _images?.dispose();
    _images = null;
    _blocks = blocks;
    _spec = spec;
    _loading = false;
    _error = null;
    _disposeLater(old);
    if (layout != null && !layout.complete) {
      // Juda uzun hujjat: bo'linish to'xtatildi — ko'rsatilmaydi.
      layout.dispose();
      _layout = null;
      _blocks = const [];
      _error = DocFileException(DocFileProblem.tooLarge);
      return;
    }
    _layout = layout;
  }

  /// Sahifa ochilish animatsiyasi tugagach (bo'lmasa — keyingi kadrda).
  ///
  /// Sahifa qo'shilgan birinchi kadrda yo'l hali sahna ortida (`offstage`,
  /// Hero o'lchovi) — u paytda animatsiya "tugagan" ko'rinadi; shuning uchun
  /// keyingi kadrda qayta qaraladi (aks holda og'ir ish aynan ochilish
  /// animatsiyasi paytida boshlanib qolardi).
  void _afterTransition(VoidCallback run) {
    final route = ModalRoute.of(context);
    if (route != null && route.offstage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _afterTransition(run);
      });
      return;
    }
    final animation = route?.animation;
    if (animation == null || animation.status == AnimationStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => run());
      return;
    }
    late final AnimationStatusListener listener;
    listener = (status) {
      if (status == AnimationStatus.completed) {
        animation.removeStatusListener(listener);
        run();
      } else if (status == AnimationStatus.dismissed) {
        animation.removeStatusListener(listener);
      }
    };
    animation.addStatusListener(listener);
  }

  /// Eski bo'linish keyingi kadrdan keyin bo'shatiladi (joriy kadr uni chizib bo'lsin).
  void _disposeLater(DocLayout? layout) {
    if (layout == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => layout.dispose());
  }

  void _retry() {
    final args = _args;
    if (args == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    _resolve(args.source);
  }

  void _closeSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.maybeOf(context);
      if (navigator != null && navigator.canPop()) {
        navigator.pop();
        return;
      }
      GoRouter.maybeOf(context)?.go(Routes.splash);
    });
  }

  // ── Rejim va suzuvchi boshqaruv ────────────────────────────────────

  void _setMode(DocViewerMode mode) {
    if (mode == _mode || (mode == DocViewerMode.reading && !_canRead)) return;
    final old = _reading;
    if (old != null && old.hasClients) {
      final p = old.position;
      _fraction = p.maxScrollExtent <= 0 ? 0 : (p.pixels / p.maxScrollExtent).clamp(0.0, 1.0);
    }
    setState(() {
      _mode = mode;
      _reading = mode == DocViewerMode.reading ? ScrollController() : null;
    });
    _chrome.value = true;
    _travel = 0;
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    if (mode == DocViewerMode.reading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _reading;
        if (!mounted || c == null || !c.hasClients || _fraction <= 0) return;
        final p = c.position;
        c.jumpTo((_fraction * p.maxScrollExtent).clamp(0.0, p.maxScrollExtent));
      });
    }
  }

  /// Pastga surilganda suzuvchi boshqaruv yashirinadi, tepaga — qaytadi;
  /// boshida va oxirida doim ko'rinadi.
  void _onTravel(double delta, {required bool atEdge}) {
    if (atEdge) {
      _travel = 0;
      _chrome.value = true;
      return;
    }
    if (delta == 0) return;
    if ((delta > 0) != (_travel > 0)) _travel = 0;
    _travel += delta;
    if (_travel > 24) {
      _chrome.value = false;
    } else if (_travel < -24) {
      _chrome.value = true;
    }
  }

  void _onPagesScroll(double fraction, double delta) {
    _fraction = fraction;
    _onTravel(delta, atEdge: fraction <= 0.001 || fraction >= 0.999);
  }

  bool _onReadingScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical || n is! ScrollUpdateNotification) return false;
    final m = n.metrics;
    _fraction = m.maxScrollExtent <= 0 ? 0 : (m.pixels / m.maxScrollExtent).clamp(0.0, 1.0);
    _onTravel(n.scrollDelta ?? 0, atEdge: m.pixels <= m.minScrollExtent + 1 || m.pixels >= m.maxScrollExtent - 1);
    return false;
  }

  // ── Qurilish ───────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final args = _args;
    if (args == null) return const Scaffold(body: SizedBox.shrink());
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final reading = _mode == DocViewerMode.reading && _canRead;
    final ready = !_loading && _error == null;
    final count = ready ? _pageCount : 0;
    final subtitle = [
      if ((args.subtitle ?? '').isNotEmpty) args.subtitle!,
      if (count > 0) l.docViewerPages(count),
    ].join(' · ');
    final actions = args.protected
        ? [
            for (final a in args.actions)
              if (!a.exports) a,
          ]
        : args.actions;
    final bottomSafe = actions.isEmpty ? MediaQuery.paddingOf(context).bottom : 0.0;
    // Ekran o'quvchi yoqilganda sarlavha doim to'liq.
    final always = MediaQuery.accessibleNavigationOf(context);
    final banner = args.banner;
    final page = Scaffold(
      backgroundColor: reading ? cs.surface : DocPalette.desk(cs),
      body: Column(
        children: [
          // Pastga surilganda (suzuvchi boshqaruv bilan birga) sarlavha ixchamlashadi
          // va banner yig'iladi — hujjatga joy (tor ekran, katta matn).
          ValueListenableBuilder<bool>(
            valueListenable: _chrome,
            builder: (context, shown, _) {
              final compact = !shown && !always && ready;
              return Column(
                children: [
                  DocViewerHeader(title: args.title, subtitle: subtitle, compact: compact),
                  if (banner != null) _Collapse(collapsed: compact, child: banner),
                ],
              );
            },
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: _content(context, l, args, reading: reading, bottomSafe: bottomSafe),
                ),
                if (count > 0)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12 + bottomSafe,
                    child: Center(child: _floating(context, l, reading, count)),
                  ),
              ],
            ),
          ),
          if (actions.isNotEmpty) DocViewerActionBar(actions: actions),
        ],
      ),
    );
    return args.protected ? ScreenPrivacyScope(child: page) : page;
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l,
    DocViewerArgs args, {
    required bool reading,
    required double bottomSafe,
  }) {
    final error = _error;
    if (error is DocFileException) return _FileError(problem: error.problem, canShare: _canShare(args));
    if (error != null) return ErrorView(error: error, onRetry: _retry, codes: args.errorCodes);
    if (_loading) return DocViewerSkeleton(spec: _spec);
    // Suzuvchi boshqaruv ostida hujjat oxiri ham ko'rinsin.
    final floatRoom = DocModeSwitch.segmentHeight + 8 + 24 + bottomSafe;
    final Widget doc;
    final images = _images;
    final layout = _layout;
    if (images != null && images.pageCount > 0) {
      final n = images.pageCount;
      doc = DocPagesView(
        key: const ValueKey('pages'),
        pageCount: n,
        aspectOf: (i) {
          final s = images.pageSizePt(i);
          return s.width <= 0 ? DocPageSpec.a4.aspectRatio : s.height / s.width;
        },
        initialFraction: _fraction,
        bottomInset: floatRoom,
        onPageChanged: (p) => _page.value = p,
        onScroll: _onPagesScroll,
        pageBuilder: (context, slot) => DocImagePage(
          images: images,
          index: slot.index,
          width: slot.width,
          near: slot.near,
          zoom: slot.zoom,
          semanticsLabel: l.docViewerPageOf(slot.index + 1, n),
        ),
      );
    } else if (layout != null) {
      final n = layout.pageCount;
      doc = reading
          ? NotificationListener<ScrollNotification>(
              onNotification: _onReadingScroll,
              child: DocReadingView(
                key: const ValueKey('reading'),
                blocks: _blocks,
                spec: _spec,
                controller: _reading,
                bottomPadding: floatRoom + 16,
              ),
            )
          : DocPagesView(
              key: const ValueKey('pages'),
              pageCount: n,
              aspectOf: (_) => _spec.aspectRatio,
              textInset: (left: _spec.marginLeftMm / _spec.widthMm, right: _spec.marginRightMm / _spec.widthMm),
              initialFraction: _fraction,
              bottomInset: floatRoom,
              onPageChanged: (p) => _page.value = p,
              onScroll: _onPagesScroll,
              pageBuilder: (context, slot) {
                final page = layout.pages[slot.index];
                return DocSheet(
                  page: page,
                  spec: _spec,
                  width: slot.width,
                  // Ekrandan uzoqdagi varaq matni chizilmaydi (uzun hujjat tez ochilsin).
                  paint: slot.near,
                  semanticsLabel: '${l.docViewerPageOf(slot.index + 1, n)}\n${page.text}',
                );
              },
            );
    } else {
      return EmptyView(message: l.docViewerEmpty, icon: AppIcons.duoDocument);
    }
    // Himoyalangan namuna: hujjat faqat ekran himoyasi tasdiqlangach ko'rinadi.
    return args.protected ? ProtectedContent(child: SizedBox.expand(child: doc)) : doc;
  }

  /// Pastki panelda ulashish/saqlash bor (faylni boshqa ilovada ochish mumkin).
  static bool _canShare(DocViewerArgs args) => !args.protected && args.actions.any((a) => a.exports);

  Widget _floating(BuildContext context, AppLocalizations l, bool reading, int count) {
    final duration = motionDurationOf(context, const Duration(milliseconds: 220));
    // Ekran o'quvchi yoqilganda boshqaruv doim ko'rinadi.
    final always = MediaQuery.accessibleNavigationOf(context);
    return ValueListenableBuilder<bool>(
      valueListenable: _chrome,
      builder: (context, shown, child) {
        final visible = shown || always;
        return IgnorePointer(
          ignoring: !visible,
          child: AnimatedSlide(
            offset: visible ? Offset.zero : const Offset(0, 1.6),
            duration: duration,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(opacity: visible ? 1 : 0, duration: duration, child: child),
          ),
        );
      },
      child: ValueListenableBuilder<int>(
        valueListenable: _page,
        builder: (context, page, _) {
          final current = math.min(page + 1, count);
          if (!_canRead) {
            return DocPageCounter(
              text: l.docViewerPageCounter(current, count),
              semanticsLabel: l.docViewerPageOf(current, count),
            );
          }
          return DocModeSwitch(
            reading: reading,
            pagesLabel: reading ? l.docViewerModePages : l.docViewerModePagesAt(current, count),
            readingLabel: l.docViewerModeReading,
            semanticLabel: l.docViewerModeLabel,
            onChanged: (r) => _setMode(r ? DocViewerMode.reading : DocViewerMode.pages),
          );
        },
      ),
    );
  }
}

/// Faylni ko'ruvchida ochib bo'lmadi: sarlavha, sababi va (ulashish bo'lsa)
/// "Ulashish"ga ishora — qayta urinish yo'q (o'sha baytlar yana o'qilardi).
class _FileError extends StatelessWidget {
  const _FileError({required this.problem, required this.canShare});

  final DocFileProblem problem;
  final bool canShare;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final why = switch (problem) {
      DocFileProblem.unsupported => l.docViewerFileUnsupported,
      DocFileProblem.encrypted => l.docViewerFileEncrypted,
      DocFileProblem.damaged => l.docViewerFileDamaged,
      DocFileProblem.tooLarge => l.docViewerFileTooLarge,
    };
    return EmptyView(
      icon: AppIcons.duoDocument,
      title: l.docViewerFileErrorTitle,
      message: canShare ? '$why ${l.docViewerFileShareHint}' : why,
    );
  }
}

/// Banner: ixcham holatda yig'iladi ("Harakatni kamaytirish"da — darhol).
class _Collapse extends StatelessWidget {
  const _Collapse({required this.collapsed, required this.child});

  final bool collapsed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shown = collapsed ? const SizedBox(width: double.infinity) : child;
    // "Harakatni kamaytirish"da AnimatedSize yo'q (0 davomiylik o'lchash paytida
    // o'zini qayta "iflos" qilardi).
    if (reduceMotionOf(context)) return shown;
    return ClipRect(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: shown,
      ),
    );
  }
}
