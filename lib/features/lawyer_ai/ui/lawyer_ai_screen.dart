import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_orb_stage.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_drafts_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_prompts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_drafts_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_labels.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_text_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_answer_view.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_bottom_panel.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_context_bar.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_failure_view.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_feedback_sheet.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_header.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_landing.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_question_bubble.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_thinking.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_unavailable.dart';

/// TH AI — advokat va yurist yordamchisi. 2026-11-24 dan mijoz AI
/// sahifasining o'zi (egasi: "advokat rolidagi AI'ni xuddi mijozdagi AI
/// dizaynini ko'chirib qo'y, moslab"): butun sahifa "tungi" ko'k
/// ([AppTheme.aiNight]), tizim paneli oq.
///
/// - **Bo'sh suhbat** ([LawyerAiLanding]): qum halqasi ("TH AI / Bugun
///   nimadan boshlaymiz?"; bosilsa sochilib, qayta yig'iladi), ish bilan
///   ochilgan bo'lsa — halqa ostida kontekst kartasi, sahifaga mos tayyor
///   savollar, "Matn bo'yicha tahlil" va "So'nggi qoralamalar". Halqa
///   yig'ilgach pastdan shisha savol maydoni chiqadi. Boshqa tabdan
///   qaytilganda qum yana sochilib yig'iladi; sokin sahifa kadr so'ramaydi.
/// - **Suhbat**: sarlavhada avatar, "TH AI" va holat ("Javob
///   tayyorlanmoqda…"), kontekst kartasi sarlavha ostida, savol — o'ngda ko'k
///   pufakcha, javob — chapda "tungi" karta (takliflar, qoralama sifatida
///   saqlash, "Ochish: …", manbalar, baholash, nusxa). Maydon ustida "Tayyor
///   savollar" kapsulasi. Ko'rinishlar silliq almashadi.
///
/// To'rt holat: bo'sh, javob kutilmoqda (nuqtalar va soat), xato (sababi va
/// bitta amal), javob. TH AI hisobga yopiq bo'lsa — butun sahifa "ochiq emas"
/// (yozish maydonisiz).
///
/// Ikki rejim: pastki menyudagi tab (`/s/ai`, ostida menyu — pastki joy
/// shunga moslanadi) va ish sahifasi ustidagi sahifa (`/s/assistant`, ish
/// konteksti bilan, "orqaga" — o'sha sahifa).
///
/// [question] — bosh sahifadan kelgan savol (`?q=`): [token] (`?t=`) bo'yicha
/// bir marta yuboriladi — qayta qurilish, router yangilanishi yoki orqaga
/// qaytishda qayta yuborilmaydi. Havoladagi savol (Siri, vidjet, bildirishnoma)
/// qabul qilinmaydi — yo'l faqat ilova ichidan `push` qilinadi.
///
/// Ish konteksti (2026-11-23, web `openCopilot`): buyurtma, ish, hujjat
/// so'rovi, chat yoki ishlar navbatidan ochilganda havolada sahifa va ish
/// (`?page=&entity=&id=&room=&title=&c_*=` — `lawyerAiAboutRoute`); sahifa
/// ularni `GoRouterState` dan o'qiydi ([aiContext] — testlar uchun). Tayyor
/// savollar sahifaga mos; suhbat — ish bo'yicha alohida. "⋮" — "Qoralamalar"
/// (saqlangan AI qoralamalari) va "Matn bo'yicha tahlil".
class LawyerAiScreen extends ConsumerStatefulWidget {
  const LawyerAiScreen({super.key, this.question = '', this.token = '', this.aiContext});

  final String question;
  final String token;

  /// Kontekst (testlar); null — havoladan, u ham bo'lmasa — bosh sahifa.
  final LawyerAiContext? aiContext;

  @override
  ConsumerState<LawyerAiScreen> createState() => _LawyerAiScreenState();
}

class _LawyerAiScreenState extends ConsumerState<LawyerAiScreen> {
  /// Yuborib bo'lingan savol belgilari (`?t=`) — ilova ishlab turguncha.
  static final _usedTokens = <String>{};

  final _input = TextEditingController();

  /// Suhbat tasmasi va bo'sh suhbat ro'yxati — alohida (almashish paytida
  /// ikkalasi birga turadi).
  final _scroll = ScrollController();
  final _landingScroll = ScrollController();
  final _keys = <String, GlobalKey>{};
  final _orb = GlobalKey<AiParticleOrbState>();

  /// Halqa qanchalik "bor": sochilganda halqa ichidagi yozuv so'nadi.
  final _presence = ValueNotifier<double>(1);

  /// Sahifa konteksti (bir marta aniqlanadi).
  LawyerAiContext? _ctx;

  /// Halqa yig'ildi — bo'sh suhbatning qolgan qismlari ko'rinadi.
  bool _ready = false;

  /// Savol maydoni chiqqan (halqa yig'ilgan yoki suhbat boshlangan); boshqa
  /// tabdan qaytib halqa qayta yig'ilayotganda — yashirin (mijoz sahifasidagidek).
  bool _barShown = false;

  /// Bosh sahifadan kelgan savol hali yuborilmagan — sahifa darhol suhbat
  /// ko'rinishida (bo'sh suhbat bir kadr ham chaqnamasin).
  bool _seedPending = false;

  /// Pastki qism (savol maydoni, eslatma, kapsula) balandligi.
  double _panel = AiPromptBar.height + 24;

  /// Sahifa ekranda ko'rinadimi (tab almashganda va ustiga sahifa ochilganda o'zgaradi).
  ValueListenable<TickerModeData>? _shown;
  bool _wasShown = true;

  /// Oxirgi marta yashiringanda boshqa tabga o'tilganmi.
  bool _hiddenByTab = false;

  @override
  void initState() {
    super.initState();
    _seedPending = _wantsSeed();
    WidgetsBinding.instance.addPostFrameCallback((_) => _seed());
  }

  /// Pastki menyudagi tab (2026-11-23) tirik qoladi: bosh sahifadan keyingi savol shu sahifaga yangi `t` bilan
  /// keladi — u ham bir marta yuboriladi.
  @override
  void didUpdateWidget(covariant LawyerAiScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.token != oldWidget.token || widget.question != oldWidget.question) {
      _seedPending = _wantsSeed();
      WidgetsBinding.instance.addPostFrameCallback((_) => _seed());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ctx ??= widget.aiContext ?? _fromLink() ?? LawyerAiContext.home;
    final next = TickerMode.getValuesNotifier(context);
    if (identical(next, _shown)) return;
    _shown?.removeListener(_onShownChanged);
    _shown = next..addListener(_onShownChanged);
    _wasShown = next.value.enabled;
  }

  /// Havoladagi kontekst (`GoRouterState`); router yo'q (test) — null.
  LawyerAiContext? _fromLink() {
    try {
      return LawyerAiContext.fromQuery(GoRouterState.of(context).uri.queryParameters);
    } catch (_) {
      return null;
    }
  }

  LawyerAiContext get _context => _ctx ?? LawyerAiContext.home;

  @override
  void dispose() {
    _shown?.removeListener(_onShownChanged);
    _input.dispose();
    _scroll.dispose();
    _landingScroll.dispose();
    _presence.dispose();
    super.dispose();
  }

  LawyerAiController get _notifier => ref.read(lawyerAiProvider(_context.key).notifier);

  /// Savol sahifa konteksti bilan.
  void _ask(String q) => _notifier.send(q, context: _context);

  /// Bosh sahifadan kelgan, hali yuborilmagan savol bormi.
  bool _wantsSeed() {
    final q = widget.question.trim();
    final t = widget.token.trim();
    return q.isNotEmpty && (t.isEmpty || !_usedTokens.contains(t));
  }

  /// Bosh sahifadan kelgan savol — bir marta.
  void _seed() {
    if (!mounted) return;
    final q = widget.question.trim();
    final t = widget.token.trim();
    if (q.isNotEmpty && (t.isEmpty || _usedTokens.add(t))) _ask(q);
    if (_seedPending) setState(() => _seedPending = false);
  }

  /// Suhbat ko'rinishidami (savollar bor yoki savol yuborilmoqda).
  bool get _chatMode => _seedPending || ref.read(lawyerAiProvider(_context.key)).turns.isNotEmpty;

  /// Sahifa ko'rinishi o'zgardi: boshqa tabdan qaytilganda bo'sh suhbatdagi
  /// qum yana sochilib yig'iladi — shu kadrning o'zida (eski halqa bir kadr
  /// ham ko'rinmasin). Ustidagi sahifa yopilganda — yo'q.
  void _onShownChanged() {
    final shown = _shown?.value.enabled ?? true;
    if (!shown && _wasShown) {
      // Qoralamalar va boshqa sahifalar ildiz navigatorida ochiladi: bo'lim
      // o'z navigatorida baribir "joriy" qoladi — shuning uchun ildizni ham
      // tekshiramiz (tab almashganda ildizda qaytadigan sahifa yo'q).
      final current = ModalRoute.of(context)?.isCurrent ?? true;
      _hiddenByTab = current && !(Navigator.maybeOf(context, rootNavigator: true)?.canPop() ?? false);
    }
    final back = shown && !_wasShown;
    _wasShown = shown;
    if (!back || !_hiddenByTab || _chatMode) return;
    _orb.currentState?.replay();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _ready = false;
        _barShown = false;
      });
    });
  }

  void _assembled() {
    if (!mounted || (_ready && _barShown)) return;
    setState(() {
      _ready = true;
      _barShown = true;
    });
  }

  void _onPanel(double height) {
    if (mounted && (height - _panel).abs() > 0.5) setState(() => _panel = height);
  }

  GlobalKey _keyOf(String id) => _keys[id] ??= GlobalKey();

  Duration get _motion => reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 300);

  /// Eng pastga (yangi savol va kutish ko'rinsin).
  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (_motion == Duration.zero) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(0, duration: _motion, curve: Curves.easeOutCubic);
      }
    });
  }

  /// Savol boshi ekran tepasiga (javob boshidan o'qiladi).
  void _reveal(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[id]?.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(ctx, alignment: 1, duration: _motion, curve: Curves.easeOutCubic);
    });
  }

  void _onChange(LawyerAiState? prev, LawyerAiState next) {
    final before = {for (final t in prev?.turns ?? const <LawyerAiTurn>[]) t.id: t.status};
    for (final t in next.turns) {
      final was = before[t.id];
      if (t.status == LawyerAiTurnStatus.sending && was != LawyerAiTurnStatus.sending) {
        _toBottom();
      } else if (was == LawyerAiTurnStatus.sending && t.status == LawyerAiTurnStatus.done) {
        _reveal(t.id);
      } else if (was == LawyerAiTurnStatus.sending && t.status == LawyerAiTurnStatus.stopped) {
        // To'xtatilgan savol yozish maydoniga qaytadi (maydon bo'sh bo'lsa).
        if (_input.text.trim().isEmpty) {
          _input.value = TextEditingValue(
            text: t.ask,
            selection: TextSelection.collapsed(offset: t.ask.length),
          );
        }
      }
    }
  }

  /// Qoralamalar kaliti: kontekst bog'langan bo'lsa — shu ish, aks holda hammasi.
  String _draftsKey(LawyerAiState s) {
    final entity = _context.entity;
    return s.attached && entity != null ? entity.key : 'none';
  }

  /// "Tortib yangilash": qoralamalar qayta o'qiladi (TH AI tekshiruvi o'tmagan bo'lsa — u ham).
  Future<void> _refresh() async {
    ref.read(lawyerAiAccessProvider.notifier).retry();
    final key = _draftsKey(ref.read(lawyerAiProvider(_context.key)));
    try {
      await ref.read(lawyerAiDraftsProvider(key).notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tinglash — shu (ConsumerState) qurishida; sahifaning o'zi "tungi" tema ostida.
    ref.listen(lawyerAiProvider(_context.key), _onChange);
    return Theme(
      data: AppTheme.aiNight(),
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    final media = MediaQuery.of(context);
    final ctx = _context;
    final provider = lawyerAiProvider(ctx.key);
    final access = ref.watch(lawyerAiAccessProvider);
    final s = ref.watch(provider);
    final denied = access.isDenied;
    final chat = !denied && (s.turns.isNotEmpty || _seedPending);
    if (chat) _barShown = true;
    final prompts = lawyerAiPrompts(
      surface: ctx.surface,
      hasEntity: s.attached && ctx.entity != null,
      tools: access.tools,
    );
    final follow = s.turns.isNotEmpty && prompts.isNotEmpty && !s.sending;
    final reduce = reduceMotionOf(context);
    final appear = reduce ? Duration.zero : const Duration(milliseconds: 750);
    final orb = AiOrbGeometry.of(media);
    final top = orb.top;
    // Klaviatura ochiq bo'lsa (sahifa allaqachon uning ustiga ko'tarilgan) —
    // maydon pastga yopishadi; aks holda pastki menyu (tab) yoki uy chizig'i ustida.
    final keyboard = View.of(context).viewInsets.bottom > 0;
    final barBottom = (keyboard ? 0.0 : media.padding.bottom) + 12;
    final listBottom = barBottom + _panel + 24;
    final panelShown = chat || _barShown;
    final back = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final drafts = denied || chat ? null : ref.watch(lawyerAiDraftsProvider(_draftsKey(s)));
    final contextBar = LawyerAiContextBar.shows(ctx)
        ? LawyerAiContextBar(
            ai: ctx,
            attached: s.attached,
            onDetach: () => _notifier.detach(),
            onAttach: () => _notifier.attach(),
          )
        : null;

    final Widget content;
    if (denied) {
      content = Padding(
        padding: EdgeInsets.only(top: top),
        child: const LawyerAiUnavailable(),
      );
    } else if (chat) {
      content = KeyedSubtree(
        key: const ValueKey('chat'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: top),
            if (contextBar != null) Padding(padding: const EdgeInsets.fromLTRB(16, 2, 16, 4), child: contextBar),
            // Tasma pastki qism ustida tugaydi: oxirgi javob va uning tugmalari
            // maydon ostida qolmaydi. Tepada — yumshoq so'nish (kartalar
            // sarlavha chizig'ida keskin kesilmasin).
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: _thread(s)),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 18,
                    child: _TopFade(color: _nightAt(theme.colorScheme, media.size.height, top + 40)),
                  ),
                ],
              ),
            ),
            SizedBox(height: barBottom + _panel),
          ],
        ),
      );
    } else {
      content = KeyedSubtree(
        key: const ValueKey('landing'),
        child: LawyerAiLanding(
          orbKey: _orb,
          geometry: orb,
          scroll: _landingScroll,
          presence: _presence,
          ready: _ready,
          appear: appear,
          onAssembled: _assembled,
          contextBar: contextBar,
          prompts: prompts,
          onAsk: _ask,
          onTextTools: _openText,
          drafts: drafts!,
          onDraftsRetry: () => ref.invalidate(lawyerAiDraftsProvider(_draftsKey(s))),
          onOpenDrafts: _openDrafts,
          listBottom: listBottom,
          onRefresh: _refresh,
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.aiNightBackground,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: on,
          centerTitle: false,
          titleSpacing: chat && back ? 0 : NavigationToolbar.kMiddleSpacing,
          title: AnimatedSwitcher(
            duration: reduce ? Duration.zero : const Duration(milliseconds: 240),
            layoutBuilder: (current, previous) =>
                Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
            child: chat
                ? LawyerAiHeader(key: const ValueKey('chat'), typing: s.sending)
                : _PageTitle(key: const ValueKey('home'), text: l.lawyerAiPageTitle),
          ),
          actions: [
            if (!denied && s.turns.isNotEmpty)
              IconButton(
                tooltip: l.lawyerAiNewChat,
                icon: Icon(AppIcons.newChat, color: on),
                onPressed: _newChat,
              ),
            HelpAction(color: on),
            if (!denied)
              IconButton(
                tooltip: l.lawyerAiMenu,
                icon: Icon(AppIcons.moreVertical, color: on),
                onPressed: () => _menu(s),
              ),
          ],
        ),
        body: Stack(
          children: [
            const Positioned.fill(child: AiNightBackdrop()),
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: reduce ? Duration.zero : const Duration(milliseconds: 360),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
                child: content,
              ),
            ),
            if (!denied) ...[
              // Ro'yxat savol maydoni ostida yumshoq so'nadi.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: chat ? barBottom + _panel + 20 : listBottom + 24,
                child: AiNightBottomFade(shown: panelShown, duration: appear),
              ),
              // Savol maydoni — bo'sh suhbatda halqa yig'ilgach pastdan sekin chiqadi.
              Positioned(
                left: 16,
                right: 16,
                bottom: barBottom,
                child: LawyerAiMeasure(
                  onHeight: _onPanel,
                  child: AnimatedSlide(
                    offset: panelShown ? Offset.zero : const Offset(0, 1.8),
                    duration: reduce ? Duration.zero : const Duration(milliseconds: 820),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: panelShown ? 1 : 0,
                      duration: reduce ? Duration.zero : const Duration(milliseconds: 620),
                      curve: Curves.easeOut,
                      child: IgnorePointer(
                        ignoring: !panelShown,
                        child: LawyerAiBottomPanel(
                          controller: _input,
                          busy: s.sending,
                          shown: panelShown,
                          onSend: _ask,
                          onStop: () => _notifier.stop(),
                          onPrompts: follow ? () => _pickPrompt(prompts) : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// "⋮": "Qoralamalar" va "Matn bo'yicha tahlil" (pastki oyna).
  Future<void> _menu(LawyerAiState s) async {
    final l = AppLocalizations.of(context);
    final picked = await showSelectSheet<String>(
      context,
      title: l.lawyerAiTitle,
      options: [
        SelectOption(value: 'drafts', label: l.lawyerAiDrafts, icon: AppIcons.folder),
        SelectOption(value: 'text', label: l.lawyerAiTextTitle, icon: AppIcons.fileDoc),
      ],
    );
    if (!mounted) return;
    switch (picked) {
      case 'drafts':
        _openDrafts();
      case 'text':
        _openText();
    }
  }

  /// "Tayyor savollar" (suhbat davomida): tanlangani darhol yuboriladi.
  Future<void> _pickPrompt(List<LawyerAiPrompt> prompts) async {
    final l = AppLocalizations.of(context);
    final picked = await showSelectSheet<LawyerAiPrompt>(
      context,
      title: l.lawyerAiSuggest,
      options: [
        for (final p in prompts)
          SelectOption(value: p, label: LawyerAiLabels.prompt(l, p), icon: LawyerAiLabels.promptIcon(p)),
      ],
    );
    if (picked != null && mounted) _ask(LawyerAiLabels.prompt(l, picked));
  }

  /// Saqlangan qoralamalar — kontekst bog'langan bo'lsa, shu ish bo'yicha.
  void _openDrafts() {
    final ctx = _context;
    final attached = ref.read(lawyerAiProvider(ctx.key)).attached;
    LawyerAiDraftsScreen.open(context, entity: attached ? ctx.entity : null, label: ctx.title);
  }

  void _openText() => LawyerAiTextScreen.open(context);

  /// Javobni baholash oynasi (avvalgi baho bilan — o'zgartirish).
  Future<void> _rate(LawyerAiTurn t) async {
    final l = AppLocalizations.of(context);
    final notifier = _notifier;
    final sent = await showLawyerAiFeedbackSheet(context, initial: t.feedback, submit: (fb) => notifier.rate(t.id, fb));
    if (sent && mounted) showSnack(context, l.lawyerAiFeedbackSent);
  }

  void _newChat() {
    _notifier.newChat();
    _keys.clear();
  }

  /// Suhbat tasmasi: pastdan (eng yangisi pastda).
  Widget _thread(LawyerAiState s) {
    const padding = EdgeInsets.fromLTRB(16, 0, 16, 16);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        controller: _scroll,
        reverse: true,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: padding,
        child: ConstrainedBox(
          // Qisqa suhbat tepadan boshlanadi; uzuni pastdan (eng yangisi).
          constraints: BoxConstraints(minHeight: math.max(0, box.maxHeight - padding.vertical)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < s.turns.length; i++)
                KeyedSubtree(
                  key: _keyOf(s.turns[i].id),
                  child: Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 10 : 24),
                    child: _turn(s, s.turns[i]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _turn(LawyerAiState s, LawyerAiTurn t) {
    final reply = t.reply;
    final Widget part = switch (t.status) {
      LawyerAiTurnStatus.sending => LawyerAiThinking(since: t.startedAt),
      LawyerAiTurnStatus.done when reply != null => LawyerAiAnswerView(
        reply: reply,
        saves: t.saves,
        feedback: t.feedback,
        entityId: t.entity?.id ?? '',
        onSave: (a) =>
            _notifier.saveAction(t.id, a, fallbackTitle: AppLocalizations.of(context).lawyerAiActionUntitled),
        onDrafts: _openDrafts,
        onRate: () => _rate(t),
      ),
      _ => LawyerAiFailureView(
        failure: t.failure ?? const LawyerAiFailure(LawyerAiFailureKind.other),
        onRetry: s.sending ? null : () => _notifier.retry(t.id),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          key: ValueKey('q-${t.id}'),
          child: LawyerAiQuestionBubble(text: t.ask),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(key: ValueKey('a-${t.id}-${t.status.name}-${t.startedAt.microsecondsSinceEpoch}'), child: part),
      ],
    );
  }
}

/// Bo'sh suhbat sarlavhasi (mijoz AI sahifasidagi "Sun'iy intellekt" kabi):
/// tor ekranda va katta matnda bir qatorga sig'guncha kichrayadi ("…" yo'q).
class _PageTitle extends StatelessWidget {
  const _PageTitle({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(text, maxLines: 1),
    ),
  );
}

/// "Tungi" sahifa fonining [height] balandlikdagi sahifada [y] dagi rangi
/// ([AppColors.aiNight] — to'xtashlari teng oraliqda).
Color _nightAt(ColorScheme cs, double height, double y) {
  final colors = AppColors.aiNight(cs);
  if (height <= 0) return colors.first;
  final p = (y / height).clamp(0.0, 1.0) * (colors.length - 1);
  final i = p.floor().clamp(0, colors.length - 2);
  return Color.lerp(colors[i], colors[i + 1], p - i)!;
}

/// Suhbat tasmasining tepasidagi so'nish: sahifa fonidan shaffofga.
class _TopFade extends StatelessWidget {
  const _TopFade({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    ),
  );
}
