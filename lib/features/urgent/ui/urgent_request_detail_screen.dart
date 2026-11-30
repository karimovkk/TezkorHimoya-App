import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_attachment.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_actions_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_activity.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_request_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_cancel_sheet.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_capsule_summary.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_facts.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_history_steps.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_rating_panel.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_result_view.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_skeleton.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

/// So'rov sahifasi (`/c/urgent/requests/:id`, 2026-11-21, v3 — egasi tasdiqlagan
/// Buyurtma sahifasining o'zi). `/me` qatoridan quriladi (mijoz uchun `GET /{id}`
/// ishonchsiz, report urgent-9). Tepadan pastga:
///
/// 1. Xizmat nomi (katta, "…" yo'q) va "Yuborildi: …".
/// 2. Ish kartasi ([UrgentCaseCard]): ISH raqami (bosilsa nusxalanadi),
///    navbatchi advokat (guruhda "Advokatlar: Ism +N"; qidirilayotganda —
///    yo'q), 4 qadam va kartaning ichida holat qatori ([UrgentStatusHead]:
///    qidirilmoqda — egasi tasdiqlagan jonli lupa va kutish vaqti; jonli
///    qo'ng'iroq — "Qo'ng'iroq davom etmoqda" va o'tgan vaqt) hamda holatga
///    qarab BITTA amal: "Uchrashuvga kirish", "Chatni ochish", yakunlanganda —
///    och "Chatni ko'rish" (asosiy amal — pastdagi baholash). Qidirilayotganda
///    tugma yo'q — kutiladi.
/// 3. Kapsulalar: "Natija" (yakunlanganda ochiq), baholash paneli, "So'rov
///    tafsilotlari", "Jarayon tarixi" (yopiqda — oxirgi voqea), "Muammo
///    bormi?" (bekor qilish — lifecycle ruxsat bersa; pastki oynada tasdiq).
///
/// Holat sahifada bir marta (kartadagi qator va qadamlar). Pastga tortib
/// yangilanadi; socket hodisalarida ro'yxat bilan birga o'zi yangilanadi.
///
/// [focusRating] — ro'yxatdagi "Baholash · … qoldi"dan ochilgan ([rateRoute],
/// `?focus=rate`): sahifa baholash paneliga bir marta o'zi suriladi.
class UrgentRequestDetailScreen extends ConsumerStatefulWidget {
  const UrgentRequestDetailScreen({super.key, required this.requestId, this.focusRating});

  final String requestId;

  /// null — yo'ldagi `?focus=rate` dan (router uni alohida bermaydi).
  final bool? focusRating;

  /// So'rov sahifasi — baholash paneliga surilgan holda (Buyurtmalardagi
  /// `Routes.orderRate` kabi). `Routes` da hali yo'q: router fayllari boshqa
  /// ishda — u yerga ko'chiriladi.
  static String rateRoute(String id) => '${Routes.urgentRequest(id)}?focus=rate';

  @override
  ConsumerState<UrgentRequestDetailScreen> createState() => _UrgentRequestDetailScreenState();
}

class _UrgentRequestDetailScreenState extends ConsumerState<UrgentRequestDetailScreen> {
  /// Yo'ldagi `?focus=rate` (so'rov uchun bir marta o'qiladi; router bo'lmasa — false).
  bool? _routeFocus;

  /// Live Activity kuzatuvi (sahifadagi so'rov uchun).
  ProviderSubscription<AsyncValue<UrgentRequest>>? _live;

  @override
  void initState() {
    super.initState();
    _track();
  }

  /// Live Activity (iOS): ko'rsatilgan (va yangilangan) faol so'rov ekran
  /// qulfida kuzatiladi; kuzatilayotgani yakunlansa — yopiladi.
  void _track() {
    _live?.close();
    _live = ref.listenManual(urgentRequestProvider(widget.requestId), (_, next) {
      final r = next.value;
      if (r == null) return;
      final live = ref.read(urgentLiveActivityProvider.notifier);
      if (!r.isFinal || live.isTracked(r.id)) unawaited(live.track(r));
    }, fireImmediately: true);
  }

  @override
  void didUpdateWidget(UrgentRequestDetailScreen old) {
    super.didUpdateWidget(old);
    // GoRouter bir yo'l namunasidagi sahifani boshqa so'rov uchun qayta ishlatadi
    // (`go` bilan bir so'rovdan boshqasiga): kuzatuv va `?focus=rate` — yangi so'rovniki.
    if (old.requestId != widget.requestId) {
      _track();
      _routeFocus = null;
    }
  }

  bool _focusFromRoute() {
    try {
      return GoRouterState.of(context).uri.queryParameters['focus'] == 'rate';
    } on GoError {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(urgentRequestProvider(widget.requestId));
    final focus = widget.focusRating ?? (_routeFocus ??= _focusFromRoute());
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.urgentReqTitle)),
      body: AsyncView<UrgentRequest>(
        value: value,
        onRetry: () {
          ref.invalidate(urgentRequestRemoteProvider);
          ref.invalidate(myUrgentRequestsProvider);
        },
        loading: const UrgentSkeleton(kind: UrgentSkeletonKind.request),
        // Kalit — so'rov: boshqa so'rovga o'tilganda sahifa holati (fayl, surilish) yangidan.
        data: (request) => _RequestBody(key: ValueKey(request.id), request: request, focusRating: focus),
      ),
    );
  }
}

class _RequestBody extends ConsumerStatefulWidget {
  const _RequestBody({super.key, required this.request, this.focusRating = false});

  final UrgentRequest request;
  final bool focusRating;

  @override
  ConsumerState<_RequestBody> createState() => _RequestBodyState();
}

class _RequestBodyState extends ConsumerState<_RequestBody> {
  /// Baholash paneli (ro'yxatdagi "Baholash · … qoldi" shu yerga olib keladi).
  final _rateKey = GlobalKey();

  /// Baholash paneliga bir marta surildi ([UrgentRequestDetailScreen.focusRating]).
  bool _rateShown = false;

  /// Hozir ochilayotgan fayl (o'sha qatorda aylana).
  UrgentAttachment? _opening;

  UrgentRequest get _r => widget.request;

  /// Qo'ng'iroq sahifasi sarlavhasi: "tur · ish raqami".
  String _callTitle(AppLocalizations l) =>
      [UrgentLabels.kind(l, _r.serviceKind, _r.serviceTitle), _r.workId].where((s) => s.isNotEmpty).join(' · ');

  Future<void> _refresh() async {
    try {
      await ref.read(urgentRequestProvider(_r.id).notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _join() async {
    final l = AppLocalizations.of(context);
    // O'sha qo'ng'iroqda allaqachon (kichraytirilgan) — ekraniga qaytiladi.
    final calls = ref.read(activeCallProvider.notifier);
    if (_r.callId.isNotEmpty && ref.read(activeCallProvider)?.session.sessionId == _r.callId) {
      calls.showScreen();
      return;
    }
    try {
      final session = await ref.read(urgentActionsProvider(_r.id).notifier).joinMeeting(_r, title: _callTitle(l));
      if (session == null || !mounted) return;
      if (!session.canJoin) {
        showSnack(context, l.commonServerError);
        return;
      }
      // O'z express/YTH qo'ng'irog'i: navbatchi advokat javob bermasa ham
      // mijoz telefoni uni yopmaydi (backend boshqa advokatga o'tkazishi mumkin).
      await openCall(ref, _r.joinsAsCaller ? session.copyWith(autoEnd: false) : session);
      if (!mounted) return;
      // Uchrashuvdan keyin yozuv odatda o'zgaradi.
      unawaited(ref.read(myUrgentRequestsProvider.notifier).reload());
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _cancel() async {
    final l = AppLocalizations.of(context);
    final actions = ref.read(urgentActionsProvider(_r.id).notifier);
    final done = await showUrgentCancelSheet(
      context,
      submit: (reason) async => await actions.cancel(reason.isNotEmpty ? reason : l.urgentCancelDefaultReason) != null,
    );
    if (done == true && mounted) showSnack(context, l.urgentCancelledTitle);
  }

  /// Fayl Bearer bilan yuklanib ochiladi (backend domenida bo'lmasa — faqat https havola).
  Future<void> _open(UrgentAttachment a) async {
    final l = AppLocalizations.of(context);
    setState(() => _opening = a);
    try {
      final result = await ref.read(urgentActionsProvider(_r.id).notifier).openAttachment(a);
      if (result == UrgentFileResult.failed && mounted) showSnack(context, l.commonOpenFailed);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  /// Chatdan ("Ishni baholash") kelingan bo'lsa — unga qaytadi.
  void _openChat() => openRoute(context, Routes.clientChat(_r.secureChatRoomId));

  /// Ro'yxatdagi "Baholash"dan ochilgan sahifa baholash paneliga bir marta suriladi.
  void _focusRating() {
    if (!widget.focusRating || _rateShown) return;
    final target = _rateKey.currentContext;
    if (target == null) return;
    _rateShown = true;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.05,
        duration: motionDurationOf(context, const Duration(milliseconds: 450)),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// Ish kartasining pastki joyi: holat qatori ([UrgentStatusHead]; yakunlanganda
  /// — yo'q) va holatga qarab BITTA amal:
  ///
  /// - uchrashuvga kirish mumkin — "Uchrashuvga kirish" (belgi kanal bo'yicha:
  ///   shoshilinch/YTH — audio, `call_channel` kelmagan bo'lsa ham);
  /// - advokat qidirilmoqda — tugma yo'q (lupa va kutish vaqti — kutiladi);
  /// - advokat olgan, belgilangan, jarayonda — "Chatni ochish";
  /// - yakunlangan — och "Chatni ko'rish" (faqat o'qish; asosiy amal — pastdagi
  ///   baholash);
  /// - bekor qilingan / muddati o'tgan — advokat olgan bo'lsa och "Chatni
  ///   ko'rish" (yozishma va fayllar chatda qoladi).
  Widget? _footer(AppLocalizations l, UrgentActionsState actions) {
    final r = _r;
    final room = r.secureChatRoomId.isNotEmpty;
    Widget chat({bool readOnly = false}) => WideButton(
      label: readOnly ? l.ordersViewChat : l.urgentOpenChat,
      icon: readOnly ? AppIcons.chats : AppIcons.chat,
      kind: readOnly ? WideButtonKind.tonal : WideButtonKind.primary,
      onPressed: _openChat,
    );
    final List<Widget> buttons;
    if (r.canJoinMeeting) {
      buttons = [
        WideButton(
          label: l.urgentJoinMeeting,
          icon: UrgentGlyphs.channelOf(r) == UrgentChannels.audio ? AppIcons.callFill : AppIcons.videoFill,
          busy: actions.busy == UrgentBusy.join,
          onPressed: actions.idle ? _join : null,
        ),
      ];
    } else {
      buttons = switch (r.stage) {
        UrgentStage.active => [if (room) chat()],
        UrgentStage.completed => [if (room) chat(readOnly: true)],
        UrgentStage.cancelled => [if (room) chat(readOnly: true)],
      };
    }
    final line = UrgentStatusHead.viewOf(l, r) != null;
    if (!line && buttons.isEmpty) return null;
    return MotionSize(
      duration: const Duration(milliseconds: 260),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (line) UrgentStatusHead(request: r),
          for (var i = 0; i < buttons.length; i++) ...[
            if (line || i > 0) SizedBox(height: i == 0 ? 12 : 8),
            buttons[i],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = _r;
    final actions = ref.watch(urgentActionsProvider(r.id));
    final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final mine = r.clientUserId.isEmpty || r.clientUserId == me;
    final idle = actions.idle;
    // Baholash oynasi shu ekranda yopildi (baho, shikoyat yoki 409): halqa va sanoq to'xtaydi.
    final rateClosed = actions.rated || actions.ratingClosed || actions.complaint != null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusRating();
    });

    final sections = <(String, Widget, double)>[
      ('title', _Title(request: r), 14),
      (
        'case',
        UrgentCaseCard(request: r, detail: true, showTitle: false, rateClosed: rateClosed, footer: _footer(l, actions)),
        12,
      ),
      // Avval natija (qisqa: xulosa va fayllar), keyin baholash — mijoz natijani ko'rib baholaydi.
      if (UrgentResultView.shows(r))
        (
          'result',
          InfoCapsule(
            icon: AppIcons.documentDone,
            title: l.urgentResultTitle,
            initiallyOpen: r.status == 'completed',
            child: UrgentResultView(request: r, onOpen: _open, opening: _opening, enabled: idle),
          ),
          12,
        ),
      if (UrgentRatingPanel.shows(r, actions, mine: mine, now: UrgentCaseCard.now()))
        (
          'rating',
          KeyedSubtree(
            key: _rateKey,
            child: UrgentRatingPanel(request: r),
          ),
          12,
        ),
      (
        'details',
        // Qisqa qiymat ("Audio qo'ng'iroq · 30 daqiqa") sig'masa — ustma-ust, "·" siz.
        LayoutBuilder(
          builder: (context, c) => InfoCapsule(
            icon: AppIcons.document,
            title: l.urgentReqDetails,
            summary: urgentCapsuleSummary(context, UrgentFacts.summary(l, r), c.maxWidth),
            child: UrgentFacts(request: r, onOpen: _open, opening: _opening, enabled: idle),
          ),
        ),
        10,
      ),
      (
        'history',
        InfoCapsule(
          icon: AppIcons.history,
          title: l.urgentReqHistory,
          summary: UrgentHistorySteps.summary(l, r),
          child: UrgentHistorySteps(request: r, rateClosed: rateClosed),
        ),
        10,
      ),
      if (r.canCancel && !r.isFinal)
        (
          'problem',
          InfoCapsule(
            icon: AppIcons.helpCenter,
            title: l.ordersReviewProblemTitle,
            summary: l.urgentCancelRequest,
            child: _CancelPanel(onCancel: idle ? _cancel : null),
          ),
          10,
        ),
    ];

    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < sections.length; i++)
              KeyedSubtree(
                key: ValueKey(sections[i].$1),
                child: Padding(
                  padding: EdgeInsets.only(bottom: i == sections.length - 1 ? 0 : sections[i].$3),
                  // Bo'limlar ketma-ket yumshoq chiqadi (40 ms oraliq, ko'pi bilan 6 qadam).
                  child: FadeSlideIn(
                    delay: Duration(milliseconds: 40 * math.min(i, 6)),
                    child: sections[i].$2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Sahifa boshi: xizmat nomi (katta) va "Yuborildi: …" (Buyurtma sahifasidagi kabi).
class _Title extends StatelessWidget {
  const _Title({required this.request});

  final UrgentRequest request;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = request;
    final name = UrgentLabels.kind(l, r.serviceKind, r.serviceTitle);
    final sent = UrgentStatusHead.sentAt(r);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (name.isNotEmpty)
          Semantics(
            header: true,
            child: _TitleText(
              name,
              style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700, height: 1.25),
            ),
          ),
        if (sent != null) ...[
          if (name.isNotEmpty) const SizedBox(height: 4),
          Text(
            l.urgentReqSentAt(formatDateTime(sent)),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// Xizmat nomi: hech qachon "…" bilan kesilmaydi va so'z o'rtasidan
/// bo'linmaydi. Qatorlar teng bo'linadi — oxirgi qatorda bitta so'z qolmaydi
/// ("Ikkinchi fikr — advokatlar / guruhi" o'rniga "Ikkinchi fikr — / advokatlar
/// guruhi"; [BalancedTitle.layout]); chiziqchali uzun so'z sig'masa —
/// chiziqchadan bo'linadi ("Экспресс-" / "видеоконсультация";
/// [HyphenWrapText.breakHyphens]), butun nom kichrayib ketmaydi. Ekran
/// o'quvchi asl nomni o'qiydi.
class _TitleText extends StatelessWidget {
  const _TitleText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.hasBoundedWidth) return Text(text, style: base);
        final lines = HyphenWrapText.breakHyphens(
          text,
          base,
          scaler: scaler,
          direction: direction,
          maxWidth: c.maxWidth,
        );
        final fit = BalancedTitle.layout(
          text: lines,
          style: base,
          width: c.maxWidth,
          scaler: scaler,
          direction: direction,
          locale: locale,
        );
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: fit.width,
            child: Text(
              lines,
              semanticsLabel: text,
              style: base.copyWith(fontSize: (base.fontSize ?? 22) * fit.scale),
            ),
          ),
        );
      },
    );
  }
}

/// "Muammo bormi?" ichi: qisqa izoh va qizil chegarali "So'rovni bekor qilish"
/// (tasdiq — pastki oynada).
class _CancelPanel extends StatelessWidget {
  const _CancelPanel({required this.onCancel});

  /// null — boshqa amal bajarilmoqda.
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.urgentCancelHint,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35),
        ),
        const SizedBox(height: 12),
        WideButton(
          label: l.urgentCancelRequest,
          icon: AppIcons.close,
          kind: WideButtonKind.dangerOutline,
          onPressed: onCancel,
        ),
      ],
    );
  }
}
