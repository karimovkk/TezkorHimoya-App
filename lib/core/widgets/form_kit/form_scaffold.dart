import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

/// Forma sahifasi (2026-11-24, egasi: "shablon g'alati bo'lib qolgan" —
/// kulrang KATTA HARF sarlavhali oddiy ro'yxat-forma o'rniga):
///
/// - tepada `AppBar` (orqaga, [actions]); sarlavha ([title]) bosh ([hero])
///   ekrandan surilib chiqqach silliq paydo bo'ladi (boshida — faqat bosh);
/// - [hero] — `FormHero` (katta fonsiz glif, sarlavha, bir gap);
/// - [children] — bo'limlar (`FormSection`, `FormChoiceCards`,
///   `FormQuickChips`), orasida [gap]; sahifa ochilganda navbat bilan yengil
///   so'nib, pastdan ko'tarilib chiqadi ("Harakatni kamaytirish"da darhol);
/// - [saveBar] — pastda yopishgan `FormSaveBar` (klaviatura chiqsa — uning
///   ustida, uy chizig'i ustida).
///
/// ```dart
/// FormScaffold(
///   title: l.calendarNewEvent,
///   hero: FormHero(image: 'assets/images/glyphs/calendar.png', title: l.calendarNewEvent, lead: l.calendarNewEventLead),
///   children: [
///     FormSection(title: l.calendarType, framed: false, children: [FormChoiceCards<EventType>(...)]),
///     FormSection(title: l.calendarWhen, children: [FormFieldRow(...), FormFieldRow(...)]),
///   ],
///   saveBar: FormSaveBar(label: l.commonSave, onPressed: _save, state: _state, onDone: () => context.pop()),
/// )
/// ```
class FormScaffold extends StatefulWidget {
  const FormScaffold({
    super.key,
    required this.title,
    required this.children,
    this.hero,
    this.saveBar,
    this.actions,
    this.help = true,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 28),
    this.gap = 22,
    this.controller,
    this.backgroundColor,
  });

  /// `AppBar` sarlavhasi (bosh surilib ketgach ko'rinadi; boshsiz — doim).
  final String title;
  final List<Widget> children;
  final Widget? hero;
  final Widget? saveBar;
  final List<Widget>? actions;

  /// Sarlavhada «?» — operator va xato/taklif oynasi ([HelpAction], 28235).
  final bool help;
  final EdgeInsets padding;

  /// Bo'limlar orasidagi joy.
  final double gap;
  final ScrollController? controller;
  final Color? backgroundColor;

  /// Bo'limlarning navbat bilan chiqishi: har biri shuncha keyin (eng ko'pi 6 qadam).
  static const stagger = Duration(milliseconds: 55);

  @override
  State<FormScaffold> createState() => _FormScaffoldState();
}

class _FormScaffoldState extends State<FormScaffold> {
  final _heroKey = GlobalKey();
  ScrollController? _own;
  var _showTitle = false;

  ScrollController get _scroll => widget.controller ?? (_own ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _showTitle = widget.hero == null;
    _scroll.addListener(_sync);
  }

  @override
  void didUpdateWidget(FormScaffold old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_sync);
      _scroll.addListener(_sync);
    }
    if (widget.hero == null && !_showTitle) _showTitle = true;
  }

  @override
  void dispose() {
    _scroll.removeListener(_sync);
    _own?.dispose();
    super.dispose();
  }

  /// Bosh sarlavhasi `AppBar` ostiga kirgach — `AppBar` da sarlavha.
  void _sync() {
    if (widget.hero == null || !_scroll.hasClients) return;
    final box = _heroKey.currentContext?.findRenderObject() as RenderBox?;
    final height = box != null && box.hasSize ? box.size.height : 96.0;
    final show = _scroll.offset > math.max(24.0, height - 28);
    if (show != _showTitle) setState(() => _showTitle = show);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hero = widget.hero;
    final pad = widget.padding;
    final titleStyle = theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge!;
    final reduce = reduceMotionOf(context);
    Widget enter(int i, Widget child) =>
        reduce ? child : FadeSlideIn(delay: FormScaffold.stagger * math.min(i, 6), offset: 14, child: child);

    final items = <Widget>[
      if (hero != null) ...[KeyedSubtree(key: _heroKey, child: enter(0, hero)), const SizedBox(height: 26)],
      for (final (i, child) in widget.children.indexed) ...[
        if (i > 0) SizedBox(height: widget.gap),
        enter(i + 1, child),
      ],
    ];
    final save = widget.saveBar;
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: AppBar(
        actions: [...?widget.actions, if (widget.help) const HelpAction()],
        centerTitle: true,
        title: AnimatedOpacity(
          opacity: _showTitle ? 1 : 0,
          duration: motionDurationOf(context, const Duration(milliseconds: 180)),
          child: FitText(widget.title, style: titleStyle, textAlign: TextAlign.center, fitHeight: true),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: pad.copyWith(bottom: pad.bottom + (save == null ? MediaQuery.paddingOf(context).bottom : 0)),
              children: items,
            ),
          ),
          ?save,
        ],
      ),
    );
  }
}
