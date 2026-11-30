import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_header_scrim.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_orb_stage.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chats_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_guest_quota_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_locations.dart';
import 'package:tezkor_himoya_app/features/ai/ui/route_query.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_guest_banner.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_history_section.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_suggestion_grid.dart';

/// AI yordamchi bo'limi (2026-11-17, foydalanuvchi namunasi — zarralardan
/// yig'iladigan nurli halqa; faqat ko'k va oq; 2026-11-18 — mayda "qum"):
/// - butun sahifa "tungi" ko'k ([AppTheme.aiNight], [AppColors.aiNight]);
/// - kirilganda ekran bo'ylab paydo bo'lgan 12 000 mayda qum zarrasi ~3 s da
///   spiral bo'ylab halqaga oqib keladi ([AiParticleOrb]); halqa ichida
///   "TH AI / Qanday yordam bera olaman?" paydo bo'ladi;
/// - halqa ustiga bosilsa qum butun sahifaga sochiladi (yozuv so'nadi), so'ng
///   yana halqaga qaytadi; surish va "tortib yangilash" buzilmaydi (yangilash
///   belgisi qum ustida chiziladi);
/// - yig'ilib bo'lgach pastdan sekin savol maydoni chiqadi ([AiPromptBar] —
///   bosh sahifadagi maydonning yaxshilangani), ostida tayyor savollar va
///   "So'nggi suhbatlar";
/// - boshqa tabdan qaytilganda zarralar yana sochilib yig'iladi (chatdan
///   orqaga qaytilganda — yo'q, maydon joyida qoladi);
/// - sokin sahifa kadr so'ramaydi (2026-11-21 — telefon qizimasin): halqa
///   ~7 s tegilmasa dam oladi, savol maydonidagi nur 2 marta aylanib to'xtaydi;
/// - ro'yxat surilganda sarlavha ortiga kirgan kontent sahifa foni bilan
///   yopiladi ([AiHeaderScrim]).
///
/// - Mijoz: pastki menyudagi AI bo'limi (`Routes.ai`).
/// - Mehmon (`Routes.guestAi`, [guest] = true): tokensiz, qurilmadagi UUID
///   bilan; [AiLimits.guestQuestions] ta savoldan keyin kirish so'raladi
///   (savol maydoni va tayyor savollar o'chadi).
/// - `?q=<savol>` bilan ochilsa (bosh sahifadagi AI maydoni, `Routes.aiAsk`),
///   savol yangi chatda darhol yuboriladi.
class AiHomeScreen extends ConsumerStatefulWidget {
  const AiHomeScreen({super.key, this.guest = false});

  final bool guest;

  @override
  ConsumerState<AiHomeScreen> createState() => _AiHomeScreenState();
}

class _AiHomeScreenState extends ConsumerState<AiHomeScreen> {
  /// `?q=` bilan kelgan, savoli allaqachon yuborilgan manzil. Bo'lim
  /// (IndexedStack) tirik qoladi: boshqa tabdan qaytilganda yoki chatdan
  /// orqaga chiqilganda o'sha savol qayta yuborilmaydi.
  String? _askedFrom;

  final _orb = GlobalKey<AiParticleOrbState>();

  /// Ro'yxat — halqa (sahifa ustidagi qum qatlami) u bilan birga suriladi.
  final _scroll = ScrollController();

  /// Halqa qanchalik "bor": sochilganda halqa ichidagi yozuv so'nadi.
  final _presence = ValueNotifier<double>(1);

  /// Halqa yig'ildi — savol maydoni va qolgan bo'limlar ko'rinadi.
  bool _ready = false;

  /// Sahifa ekranda ko'rinadimi (tab almashganda va ustiga chat ochilganda o'zgaradi).
  ValueListenable<TickerModeData>? _shown;
  bool _wasShown = true;

  /// Oxirgi marta yashiringanda boshqa tabga o'tilganmi (ustiga chat ochilgan
  /// bo'lsa — false).
  bool _hiddenByTab = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = TickerMode.getValuesNotifier(context);
    if (identical(next, _shown)) return;
    _shown?.removeListener(_onShownChanged);
    _shown = next..addListener(_onShownChanged);
    _wasShown = next.value.enabled;
  }

  @override
  void dispose() {
    _shown?.removeListener(_onShownChanged);
    _scroll.dispose();
    _presence.dispose();
    super.dispose();
  }

  void _onShownChanged() {
    final shown = _shown?.value.enabled ?? true;
    if (!shown && _wasShown) {
      // Chat qobiq ustidagi (ildiz) navigatorda ochiladi: bo'lim
      // o'z navigatorida baribir "joriy" qoladi — shuning uchun ildizni ham
      // tekshiramiz (tab almashganda ildizda qaytadigan sahifa yo'q).
      final current = ModalRoute.of(context)?.isCurrent ?? true;
      _hiddenByTab = current && !(Navigator.maybeOf(context, rootNavigator: true)?.canPop() ?? false);
    }
    final back = shown && !_wasShown;
    _wasShown = shown;
    if (!back || !_hiddenByTab) return;
    // Bo'limga boshqa tabdan qaytildi: zarralar yana sochilib yig'iladi —
    // shu kadrning o'zida (eski halqa bir kadr ham ko'rinmasin).
    _orb.currentState?.replay();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _ready = false);
    });
  }

  void _assembled() {
    if (mounted && !_ready) setState(() => _ready = true);
  }

  void _open(String chatId, {String question = ''}) =>
      context.push(aiChatLocation(chatId, guest: widget.guest, question: question));

  void _newChat() => _open(AiLimits.draftChatId);

  /// Yangi chatda savol (bo'sh bo'lsa — savolsiz yangi chat).
  void _ask(String question) => _open(AiLimits.draftChatId, question: question);

  /// Manzildagi savolni bir marta yangi chatga uzatadi. Faqat manzil aynan
  /// shu ekranniki bo'lsa: `go_router` ota sahifaga ham to'liq manzilni
  /// beradi, `/c/ai/new?q=...` dagi `q` ni chat ekranining o'zi o'qiydi.
  void _askFromRoute() {
    final uri = routeUri(context);
    final q = uri?.queryParameters['q']?.trim() ?? '';
    final own = widget.guest ? Routes.guestAi : Routes.ai;
    if (uri == null || uri.path != own || q.isEmpty || uri.toString() == _askedFrom) return;
    _askedFrom = uri.toString();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open(AiLimits.draftChatId, question: q);
    });
  }

  Future<void> _refresh() async {
    final fresh = ref.refresh(aiChatsProvider(widget.guest).future);
    try {
      await fresh;
    } catch (_) {
      // Xato tarix bo'limida "Qayta urinish" bilan ko'rsatiladi.
    }
  }

  @override
  Widget build(BuildContext context) {
    _askFromRoute();
    return Theme(
      data: AppTheme.aiNight(),
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final media = MediaQuery.of(context);
    final provider = aiChatsProvider(widget.guest);
    final locked = widget.guest && ref.watch(aiGuestQuotaProvider) >= AiLimits.guestQuestions;
    final ask = locked ? null : _ask;
    final reduce = reduceMotionOf(context);
    final appear = reduce ? Duration.zero : const Duration(milliseconds: 750);

    // Halqa maydoni: ekran balandligining ~46 %, halqa radiusi kenglikka qarab
    // (past ekranda — yotqizilgan telefon, kichik iPhone — maydonga sig'adi).
    final orb = AiOrbGeometry.of(media);
    final top = orb.top;

    // Klaviatura ochiq bo'lsa (qobiq sahifani allaqachon uning ustiga
    // ko'targan) — maydon pastga yopishadi; aks holda pastki menyu ustida.
    final keyboard = View.of(context).viewInsets.bottom > 0;
    final barBottom = (keyboard ? 0.0 : media.padding.bottom) + 12;
    final listBottom = barBottom + AiPromptBar.height + 24;

    Widget later(Widget child) => AnimatedOpacity(
      opacity: _ready ? 1 : 0,
      duration: appear,
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _ready ? Offset.zero : const Offset(0, 0.06),
        duration: appear,
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.aiNightBackground,
        extendBodyBehindAppBar: true,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: on,
          centerTitle: false,
          title: Text(l.aiTitle),
          actions: [
            if (!locked)
              IconButton(
                tooltip: l.aiNewChat,
                icon: Icon(AppIcons.newChat, color: on),
                onPressed: _newChat,
              ),
            if (widget.guest)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: TextButton(onPressed: () => context.go(Routes.login), child: Text(l.aiGuestLogin)),
              ),
          ],
        ),
        body: Stack(
          children: [
            const Positioned.fill(child: AiNightBackdrop()),
            // Qum halqasi ro'yxat ustidagi qatlamda (sochilganda zarralar
            // kartalar ustidan ham uchadi; savol maydoni va sarlavha ostida
            // qoladi), ro'yxat bilan birga suriladi. Ikkalasi "tortib
            // yangilash" ichida — uning belgisi qum ustida chiziladi.
            Positioned.fill(
              child: RefreshIndicator.adaptive(
                onRefresh: _refresh,
                edgeOffset: top,
                child: Stack(
                  children: [
                    ListView(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.only(top: top, bottom: listBottom),
                      children: [
                        // Qum halqasining o'zi — ro'yxat ustidagi qatlamda
                        // ([AiParticleOrb], pastroqda); bu yerda joyi va ichidagi salom.
                        AiOrbSlot(
                          geometry: orb,
                          presence: _presence,
                          ready: _ready,
                          appear: appear,
                          title: l.aiHeroTitle,
                          text: l.aiEmptyTitle,
                        ),
                        if (widget.guest) ...[
                          later(const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: AiGuestBanner())),
                          const SizedBox(height: 16),
                        ],
                        later(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: SectionHeader(title: l.aiSuggestionsTitle),
                              ),
                              AiSuggestionStrip(onAsk: ask),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        later(
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: AiHistorySection(
                              value: ref.watch(provider),
                              onRetry: () => ref.invalidate(provider),
                              onOpen: (c) => _open(c.id),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Bosish faqat halqa maydonida va ro'yxatga ham yetadi —
                    // surish buzilmaydi.
                    Positioned.fill(
                      child: AiParticleOrb(
                        key: _orb,
                        center: orb.center + Offset(0, top),
                        radius: orb.radius,
                        onAssembled: _assembled,
                        presence: _presence,
                        scroll: _scroll,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Surilganda sarlavha ostiga kirgan kontent (halqa, kartalar) yopiladi.
            Positioned.fill(
              child: AiHeaderScrim(scroll: _scroll, height: top, colors: AppColors.aiNight(cs)),
            ),
            // Ro'yxat savol maydoni ostida yumshoq so'nadi.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: listBottom + 24,
              child: AiNightBottomFade(shown: _ready, duration: appear),
            ),
            // Savol maydoni — halqa yig'ilgach pastdan sekin chiqadi.
            Positioned(
              left: 16,
              right: 16,
              bottom: barBottom,
              child: AnimatedSlide(
                offset: _ready ? Offset.zero : const Offset(0, 1.8),
                duration: reduce ? Duration.zero : const Duration(milliseconds: 820),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: _ready ? 1 : 0,
                  duration: reduce ? Duration.zero : const Duration(milliseconds: 620),
                  curve: Curves.easeOut,
                  child: IgnorePointer(
                    ignoring: !_ready,
                    child: AiPromptBar(onSubmit: ask, shown: _ready),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
