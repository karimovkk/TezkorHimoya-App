import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

/// "Yutuqlar" va "Tajriba" ro'yxati sahifasi (2026-11-24 dizayn qoidalari):
///
/// - tepada glifli bosh ([hero] — `FormHero`); `AppBar` dagi sarlavha
///   ([title]) bosh ekrandan surilib chiqqach silliq paydo bo'ladi;
/// - [filter] — bosh ostida, ekran chetigacha suriladigan bitta qator
///   (`CapsuleFilterBar(padding: 16)`); bo'lmasa — yo'q;
/// - [children] — kartalar (16 pt chetdan), sahifa ochilganda navbat bilan
///   yengil paydo bo'ladi ("Harakatni kamaytirish"da darhol);
/// - [onRefresh] — tortib yangilash; [bottom] — pastda bitta asosiy amal.
class MeritPage extends StatefulWidget {
  const MeritPage({
    super.key,
    required this.title,
    required this.hero,
    required this.children,
    this.filter,
    this.bottom,
    this.onRefresh,
  });

  final String title;
  final Widget hero;
  final Widget? filter;
  final List<Widget> children;
  final Widget? bottom;
  final Future<void> Function()? onRefresh;

  /// Bo'laklarning navbat bilan chiqishi (eng ko'pi 5 qadam).
  static const stagger = Duration(milliseconds: 55);

  @override
  State<MeritPage> createState() => _MeritPageState();
}

class _MeritPageState extends State<MeritPage> {
  final _scroll = ScrollController();
  final _heroKey = GlobalKey();
  var _showTitle = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_sync);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_sync)
      ..dispose();
    super.dispose();
  }

  /// Bosh sarlavhasi `AppBar` ostiga kirgach — `AppBar` da sarlavha.
  void _sync() {
    if (!_scroll.hasClients) return;
    final box = _heroKey.currentContext?.findRenderObject() as RenderBox?;
    final height = box != null && box.hasSize ? box.size.height : 120.0;
    final show = _scroll.offset > math.max(24.0, height - 28);
    if (show != _showTitle) setState(() => _showTitle = show);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduce = reduceMotionOf(context);
    final titleStyle = theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge!;
    Widget enter(int i, Widget child) =>
        reduce ? child : FadeSlideIn(delay: MeritPage.stagger * math.min(i, 5), offset: 14, child: child);
    const side = EdgeInsets.symmetric(horizontal: 16);
    final filter = widget.filter;
    final bottomInset = widget.bottom == null ? MediaQuery.paddingOf(context).bottom : 0.0;

    final items = <Widget>[
      Padding(
        padding: side,
        child: KeyedSubtree(key: _heroKey, child: enter(0, widget.hero)),
      ),
      const SizedBox(height: 22),
      if (filter != null) ...[enter(1, filter), const SizedBox(height: 14)],
      for (final (i, child) in widget.children.indexed) Padding(padding: side, child: enter(i + 2, child)),
    ];
    Widget list = ListView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(top: 4, bottom: 28 + bottomInset),
      children: items,
    );
    final refresh = widget.onRefresh;
    if (refresh != null) list = RefreshIndicator.adaptive(onRefresh: refresh, child: list);
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: true,
        title: AnimatedOpacity(
          opacity: _showTitle ? 1 : 0,
          duration: motionDurationOf(context, const Duration(milliseconds: 180)),
          child: FitText(widget.title, style: titleStyle, textAlign: TextAlign.center, fitHeight: true),
        ),
      ),
      bottomNavigationBar: widget.bottom,
      body: list,
    );
  }
}
