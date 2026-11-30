import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart' show transcriptOwnerProvider;
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_state.dart';
import 'package:tezkor_himoya_app/core/widgets/voice_text/voice_text_panel.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'fake_voice_engine.dart';
import 'voice_media.dart';

// "Matnga o'girish" paneli: ko'rinish qoidalari, til oynasi (o'zbekcha —
// "Tez orada"), hamma holat, nusxa (kontaktlar •••), yashirish, uzun matn,
// past ishonch, xatolar va amallar, ≥ 48 pt, ekran o'quvchi; 320–430 pt ×
// uz/uz_Cyrl/ru/en × matn ×1/1,3/2 — haqiqiy shriftlar, pufakcha ichida
// (IntrinsicWidth), o'z (ko'k) va kelgan (oq) pufakda.

const _key = 'room-1/m1';

class _FixedJob extends VoiceTextJob {
  _FixedJob(super.key, this.fixed);

  final VoiceTextState fixed;

  @override
  VoiceTextState build() => fixed;
}

/// Chat pufakchasi kabi: eni ekranning 78 % (≤ 440), `IntrinsicWidth`, tepada ovozli xabar kartasi o'rni.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.onBrand, required this.child});

  final bool onBrand;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: BoxConstraints(maxWidth: math.min(MediaQuery.sizeOf(context).width * 0.78, 440)),
      padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
      decoration: BoxDecoration(
        color: onBrand ? cs.primary : (dark ? cs.surfaceContainerHigh : cs.surface),
        borderRadius: BorderRadius.circular(18),
      ),
      child: IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [const SizedBox(width: 170, height: 56), const SizedBox(height: 4), child],
        ),
      ),
    );
  }
}

Locale _locale(String lang) {
  final parts = lang.split('_');
  return parts.length > 1 ? Locale.fromSubtags(languageCode: parts.first, scriptCode: parts[1]) : Locale(parts.first);
}

Future<DownloadedFile> _webm() async => DownloadedFile(bytes: fixture('ru.webm'), fileName: 'voice-1.webm');

class _Setup {
  _Setup({FakeVoiceEngine? engine}) : store = MemoryVoiceTempStore() {
    this.engine = engine ?? FakeVoiceEngine();
    this.engine.readFile = store.read;
  }

  final MemoryVoiceTempStore store;
  late final FakeVoiceEngine engine;
  late ProviderContainer container;

  Future<void> pump(
    WidgetTester tester, {
    VoiceTextState? fixed,
    bool onBrand = false,
    double width = 393,
    String lang = 'uz',
    double scale = 1,
    bool dark = false,
    Future<DownloadedFile> Function()? load,
    VoiceTextServer? server,
    DateTime Function()? clock,
  }) async {
    tester.view.physicalSize = Size(width * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final locale = _locale(lang);
    if (locale.scriptCode != null) {
      await initializeDateFormatting();
      Intl.defaultLocale = locale.toString();
    } else {
      Intl.defaultLocale = null;
    }
    addTearDown(() => Intl.defaultLocale = null);
    await tester.pumpWidget(
      ProviderScope(
        // Har chaqiruvda yangi konteyner (soxta holatlar almashsin).
        key: UniqueKey(),
        retry: (_, _) => null,
        overrides: [
          voiceTextEngineProvider.overrideWithValue(engine),
          voiceTextOwnerProvider.overrideWithValue('me'),
          // Saqlangan ishlar yo'q (sessiya va xotira kerak emas).
          transcriptOwnerProvider.overrideWithValue(null),
          voiceTextTempStoreProvider.overrideWithValue(store),
          voiceTextRemuxProvider.overrideWithValue((b) async => remuxOpusToCaf(b)),
          if (fixed != null) voiceTextJobProvider.overrideWith2((k) => _FixedJob(k, fixed)),
          if (clock != null) voiceTextClockProvider.overrideWithValue(clock),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
            child: c!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: onBrand ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: _Bubble(
                  onBrand: onBrand,
                  child: VoiceTextPanel(cacheKey: _key, load: load ?? _webm, onBrand: onBrand, server: server),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    container = ProviderScope.containerOf(tester.element(find.byType(VoiceTextPanel)));
    await frames(tester);
  }

  /// Soxta dvigatel (0 ms taymerlar) va xotiradagi fayllar ishlasin.
  Future<void> frames(WidgetTester tester, [int n = 12]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  VoiceTextState get state => container.read(voiceTextJobProvider(_key));
}

AppLocalizations _l(String lang) => lookupAppLocalizations(_locale(lang));

/// Hech bir matn kesilmagan va so'z o'rtasidan bo'linmagan, hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where, {bool allowCollapsed = false}) {
  expect(tester.takeException(), isNull, reason: '$where: layout error');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    if (!(allowCollapsed && p.maxLines == VoiceTextPanel.collapsedLines)) {
      expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    }
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

const _ruText = 'Здравствуйте мне нужна помощь с договором аренды арендодатель уже два месяца не возвращает залог';

final _t0 = DateTime(2026, 11, 23, 12);

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('nothing is drawn when the engine is not supported or the phone has no engine', (tester) async {
    final off = _Setup(engine: FakeVoiceEngine(supported: false));
    await off.pump(tester);
    expect(find.text("Matnga o'girish"), findsNothing);
    expect(off.engine.capsReads, 0);
    final none = _Setup(engine: FakeVoiceEngine(caps: VoiceTextCaps.none));
    await none.pump(tester);
    expect(find.text("Matnga o'girish"), findsNothing, reason: 'iOS below 26: engine none');
  });

  testWidgets('idle → language sheet (Uzbek "coming soon", disabled) → Russian → transcript', (tester) async {
    final s = _Setup();
    await s.pump(tester);
    expect(find.text("Matnga o'girish"), findsOneWidget);
    await tester.tap(find.text("Matnga o'girish"));
    await s.frames(tester);
    expect(find.text('Ovozli xabar qaysi tilda?'), findsOneWidget);
    expect(find.text("O'zbekcha"), findsOneWidget);
    expect(find.text('Tez orada'), findsOneWidget);
    expect(find.text('Bir marta yuklab olinadi'), findsOneWidget, reason: 'English needs a one-time download');
    // O'zbekcha bosilmaydi.
    await tester.tap(find.text("O'zbekcha"));
    await s.frames(tester);
    expect(find.text('Ovozli xabar qaysi tilda?'), findsOneWidget);
    expect(s.engine.calls, isEmpty);
    await tester.tap(find.text('Ruscha'));
    await s.frames(tester, 30);
    expect(find.text('Ovozli xabar qaysi tilda?'), findsNothing);
    expect(s.state, isA<VoiceTextDone>());
    expect(find.text('Здравствуйте мне нужна помощь с договором аренды'), findsOneWidget);
    expect(find.textContaining("Telefonda o'girildi"), findsOneWidget);
    expect(find.text('Ruscha'), findsOneWidget, reason: 'the language chip');
    expect(s.engine.calls.single.lang, VoiceLang.ru);
    expect(s.engine.calls.single.bytes, fixture('ru_from_webm.caf'));
    expect(s.store.files, isEmpty, reason: 'temp file deleted');
    expect(s.container.read(voiceTextLangMemoryProvider).preferred('room-1'), VoiceLang.ru);
    // Keyingi safar: tanlangan til belgilangan.
    await tester.tap(find.text('Ruscha'));
    await s.frames(tester);
    expect(tester.getSemantics(find.text('Ruscha').last), isSemantics(isSelected: true));
  });

  testWidgets('copy writes the masked text and shows a snack', (tester) async {
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clip = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    const raw = "Menga +998 90 123 45 67 raqamiga qo'ng'iroq qiling yoki test@mail.uz ga yozing";
    final s = _Setup();
    await s.pump(
      tester,
      fixed: const VoiceTextDone(VoiceTextResult(text: raw, lang: VoiceLang.ru, confidence: 0.9)),
    );
    expect(find.textContaining('123 45 67'), findsNothing, reason: 'contacts are masked on screen');
    await tester.tap(find.byTooltip('Nusxa olish'));
    await s.frames(tester);
    expect(clip, maskContacts(raw));
    expect(clip, isNot(contains('123 45 67')));
    expect(clip, contains('•••'));
    expect(find.text('Matndan nusxa olindi'), findsOneWidget);
  });

  testWidgets('hide → "show text" → shown again (remembered)', (tester) async {
    final s = _Setup();
    await s.pump(tester);
    s.container
        .read(voiceTextResultsProvider.notifier)
        .put(_key, const VoiceTextResult(text: _ruText, lang: VoiceLang.ru));
    s.container.invalidate(voiceTextJobProvider(_key));
    await s.frames(tester);
    expect(find.text(_ruText), findsOneWidget);
    await tester.tap(find.byTooltip('Matnni yashirish'));
    await s.frames(tester);
    expect(find.text(_ruText), findsNothing);
    expect(find.text("Matnni ko'rsatish"), findsOneWidget);
    expect(s.container.read(voiceTextResultsProvider)[_key]!.hidden, isTrue);
    await tester.tap(find.text("Matnni ko'rsatish"));
    await s.frames(tester);
    expect(find.text(_ruText), findsOneWidget);
  });

  testWidgets('a long transcript collapses to 12 lines with "Ko\'proq"', (tester) async {
    final long = List.filled(14, 'Hello, I need help with the rental agreement and the deposit.').join(' ');
    final s = _Setup();
    await s.pump(
      tester,
      width: 320,
      fixed: VoiceTextDone(VoiceTextResult(text: long, lang: VoiceLang.en)),
    );
    final p = tester.renderObject<RenderParagraph>(find.text(long));
    expect(p.didExceedMaxLines, isTrue);
    expect(find.text("Ko'proq"), findsOneWidget);
    await tester.tap(find.text("Ko'proq"));
    await s.frames(tester);
    expect(tester.renderObject<RenderParagraph>(find.text(long)).didExceedMaxLines, isFalse);
    expect(find.text("Ko'proq"), findsNothing);
    _expectWhole(tester, 'expanded');
  });

  testWidgets('low confidence: the hint and "change language" open the sheet', (tester) async {
    final s = _Setup();
    await s.pump(
      tester,
      fixed: const VoiceTextDone(
        VoiceTextResult(text: 'Ассалам алейкум Минга я рахат', lang: VoiceLang.ru, confidence: 0.24),
      ),
    );
    expect(find.text("Matn noaniq chiqdi. Til to'g'ri tanlanganmi?"), findsOneWidget);
    await tester.tap(find.text('Tilni almashtirish'));
    await s.frames(tester);
    expect(find.text('Ovozli xabar qaysi tilda?'), findsOneWidget);
    // Ishonch yaxshi bo'lsa — izoh yo'q.
    await s.pump(
      tester,
      fixed: const VoiceTextDone(VoiceTextResult(text: 'ok', lang: VoiceLang.ru, confidence: 0.86)),
    );
    expect(find.text("Matn noaniq chiqdi. Til to'g'ri tanlanganmi?"), findsNothing);
  });

  testWidgets('every failure: its message and actions; no dialogs', (tester) async {
    final l = _l('uz');
    final cases = <VoiceTextFailed, (String, List<String>)>{
      const VoiceTextFailed(VoiceTextFailure.unsupportedLanguage, VoiceLang.uz): (
        l.voiceTextErrUzbek,
        [l.voiceTextChangeLang],
      ),
      const VoiceTextFailed(VoiceTextFailure.unsupportedLanguage, VoiceLang.ru): (
        l.voiceTextErrLang,
        [l.voiceTextChangeLang],
      ),
      const VoiceTextFailed(VoiceTextFailure.needsSetup, VoiceLang.ru): (
        l.voiceTextErrSetup(l.voiceTextLangRu),
        [l.voiceTextOpenSettings, l.voiceTextChangeLang],
      ),
      const VoiceTextFailed(VoiceTextFailure.modelDownload, VoiceLang.en): (
        l.voiceTextErrModelOffline,
        [l.commonRetry],
      ),
      const VoiceTextFailed(VoiceTextFailure.format, VoiceLang.ru): (l.voiceTextErrFormat, []),
      const VoiceTextFailed(VoiceTextFailure.empty, VoiceLang.ru): (l.voiceTextErrEmpty, [l.voiceTextChangeLang]),
      const VoiceTextFailed(VoiceTextFailure.tooLong, VoiceLang.ru): (l.voiceTextErrTooLong(15), []),
      const VoiceTextFailed(VoiceTextFailure.permission, VoiceLang.ru): (
        l.voiceTextErrPermission,
        [l.voiceTextOpenSettings],
      ),
      const VoiceTextFailed(VoiceTextFailure.dictationOff, VoiceLang.ru): (
        l.voiceTextErrDictationOff,
        [l.voiceTextOpenSettings],
      ),
      const VoiceTextFailed(VoiceTextFailure.busy, VoiceLang.ru): (l.voiceTextErrBusy, [l.commonRetry]),
      const VoiceTextFailed(VoiceTextFailure.failed, VoiceLang.ru): (l.voiceTextErrFailed, [l.commonRetry]),
      const VoiceTextFailed(VoiceTextFailure.unavailable, VoiceLang.ru): (l.voiceTextErrFailed, [l.commonRetry]),
      VoiceTextFailed(VoiceTextFailure.download, VoiceLang.ru, error: ApiError.network()): (
        l.commonOffline,
        [l.commonRetry],
      ),
      // Tezkor Himoya'dagi o'zbekcha o'girish (MOBILE §7.6).
      const VoiceTextFailed(VoiceTextFailure.notParticipant, VoiceLang.uz): (l.voiceTextErrNotParticipant, []),
      VoiceTextFailed(VoiceTextFailure.rateLimited, VoiceLang.uz, retryAt: _t0.add(const Duration(seconds: 42))): (
        l.voiceTextErrRateLimited,
        [],
      ),
      const VoiceTextFailed(VoiceTextFailure.sttUnavailable, VoiceLang.uz): (
        l.voiceTextErrSttUnavailable,
        [l.commonRetry],
      ),
    };
    final all = {l.voiceTextChangeLang, l.voiceTextOpenSettings, l.commonRetry};
    for (final MapEntry(key: state, value: (message, actions)) in cases.entries) {
      final s = _Setup();
      await s.pump(tester, fixed: state, clock: () => _t0);
      final why = '${state.failure.code}/${state.lang.code}';
      expect(find.text(message), findsOneWidget, reason: why);
      for (final a in all) {
        expect(find.text(a), actions.contains(a) ? findsOneWidget : findsNothing, reason: '$why: $a');
      }
      expect(find.byTooltip(l.commonClose), findsOneWidget, reason: '$why: can be dismissed');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining(RegExp('server|сервер', caseSensitive: false)), findsNothing);
    }
  });

  testWidgets('"Open Settings" calls the engine; retry runs again; × returns to idle', (tester) async {
    var fail = true;
    final s = _Setup(
      engine: FakeVoiceEngine(script: (_) => FakeVoiceScript(failure: fail ? VoiceTextFailure.modelDownload : null)),
    );
    await s.pump(tester);
    await tester.tap(find.text("Matnga o'girish"));
    await s.frames(tester);
    await tester.tap(find.text('Inglizcha'));
    await s.frames(tester, 30);
    expect(find.text('Til modelini yuklab olish uchun bir marta internet kerak.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Qayta urinish'));
    await s.frames(tester, 30);
    expect(s.engine.calls.map((c) => c.lang), [VoiceLang.en, VoiceLang.en]);
    expect(s.state, isA<VoiceTextDone>());

    final setup = _Setup();
    await setup.pump(tester, fixed: const VoiceTextFailed(VoiceTextFailure.permission, VoiceLang.ru));
    await tester.tap(find.text('Sozlamalarni ochish'));
    await setup.frames(tester);
    expect(setup.engine.settingsOpened, 1);

    final dismiss = _Setup(
      engine: FakeVoiceEngine(script: (_) => const FakeVoiceScript(failure: VoiceTextFailure.format)),
    );
    await dismiss.pump(tester);
    await tester.tap(find.text("Matnga o'girish"));
    await dismiss.frames(tester);
    await tester.tap(find.text('Ruscha'));
    await dismiss.frames(tester, 30);
    expect(find.text("Bu ovozli xabar formatini o'qib bo'lmadi."), findsOneWidget);
    await tester.tap(find.byTooltip('Yopish'));
    await dismiss.frames(tester);
    expect(find.text("Matnga o'girish"), findsOneWidget);
  });

  testWidgets('cancel while transcribing → native cancel, back to idle; progress and partial text are shown', (
    tester,
  ) async {
    final s = _Setup(
      engine: FakeVoiceEngine(
        script: (_) => const FakeVoiceScript(
          hold: true,
          events: [VoiceTextProgress(VoiceTextPhase.audio, 0.35), VoiceTextPartial('Здравствуйте мне нужна помощь')],
        ),
      ),
    );
    await s.pump(tester);
    await tester.tap(find.text("Matnga o'girish"));
    await s.frames(tester);
    await tester.tap(find.text('Ruscha'));
    await s.frames(tester, 20);
    expect(find.text("Matnga o'girilmoqda…"), findsOneWidget);
    expect(find.text('35%'), findsOneWidget);
    expect(find.text('Здравствуйте мне нужна помощь'), findsOneWidget);
    await tester.tap(find.byTooltip('Bekor qilish'));
    await s.frames(tester);
    expect(s.engine.cancelled, [s.engine.calls.single.id]);
    expect(find.text("Matnga o'girish"), findsOneWidget);
    expect(s.store.files, isEmpty);
  });

  testWidgets('a download error shows the offline text and retries the download', (tester) async {
    var offline = true;
    var loads = 0;
    final s = _Setup();
    await s.pump(
      tester,
      load: () async {
        loads++;
        if (offline) throw ApiError.network();
        return _webm();
      },
    );
    await tester.tap(find.text("Matnga o'girish"));
    await s.frames(tester);
    await tester.tap(find.text('Ruscha'));
    await s.frames(tester, 20);
    expect(find.text(_l('uz').commonOffline), findsOneWidget);
    offline = false;
    await tester.tap(find.text('Qayta urinish'));
    await s.frames(tester, 30);
    expect(loads, 2);
    expect(s.state, isA<VoiceTextDone>());
  });

  testWidgets('targets ≥ 48 pt and the transcript reads as "Transcribed on this phone: …"', (tester) async {
    final handle = tester.ensureSemantics();
    final s = _Setup();
    await s.pump(
      tester,
      fixed: const VoiceTextDone(VoiceTextResult(text: _ruText, lang: VoiceLang.ru, confidence: 0.24)),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(find.bySemanticsLabel("Telefonda o'girildi: $_ruText"), findsOneWidget);
    await s.pump(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('colours: brand blue on a white bubble, white on an own (blue) bubble, dark theme', (tester) async {
    final s = _Setup();
    await s.pump(tester);
    var cs = Theme.of(tester.element(find.byType(VoiceTextPanel))).colorScheme;
    expect(tester.widget<Text>(find.text("Matnga o'girish")).style?.color, cs.primary);
    await s.pump(tester, onBrand: true);
    cs = Theme.of(tester.element(find.byType(VoiceTextPanel))).colorScheme;
    expect(tester.widget<Text>(find.text("Matnga o'girish")).style?.color, cs.onPrimary);
    await s.pump(tester, onBrand: true, fixed: const VoiceTextFailed(VoiceTextFailure.format, VoiceLang.ru));
    final icon = tester.widget<Icon>(find.byIcon(AppIcons.error));
    expect(icon.color, cs.onPrimary, reason: 'red is unreadable on blue');
    await s.pump(
      tester,
      dark: true,
      fixed: const VoiceTextDone(VoiceTextResult(text: _ruText, lang: VoiceLang.ru)),
    );
    cs = Theme.of(tester.element(find.byType(VoiceTextPanel))).colorScheme;
    expect(tester.widget<Text>(find.text(_ruText)).style?.color, cs.onSurface);
    _expectWhole(tester, 'dark');
  });

  group('layout: 320–430 pt × uz/uz_Cyrl/ru/en × text ×1/1.3/2, own and incoming bubbles', () {
    String sample(String lang) => switch (lang) {
      'ru' => _ruText,
      'en' => 'Hello, I need help with the rental agreement. My landlord has not returned the deposit.',
      'uz_Cyrl' => UzTranslit.latToCyr("Assalomu alaykum, ijara shartnomasi bo'yicha yordam kerak"),
      _ => "Assalomu alaykum, ijara shartnomasi bo'yicha yordam kerak",
    };
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      testWidgets(lang, (tester) async {
        final states = <String, VoiceTextState>{
          'idle': const VoiceTextIdle(),
          'queued': const VoiceTextQueued(VoiceLang.ru),
          'fetching': const VoiceTextFetching(VoiceLang.ru),
          'model': const VoiceTextModel(VoiceLang.en, 0.42),
          'model?': const VoiceTextModel(VoiceLang.ru, null),
          'running': VoiceTextRunning(VoiceLang.ru, partial: sample(lang), fraction: 0.35),
          'done': VoiceTextDone(VoiceTextResult(text: sample(lang), lang: VoiceLang.ru, confidence: 0.3)),
          'hidden': VoiceTextDone(VoiceTextResult(text: sample(lang), lang: VoiceLang.ru, hidden: true)),
          'setup': const VoiceTextFailed(VoiceTextFailure.needsSetup, VoiceLang.ru),
          'dictation': const VoiceTextFailed(VoiceTextFailure.dictationOff, VoiceLang.ru),
          'offline': VoiceTextFailed(VoiceTextFailure.download, VoiceLang.ru, error: ApiError.network()),
          'uzbek': const VoiceTextFailed(VoiceTextFailure.unsupportedLanguage, VoiceLang.uz),
          'server-done': VoiceTextDone(
            VoiceTextResult(text: sample(lang), lang: VoiceLang.uz, source: VoiceTextSource.server),
          ),
          'server-running': const VoiceTextRunning(VoiceLang.uz),
          'not-participant': const VoiceTextFailed(VoiceTextFailure.notParticipant, VoiceLang.uz),
          'rate-limited': VoiceTextFailed(
            VoiceTextFailure.rateLimited,
            VoiceLang.uz,
            retryAt: _t0.add(const Duration(seconds: 42)),
          ),
          'stt-down': const VoiceTextFailed(VoiceTextFailure.sttUnavailable, VoiceLang.uz),
          'server-queued': const VoiceTextServerWait(VoiceLang.uz, queued: true),
          'server-processing': const VoiceTextServerWait(VoiceLang.uzCyrl),
          'server-segments': VoiceTextDone(
            VoiceTextResult(
              text: sample(lang),
              lang: VoiceLang.uzCyrl,
              source: VoiceTextSource.server,
              segments: const [
                TranscriptSegment(start: 0, end: 4, text: 'Assalomu alaykum'),
                TranscriptSegment(start: 64, end: 70, text: 'Шартнома тайёр, эртага юбораман'),
              ],
            ),
          ),
          'server-busy': const VoiceTextFailed(VoiceTextFailure.sttBusy, VoiceLang.uz),
          'server-unreadable': const VoiceTextFailed(VoiceTextFailure.sttUnreadable, VoiceLang.ru),
          'server-too-long': const VoiceTextFailed(VoiceTextFailure.voiceTooLong, VoiceLang.uz),
          'server-not-found': const VoiceTextFailed(VoiceTextFailure.notFound, VoiceLang.uz),
          'server-lang': const VoiceTextFailed(VoiceTextFailure.langRejected, VoiceLang.ru),
        };
        var i = 0;
        for (final width in [320.0, 393.0, 430.0]) {
          for (final scale in [1.0, 1.3, 2.0]) {
            for (final MapEntry(key: name, value: state) in states.entries) {
              final onBrand = (i++).isOdd;
              final s = _Setup();
              await s.pump(
                tester,
                fixed: state,
                width: width,
                lang: lang,
                scale: scale,
                onBrand: onBrand,
                clock: () => _t0,
              );
              _expectWhole(tester, '$lang $width ×$scale $name ${onBrand ? 'own' : 'in'}');
            }
          }
        }
      });
    }

    testWidgets('the language sheet at 320 pt × 2 in every language', (tester) async {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        final s = _Setup(
          engine: FakeVoiceEngine(caps: fakeCaps(en: VoiceLangStatus.setup)),
        );
        await s.pump(tester, width: 320, lang: lang, scale: 2);
        await tester.tap(find.text(_l(lang).voiceTextAction));
        await s.frames(tester);
        expect(find.text(_l(lang).voiceTextLangTitle), findsOneWidget);
        expect(find.text(_l(lang).voiceTextLangSoon), findsOneWidget);
        expect(find.text(_l(lang).voiceTextLangSetup), findsOneWidget);
        _expectWhole(tester, 'sheet $lang');
        await tester.tapAt(const Offset(10, 10)); // yopish
        await s.frames(tester);
      }
    });

    testWidgets('the language sheet with Tezkor Himoya Uzbek at 320 pt × 2 (no engine: Android)', (tester) async {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        final s = _Setup(engine: FakeVoiceEngine(supported: false));
        await s.pump(tester, width: 320, lang: lang, scale: 2, server: _server((_) async => _ready('Matn')));
        await tester.tap(find.text(_l(lang).voiceTextAction));
        await s.frames(tester);
        expect(find.text(_l(lang).voiceTextLangLeadServer), findsOneWidget);
        expect(find.text(_l(lang).voiceTextLangSoon), findsNothing);
        expect(find.text(_l(lang).voiceTextLangUzLatin), findsOneWidget);
        expect(find.text(_l(lang).voiceTextLangUzCyrl), findsOneWidget);
        expect(find.text(_l(lang).voiceTextLangMissing), findsOneWidget, reason: 'faqat inglizcha');
        _expectWhole(tester, 'server sheet $lang');
        await tester.tapAt(const Offset(10, 10));
        await s.frames(tester);
      }
    });
  });

  group('Tezkor Himoya makes the text (backend STT 2026-11-23)', () {
    testWidgets('drawn without an engine when the server is given; Uzbek (both scripts) and Russian are ready', (
      tester,
    ) async {
      final none = _Setup(engine: FakeVoiceEngine(supported: false));
      await none.pump(tester);
      expect(find.text("Matnga o'girish"), findsNothing, reason: 'na dvigatel, na server');

      final calls = <VoiceLang>[];
      final s = _Setup(engine: FakeVoiceEngine(supported: false));
      await s.pump(
        tester,
        server: _server((lang) async {
          calls.add(lang);
          return _ready("Assalomu alaykum, menga ijara bo'yicha yordam kerak");
        }),
      );
      final l = _l('uz');
      expect(find.text(l.voiceTextAction), findsOneWidget);
      await tester.tap(find.text(l.voiceTextAction));
      await s.frames(tester);
      expect(find.text(l.voiceTextLangLeadServer), findsOneWidget);
      expect(find.text(l.voiceTextLangSoon), findsNothing, reason: 'o\'zbekcha tayyor');
      expect(find.text(l.voiceTextLangMissing), findsOneWidget, reason: 'Android: faqat inglizcha yo\'q');
      await tester.tap(find.text(l.voiceTextLangEn));
      await s.frames(tester);
      expect(find.text(l.voiceTextLangTitle), findsOneWidget, reason: 'telefonda yo\'q — bosilmaydi');
      await tester.tap(find.text(l.voiceTextLangUzLatin));
      await s.frames(tester, 20);
      expect(calls, [VoiceLang.uz]);
      expect(s.engine.calls, isEmpty);
      expect(find.text("Assalomu alaykum, menga ijara bo'yicha yordam kerak"), findsOneWidget);
      expect(find.textContaining(l.voiceTextByServer), findsOneWidget);
      expect(find.textContaining(l.voiceTextOnDevice), findsNothing);
      expect(
        find.bySemanticsLabel(l.voiceTextA11yServer("Assalomu alaykum, menga ijara bo'yicha yordam kerak")),
        findsOneWidget,
      );
      expect(find.textContaining(RegExp('server|сервер', caseSensitive: false)), findsNothing);
    });

    testWidgets('an iPhone with an engine: Russian goes to Tezkor Himoya too; English stays on the phone', (
      tester,
    ) async {
      final calls = <VoiceLang>[];
      final s = _Setup();
      await s.pump(
        tester,
        server: _server((lang) async {
          calls.add(lang);
          return _ready('Здравствуйте', lang: 'ru');
        }),
      );
      final l = _l('uz');
      await tester.tap(find.text(l.voiceTextAction));
      await s.frames(tester);
      await tester.tap(find.text(l.voiceTextLangRu));
      await s.frames(tester, 30);
      expect(calls, [VoiceLang.ru]);
      expect(s.engine.calls, isEmpty);
      expect(find.textContaining(l.voiceTextByServer), findsOneWidget);
    });

    testWidgets('segments are shown with their times; the queue state has a note and "×"', (tester) async {
      final l = _l('uz');
      final s = _Setup(engine: FakeVoiceEngine(supported: false));
      await s.pump(
        tester,
        fixed: const VoiceTextDone(
          VoiceTextResult(
            text: 'Assalomu alaykum shartnoma tayyor',
            lang: VoiceLang.uz,
            source: VoiceTextSource.server,
            segments: [
              TranscriptSegment(start: 0, end: 4.2, text: 'Assalomu alaykum'),
              TranscriptSegment(start: 64.5, end: 70, text: 'shartnoma tayyor'),
            ],
          ),
        ),
        server: _server((_) async => _ready('x')),
      );
      expect(find.textContaining('0:00'), findsOneWidget);
      expect(find.textContaining('1:04'), findsOneWidget);
      expect(find.textContaining('shartnoma tayyor'), findsOneWidget);
      final w = _Setup(engine: FakeVoiceEngine(supported: false));
      await w.pump(
        tester,
        fixed: const VoiceTextServerWait(VoiceLang.uz, queued: true),
        server: _server((_) async => _ready('x')),
      );
      expect(find.text(l.transcriptQueued), findsOneWidget);
      expect(find.text(l.voiceTextWaitNote), findsOneWidget);
      expect(find.byTooltip(l.commonCancel), findsOneWidget);
    });

    testWidgets('server failures: reason text and the right action', (tester) async {
      final l = _l('uz');
      for (final (failure, text, action) in [
        (VoiceTextFailure.sttBusy, l.transcriptErrBusy, l.commonRetry),
        (VoiceTextFailure.sttUnreadable, l.transcriptErrUnreadable, l.commonRetry),
        (VoiceTextFailure.sttStale, l.transcriptErrStale, l.commonRetry),
        (VoiceTextFailure.langRejected, l.voiceTextErrLangRejected, l.voiceTextChangeLang),
        (VoiceTextFailure.voiceTooLong, l.voiceTextErrTooLong(5), null),
        (VoiceTextFailure.notFound, l.voiceTextErrNotFound, null),
      ]) {
        final s = _Setup(engine: FakeVoiceEngine(supported: false));
        await s.pump(tester, fixed: VoiceTextFailed(failure, VoiceLang.uz), server: _server((_) async => _ready('x')));
        expect(find.text(text), findsOneWidget, reason: failure.name);
        if (action != null) {
          expect(find.text(action), findsOneWidget, reason: failure.name);
        } else {
          expect(find.text(l.commonRetry), findsNothing, reason: failure.name);
        }
      }
    });

    testWidgets('429: "Qayta urinish · 0:42" counts down, then becomes a button; the clock stops', (tester) async {
      var now = _t0;
      final s = _Setup();
      await s.pump(
        tester,
        fixed: VoiceTextFailed(
          VoiceTextFailure.rateLimited,
          VoiceLang.uz,
          retryAt: _t0.add(const Duration(seconds: 3)),
        ),
        clock: () => now,
      );
      final l = _l('uz');
      expect(find.text(l.voiceTextErrRateLimited), findsOneWidget);
      expect(find.text(l.voiceTextRetryIn('0:03')), findsOneWidget);
      expect(find.text(l.commonRetry), findsNothing);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(l.voiceTextRetryIn('0:02')), findsOneWidget);
      now = now.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(l.commonRetry), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });
}

/// Soxta Tezkor Himoya (tarmoqsiz).
VoiceTextServer _server(Future<Transcript> Function(VoiceLang lang) request) =>
    VoiceTextServer(roomId: 'room-1', messageId: 'msg-1', request: request, fetch: () async => Transcript.none);

Transcript _ready(String text, {String lang = 'uz_latn'}) =>
    Transcript(status: TranscriptStatus.ready, text: text, lang: lang);
