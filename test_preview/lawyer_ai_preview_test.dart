// TH AI — advokat va yurist yordamchisi (2026-11-24: mijoz AI sahifasining
// "tungi" dizayni — qum halqasi, shisha savol maydoni, tayyor savollar,
// "So'nggi qoralamalar") va bosh sahifadagi AI maydoni:
//   flutter test test_preview/lawyer_ai_preview_test.dart
//   → build/previews/lawyer_ai_tab_*.png — pastki menyudagi tab (375 × 812,
//     xavfsiz hudud 44/34): bo'sh suhbat, qoralamalar bilan, javob, kutish,
//     xatolar, ru / kirill / en, 320 pt × 1,3, yopiq
//   → build/previews/lawyer_ai_ctx_*.png — ish sahifasi ustida (kontekst
//     bilan): bo'sh suhbat, javob, uzilgan kontekst, ish / hujjat / navbat,
//     oynalar ("⋮", saqlashni tasdiqlash, baholash, tayyor savollar),
//     "Qoralamalar", "Matn bo'yicha tahlil"
//   → build/previews/seller_ai_field_*.png — bosh sahifadagi AI maydoni
//   → "oldin / keyin": build/previews/lawyer_ai_before/ (2026-11-23 dagi
//     ko'rinish) — tool `hstack` bilan yonma-yon yig'iladi.
//
// Tarmoq yo'q: TH AI holati, suhbat va qoralamalar — soxta.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_ask_field.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_texts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_text_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_screen.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/home_sections_grid.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';

import '../test/features/lawyer_ai/lawyer_ai_fakes.dart';
import '../test/features/seller/home/seller_home_fixtures.dart';
import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

/// iPhone 11 Pro (375 × 812, xavfsiz hudud tepada 44, pastda 34).
const _phone = Size(375, 812);

/// Tayyor suhbat (soxta).
class _Preset extends LawyerAiController {
  _Preset(super.contextKey, this.preset);

  final LawyerAiState preset;

  @override
  LawyerAiState build() => preset;
}

class _TextPreset extends LawyerAiTextController {
  _TextPreset(this.preset);

  final LawyerAiTextState preset;

  @override
  LawyerAiTextState build() => preset;
}

final _now = DateTime.now();

LawyerAiTurn _answer() => LawyerAiTurn(
  id: 't1',
  ask: 'Ertangi sud majlisiga nimalarni tayyorlashim kerak?',
  status: LawyerAiTurnStatus.done,
  startedAt: _now,
  reply: LawyerAiReply.fromJson(
    {
      'answer':
          '## Ertangi majlis, ISH #ADV-J7Y7I\n'
          '**Muddat:** 22-noyabr, 10:00. Dalillarni majlisdan oldin taqdim eting.\n\n'
          '- Da\'vo arizasi nusxasi va ilovalar\n'
          '- Mijozning ishonchnomasi, amal qilish muddatini tekshiring\n\n'
          '1. Dalillar ro\'yxatini tuzing\n'
          '2. Guvohlar bilan bog\'laning',
      'navigation': {
        'route': '/portal/advocate/marketplace-orders/{id}',
        'params': {'id': 'o-1'},
        'title': 'ISH #ADV-J7Y7I',
      },
      'sources': [
        {'type': 'system_page', 'id': 'lawyer_dashboard', 'title': 'Yurist paneli'},
        {'type': 'law', 'title': 'Fuqarolik protsessual kodeksi, 159-modda'},
      ],
      'actions': [
        {
          'id': 'a1',
          'type': 'draft_client_reply',
          'title': 'Mijozga javob qoralamasi',
          'payload': {'content': 'Hurmatli mijoz, ertangi majlis uchun ishonchnoma va pasport nusxasini yuboring.'},
        },
      ],
    },
    requestId: 'r1',
    sessionId: 'ses',
  ),
);

LawyerAiState _chat() => LawyerAiState(sessionId: 'ses', turns: [_answer()]);

LawyerAiState _waiting() => LawyerAiState(
  sessionId: 'ses',
  turns: [
    LawyerAiTurn(
      id: 'w',
      ask: 'Shu hafta qaysi ishlarimning muddati tugaydi?',
      status: LawyerAiTurnStatus.sending,
      startedAt: _now.subtract(const Duration(seconds: 7)),
    ),
  ],
);

LawyerAiState _errors() => LawyerAiState(
  sessionId: 'ses',
  turns: [
    LawyerAiTurn(
      id: 'e1',
      ask: 'Mijozga javob yozib bering',
      status: LawyerAiTurnStatus.failed,
      startedAt: _now,
      failure: LawyerAiFailure.of(ApiError.network()),
    ),
    LawyerAiTurn(
      id: 'e2',
      ask: 'Ishlarimni ustuvorlik bo\'yicha tartiblang',
      status: LawyerAiTurnStatus.failed,
      startedAt: _now,
      failure: LawyerAiFailure.of(ApiError(502)),
    ),
    LawyerAiTurn(
      id: 'e3',
      ask: 'Yaqin muddatlarni ko\'rsating',
      status: LawyerAiTurnStatus.failed,
      startedAt: _now,
      failure: LawyerAiFailure.of(
        ApiError(
          402,
          data: const {
            'detail': {'monthly_limit': 100, 'used': 100},
          },
        ),
      ),
    ),
  ],
);

/// Saqlangan qoralamalar ("So'nggi qoralamalar" va "Qoralamalar" sahifasi).
List<LawyerAiArtifact> _drafts() => [
  LawyerAiArtifact.fromJson({
    'id': 'd1',
    'type': 'draft_client_reply',
    'title': 'Mijozga javob qoralamasi',
    'content':
        'Assalomu alaykum! Shartnoma loyihasi tayyor. Depozit miqdori va kommunal to\'lovlar bo\'yicha ikki '
        'savol bor. Javobingizdan so\'ng yakuniy variantni yuboraman. Imzolash uchun pasport nusxasi ham kerak '
        'bo\'ladi, uni chat orqali yuboring.',
    'created_at': _now.subtract(const Duration(hours: 2)).toUtc().toIso8601String(),
    'status': 'saved',
  }),
  LawyerAiArtifact.fromJson({
    'id': 'd2',
    'type': 'save_work_plan',
    'title': 'Ish rejasi',
    'content': '1. Depozit bandi\n2. Kommunal to\'lovlar\n3. Bekor qilish shartlari',
    'created_at': '2026-11-21T08:30:00Z',
  }),
  LawyerAiArtifact.fromJson({
    'id': 'd3',
    'type': 'save_timeline',
    'title': 'Voqealar xronologiyasi',
    'content': '1-mart: shartnoma. 5-aprel: to\'lov kechikdi.',
    'created_at': '2026-11-18T12:00:00Z',
  }),
];

/// iPhone 11 Pro xavfsiz hududi (notch 44, uy chizig'i 34).
void _insets(WidgetTester tester) {
  const insets = FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
}

/// Qum halqasi yig'ilsin va savol maydoni chiqsin (halqa soati kadrda ≤ 0,1 s yuradi).
Future<void> _assemble(WidgetTester tester, {double seconds = 4.4}) async {
  for (var t = 0.0; t < seconds; t += 0.1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pastki menyudagi tab: advokat qobig'idagidek (Bosh sahifa · Buyurtmalar · AI · Xizmatlarim · Profil).
class _TabHost extends StatelessWidget {
  const _TabHost();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: const LawyerAiScreen(),
      bottomNavigationBar: AppTabBar(
        currentIndex: 2,
        onTap: (_) {},
        items: [
          AppTabItem(label: l.shellCabinet, icon: AppIcons.homeNav, activeIcon: AppIcons.homeNavActive),
          AppTabItem(label: l.shellRequests, icon: AppIcons.ordersNav, activeIcon: AppIcons.ordersNavActive),
          AppTabItem(label: l.shellAiTab, icon: AppIcons.aiNav, activeIcon: AppIcons.aiNavActive),
          AppTabItem(label: l.sellerV3KitTabServices, icon: AppIcons.store, activeIcon: AppIcons.storeFill),
          AppTabItem(label: l.shellProfile, icon: AppIcons.profileNav, activeIcon: AppIcons.profileNavActive),
        ],
      ),
    );
  }
}

GoRouter _tabRouter() => GoRouter(
  initialLocation: '/s/ai',
  routes: [GoRoute(path: '/s/ai', builder: (_, _) => const _TabHost())],
);

List<Override> _aiOverrides({
  LawyerAiState? state,
  LawyerAiAccess? access,
  FakeLawyerAiRepository? repo,
  String lang = 'uz',
  LawyerAiTextState? text,
}) => [
  ...lawyerAiOverrides(
    repo: repo ?? (FakeLawyerAiRepository()..draftItems = _drafts()),
    access: access ?? const LawyerAiAccess(LawyerAiStatus.available),
    lang: lang == 'uz_Cyrl' || lang == 'uz_Latn' ? 'uz' : lang,
  ),
  if (state != null) lawyerAiProvider.overrideWith2((key) => _Preset(key, state)),
  if (text != null) lawyerAiTextProvider.overrideWith(() => _TextPreset(text)),
];

/// TH AI tab sifatida (ostida pastki menyu).
Future<void> _tab(
  WidgetTester tester,
  String name, {
  LawyerAiState? state,
  LawyerAiAccess? access,
  FakeLawyerAiRepository? repo,
  String lang = 'uz',
  Size size = _phone,
  double textScale = 1,
  Future<void> Function()? then,
}) async {
  _insets(tester);
  final router = _tabRouter();
  addTearDown(router.dispose);
  await savePreview(
    tester,
    'lawyer_ai_tab_$name',
    const SizedBox(),
    router: router,
    overrides: _aiOverrides(state: state, access: access, repo: repo, lang: lang),
    lang: lang,
    size: size,
    textScale: textScale,
    settle: const Duration(milliseconds: 400),
  );
  await _assemble(tester);
  await captureCurrent(tester, 'lawyer_ai_tab_$name', frames: 1);
  if (then != null) await then();
  expect(tester.takeException(), isNull, reason: name);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

// ── Ish konteksti (2026-11-23) ─────────────────────────────────────────

final _orderLink = lawyerAiAboutRoute(
  pageId: 'lawyer_work_detail',
  entityType: 'service_order',
  entityId: 'o-1',
  title: 'ISH-20261121-0042 · Ijara shartnomasi',
);

/// Ish sahifasi ustida ochilgan TH AI ("orqaga" ko'rinadi).
GoRouter _ctxRouter(String link) => GoRouter(
  initialLocation: link,
  routes: [
    GoRoute(
      path: '/s',
      builder: (_, _) => const Scaffold(),
      routes: [GoRoute(path: 'assistant', builder: (_, _) => const LawyerAiScreen())],
    ),
  ],
);

LawyerAiState _ctxChat({bool attached = true}) => LawyerAiState(
  sessionId: 'ses',
  attached: attached,
  turns: [
    LawyerAiTurn(
      id: 'c1',
      ask: 'Mijozga javob qoralamasini tuzing',
      status: LawyerAiTurnStatus.done,
      startedAt: _now,
      surface: LawyerAiSurface.workDetail,
      entity: const LawyerAiEntity(LawyerAiEntityType.serviceOrder, 'o-1'),
      feedback: const LawyerAiFeedback(rating: 5, useful: true),
      saves: const {'a1': LawyerAiSave(LawyerAiSaveState.saved)},
      reply: LawyerAiReply.fromJson(
        {
          'answer':
              'Mijoz shartnoma loyihasini kutmoqda. **Muddat:** ertaga 18:00 gacha.\n\n'
              '- Depozit bandini aniqlashtiring\n- Kommunal to\'lovlar kimda ekanini yozing',
          'actions': [
            {
              'action_id': 'a1',
              'type': 'draft_client_reply',
              'title': 'Mijozga javob qoralamasi',
              'payload': {
                'content':
                    'Assalomu alaykum! Shartnoma loyihasi tayyor. Depozit miqdori va kommunal to\'lovlar bo\'yicha '
                    'ikki savol bor. Javobingizdan so\'ng yakuniy variantni yuboraman.',
              },
            },
            {
              'action_id': 'a2',
              'type': 'save_work_plan',
              'title': 'Ish rejasi',
              'payload': {'content': '1. Depozit bandi\n2. Kommunal to\'lovlar\n3. Muddatidan oldin bekor qilish'},
            },
            {'action_id': 'a3', 'type': 'open_page', 'title': 'Ish sahifasini ochish'},
          ],
        },
        requestId: 'rc1',
        sessionId: 'ses',
      ),
    ),
  ],
);

Future<void> _ctx(
  WidgetTester tester,
  String name, {
  String link = '',
  LawyerAiState? state,
  String lang = 'uz',
  Size size = _phone,
  double textScale = 1,
  FakeLawyerAiRepository? repo,
  LawyerAiTextState? text,
  Future<void> Function()? then,
}) async {
  _insets(tester);
  final router = _ctxRouter(link.isEmpty ? _orderLink : link);
  addTearDown(router.dispose);
  await savePreview(
    tester,
    'lawyer_ai_ctx_$name',
    const SizedBox(),
    router: router,
    overrides: _aiOverrides(state: state, repo: repo, lang: lang, text: text),
    lang: lang,
    size: size,
    textScale: textScale,
    settle: const Duration(milliseconds: 400),
  );
  await _assemble(tester);
  await captureCurrent(tester, 'lawyer_ai_ctx_$name', frames: 1);
  if (then != null) await then();
  expect(tester.takeException(), isNull, reason: name);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Oyna va sahifa o'tishlari tugasin (bitta uzun kadr yetmaydi — holat
/// tinglovchilari keyingi kadrda qayta quradi).
Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Bosh sahifaning tepasi: sarlavha, AI maydoni (advokat/yurist yo'riqnomasi)
/// va "Bo'limlar" — maydon qanday turishini ko'rish uchun (tartibni
/// bosh sahifani yig'uvchi belgilaydi).
class _SellerHomeTop extends StatelessWidget {
  const _SellerHomeTop();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            const HomeTopBar(verified: true),
            const SizedBox(height: 18),
            AiAskField(
              hints: HintFit.variants(l.lawyerAiHints),
              openTooltip: l.lawyerAiOpen,
              onOpen: () {},
              onSubmit: (_) {},
            ),
            const SizedBox(height: 22 - SellerHomeHeader.inset),
            const SellerHomeSectionsGrid(),
          ],
        ),
      ),
    );
  }
}

List<Override> _homeOverrides() => [
  apiClientProvider.overrideWithValue(homeApi()),
  sessionProvider.overrideWith(() => HomeSession(homeSessionState())),
  pendingAnswerCountProvider.overrideWithValue(1),
  for (final o in basePreviewOverrides().skip(1)) o,
];

Future<void> _field(
  WidgetTester tester,
  String name, {
  String lang = 'uz',
  bool dark = false,
  Size size = const Size(393, 520),
  double textScale = 1,
  String typed = '',
}) async {
  await savePreview(
    tester,
    'seller_ai_field_$name',
    const _SellerHomeTop(),
    overrides: _homeOverrides(),
    lang: lang,
    dark: dark,
    size: size,
    textScale: textScale,
  );
  if (typed.isNotEmpty) {
    await tester.enterText(find.byType(TextField), typed);
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await captureCurrent(tester, 'seller_ai_field_$name');
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 4));
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  testWidgets('TH AI tab (pastki menyu bilan)', (tester) async {
    await _tab(tester, 'home');
    // Pastroq: "Matn bo'yicha tahlil" va "So'nggi qoralamalar".
    await _tab(
      tester,
      'home_scrolled',
      then: () async {
        await tester.drag(find.byType(ListView).first, const Offset(0, -420));
        await _frames(tester, 6);
        await captureCurrent(tester, 'lawyer_ai_tab_home_scrolled', frames: 1);
      },
    );
    await _tab(
      tester,
      'home_no_drafts',
      repo: FakeLawyerAiRepository(),
      then: () async {
        await tester.drag(find.byType(ListView).first, const Offset(0, -420));
        await _frames(tester, 6);
        await captureCurrent(tester, 'lawyer_ai_tab_home_no_drafts', frames: 1);
      },
    );
    await _tab(tester, 'answer', state: _chat());
    await _tab(tester, 'waiting', state: _waiting());
    await _tab(tester, 'errors', state: _errors());
    await _tab(tester, 'denied', access: LawyerAiAccess.denied);
    await _tab(tester, 'home_ru', lang: 'ru');
    await _tab(tester, 'home_cyrl', lang: 'uz_Cyrl');
    await _tab(tester, 'home_en', lang: 'en');
    await _tab(tester, 'home_320_x13', size: const Size(320, 568), textScale: 1.3);
    await _tab(tester, 'answer_320_x2', state: _chat(), size: const Size(320, 1700), textScale: 2);
  });

  testWidgets('TH AI ish konteksti (sahifa ustida)', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    // Buyurtma sahifasidan: kontekst kartasi va buyurtma savollari.
    await _ctx(tester, 'intro');
    await _ctx(tester, 'answer', state: _ctxChat());
    await _ctx(tester, 'answer_full', state: _ctxChat(), size: const Size(375, 1500));
    await _ctx(tester, 'detached', state: _ctxChat(attached: false));
    await _ctx(tester, 'answer_cyrl', state: _ctxChat(), lang: 'uz_Cyrl');
    await _ctx(tester, 'intro_ru', lang: 'ru');
    // Ish, hujjat so'rovi (chat bilan), navbat.
    await _ctx(
      tester,
      'case',
      link: lawyerAiAboutRoute(
        pageId: 'lawyer_case_detail',
        entityType: 'legal_case',
        entityId: 'c-1',
        title: 'CASE-2026-0412 · Mehnat nizosi, ishga tiklash',
      ),
    );
    await _ctx(
      tester,
      'document',
      link: lawyerAiAboutRoute(
        pageId: 'lawyer_document_request',
        entityType: 'secure_chat',
        entityId: 'room-d1',
        roomId: 'room-d1',
        title: 'DOC-20261114-0031 · Avtomobilni boshqarish uchun ishonchnoma',
      ),
    );
    await _ctx(
      tester,
      'queue',
      link: lawyerAiAboutRoute(pageId: 'lawyer_work_queue', context: {'label': 'Buyurtmalar'}),
    );

    // Oynalar: saqlashni tasdiqlash, baholash, "⋮", tayyor savollar.
    await _ctx(
      tester,
      'save_confirm',
      state: _ctxChat(),
      size: const Size(375, 1500),
      then: () async {
        await tester.tap(find.text(l.lawyerAiActionSave).first);
        await _frames(tester);
        await captureCurrent(tester, 'lawyer_ai_ctx_save_confirm');
      },
    );
    await _ctx(
      tester,
      'rating',
      state: _ctxChat(),
      size: const Size(375, 1500),
      then: () async {
        await tester.tap(find.text(l.lawyerAiRated(5)));
        await _frames(tester);
        await captureCurrent(tester, 'lawyer_ai_ctx_rating');
      },
    );
    await _ctx(
      tester,
      'menu',
      then: () async {
        await tester.tap(find.byIcon(AppIcons.moreVertical));
        await _frames(tester);
        await captureCurrent(tester, 'lawyer_ai_ctx_menu');
      },
    );
    await _ctx(
      tester,
      'prompts',
      state: _ctxChat(),
      then: () async {
        await tester.tap(find.text(l.lawyerAiSuggest));
        await _frames(tester);
        await captureCurrent(tester, 'lawyer_ai_ctx_prompts');
      },
    );

    // "Qoralamalar" (oddiy sahifa — TH AI ustida).
    await _ctx(
      tester,
      'drafts',
      then: () async {
        await tester.tap(find.byIcon(AppIcons.moreVertical));
        await _frames(tester);
        await tester.tap(find.text(l.lawyerAiDrafts).last);
        await _frames(tester);
        await captureCurrent(tester, 'lawyer_ai_ctx_drafts');
      },
    );

    // "Matn bo'yicha tahlil": bo'sh va javob bilan.
    for (final (name, text) in [
      ('text', const LawyerAiTextState()),
      (
        'text_answer',
        const LawyerAiTextState(
          tool: LawyerAiTextTool.chronology,
          answer:
              '## Voqealar xronologiyasi\n'
              '1. **2026-yil 1-mart**: ijara shartnomasi tuzildi.\n'
              '2. **5-aprel**: birinchi to\'lov kechiktirildi.\n'
              '3. **20-may**: ijarachiga ogohlantirish xati yuborildi.',
        ),
      ),
    ]) {
      await _ctx(
        tester,
        name,
        text: text,
        size: const Size(375, 1300),
        then: () async {
          await tester.tap(find.byIcon(AppIcons.moreVertical));
          await _frames(tester);
          await tester.tap(find.text(l.lawyerAiTextTitle).last);
          await _frames(tester);
          if (name == 'text_answer') {
            await tester.enterText(find.byType(TextField), '2026-yil 1-martda ijara shartnomasi tuzildi...');
            await _frames(tester, 3);
            FocusManager.instance.primaryFocus?.unfocus();
          }
          await captureCurrent(tester, 'lawyer_ai_ctx_$name');
        },
      );
    }
  });

  testWidgets('bosh sahifadagi AI maydoni', (tester) async {
    await _field(tester, '393');
    await _field(tester, '320', size: const Size(320, 520));
    await _field(tester, '430', size: const Size(430, 560));
    await _field(tester, 'typed', typed: 'Ertangi majlisga nima tayyorlay?');
    await _field(tester, 'dark', dark: true);
    await _field(tester, 'ru', lang: 'ru');
    await _field(tester, 'cyrl', lang: 'uz_Cyrl');
    await _field(tester, '320_x13', size: const Size(320, 620), textScale: 1.3);
  });
}
