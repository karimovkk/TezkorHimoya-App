import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Tezkor advokat ish kartasi (2026-11-20, "Bitta sahifa"): Buyurtmalardagi
// tasdiqlangan karta — ISH raqami, navbatchi advokat (guruhda
// "Advokatlar" va "Ism +N"), xizmat nomi, qisqa qadamlar o'z belgilari bilan,
// baholash halqasi; 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2.

final _now = DateTime.utc(2026, 11, 20, 12);

String _at(Duration d) => _now.add(d).toIso8601String();

UrgentRequest _req(
  String status, {
  String kind = 'express_video_consultation',
  String workId = 'LGT-20261114-7F3A21C9',
  String lawyer = 'Dilshod Rahimov',
  List<String> panel = const [],
  Map<String, dynamic> payload = const {},
  Map<String, dynamic>? rating,
}) => UrgentRequest.fromJson({
  'id': 'r-$status',
  'work_id': workId,
  'service_kind': kind,
  'status': status,
  'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
  if (lawyer.isNotEmpty) 'assigned_lawyer': {'id': 'u-adv', 'name': lawyer},
  if (panel.isNotEmpty)
    'group_lawyers': [
      for (var i = 0; i < panel.length; i++) {'id': 'u-p$i', 'name': panel[i]},
    ],
  'rating': ?rating,
  'created_at': _at(const Duration(minutes: -12)),
  'payload': payload,
});

/// Jonli shoshilinch qo'ng'iroq (audio, navbatchi advokatga to'g'ridan-to'g'ri).
UrgentRequest get _live => _req(
  'meeting_active',
  payload: const {
    'secure_chat_room_id': 'room-live',
    'call_id': 'call-live',
    'call_status': 'active',
    'call_channel': 'audio',
    'assignment_mode': 'direct_on_duty_call',
    'immediate_call': true,
  },
);

/// Navbatchi advokat qidirilmoqda (YTH — audio qo'ng'iroq bo'ladi).
UrgentRequest get _searching => _req(
  'open_pool',
  kind: 'traffic_accident_consultation',
  workId: 'LGT-20261114-2B9D04E1',
  lawyer: '',
  payload: const {'assignment_mode': 'direct_on_duty_call', 'immediate_call': true},
);

/// Guruh ikkinchi fikr — uchrashuv belgilangan, 3 advokat.
UrgentRequest get _panel => _req(
  'scheduled',
  kind: 'second_opinion_group',
  workId: 'LGT-20261113-91C0AA54',
  lawyer: '',
  panel: const ['Malika Tursunova', 'Jasur Karimov', 'Nodira Saidova'],
  payload: const {'channel': 'video', 'secure_chat_room_id': 'room-group'},
);

/// Yakunlangan videokonsultatsiya, baholash oynasidan [left] qolgan.
UrgentRequest _done({Duration? left = const Duration(minutes: 10), bool submitted = false}) => _req(
  'completed',
  kind: 'video_consultation',
  workId: 'LGT-20261113-5E77B0D2',
  lawyer: 'Malika Tursunova',
  rating: {'available': true, 'submitted': submitted, 'deadline_at': ?(left == null ? null : _at(left))},
  payload: const {'channel': 'video', 'call_channel': 'video', 'call_status': 'ended'},
);

UrgentRequest get _cancelled => _req(
  'cancelled',
  kind: 'chat_consultation',
  workId: 'LGT-20261111-0C4F19B8',
  lawyer: '',
  payload: const {'channel': 'chat', 'cancel_reason': "Muammo kelishuv yo'li bilan hal bo'ldi"},
);

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  double width = 393,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  double height = 900,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Ilovadagidek (app.dart): kirill / yangi lotinda sana ham shu yozuvda.
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: card),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

CaseStepTrack _track(WidgetTester tester) => tester.widget<CaseStepTrack>(find.byType(CaseStepTrack));

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

void main() {
  late AppLocalizations l;

  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });
  setUp(() => UrgentCaseCard.debugClock = () => _now);
  tearDown(() => UrgentCaseCard.debugClock = null);

  testWidgets('glyphs: kinds and channels map to the duty images; every image exists', (tester) async {
    expect(UrgentGlyphs.kind(UrgentKinds.video), 'assets/images/services/duty_video.png');
    expect(UrgentGlyphs.kind(UrgentKinds.videoGroupKey), UrgentGlyphs.video);
    expect(UrgentGlyphs.kind(UrgentKinds.express), 'assets/images/services/urgent.png');
    expect(UrgentGlyphs.kind(UrgentKinds.chat), 'assets/images/services/duty_chat.png');
    expect(UrgentGlyphs.kind(UrgentKinds.traffic), 'assets/images/services/duty_traffic.png');
    expect(UrgentGlyphs.kind(UrgentKinds.secondSingle), 'assets/images/glyphs/scales.png');
    expect(UrgentGlyphs.kind(UrgentKinds.secondGroup), 'assets/images/services/duty_second_opinion.png');
    expect(UrgentGlyphs.kind(UrgentKinds.secondOpinionGroupKey), UrgentGlyphs.secondGroup);
    expect(UrgentGlyphs.kind(UrgentKinds.legacy), UrgentGlyphs.express);
    expect(UrgentGlyphs.kind('something_new'), UrgentGlyphs.express);
    expect(UrgentGlyphs.channel(UrgentChannels.video), 'assets/images/glyphs/video.png');
    expect(UrgentGlyphs.channel(UrgentChannels.chat), 'assets/images/glyphs/chat.png');
    expect(UrgentGlyphs.channel(UrgentChannels.audio), 'assets/images/glyphs/smartphone.png');
    expect(UrgentGlyphs.channel(''), UrgentGlyphs.channelVideo);
    // Konsultatsiya kanali: shoshilinch/YTH — audio (qo'ng'iroq ochilmagan bo'lsa ham), chat, video.
    expect(UrgentGlyphs.channelOf(_live), UrgentChannels.audio);
    expect(UrgentGlyphs.channelOf(_searching), UrgentChannels.audio);
    expect(UrgentGlyphs.channelOf(_panel), UrgentChannels.video);
    expect(UrgentGlyphs.channelOf(_done()), UrgentChannels.video);
    expect(UrgentGlyphs.channelOf(_cancelled), UrgentChannels.chat);
    expect(UrgentGlyphs.stepsOf(_cancelled)[2], UrgentGlyphs.channelChat);
    for (final path in UrgentGlyphs.all) {
      final bytes = await tester.runAsync(() => rootBundle.load(path));
      expect(bytes!.lengthInBytes, greaterThan(0), reason: path);
    }
  });

  testWidgets('live express call: ISH number, on-duty advocate, name; short steps, phone icon, step 3', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, UrgentCaseCard(request: _live));
    expect(find.text(l.ordersCase), findsOneWidget);
    expect(find.text('#LGT-20261114-7F3A21C9'), findsOneWidget);
    expect(find.textContaining('220'), findsNothing, reason: 'no price on the card');
    expect(find.text(l.urgentOnDutyLawyer), findsOneWidget);
    expect(find.text('Dilshod Rahimov'), findsOneWidget);
    expect(find.text(l.urgentKindExpress), findsOneWidget);
    expect(find.byType(HyphenWrapText), findsOneWidget);

    final track = _track(tester);
    expect(track.step, 3);
    expect(track.labels, ["So'rov", 'Advokat', 'Jarayonda', 'Natija']);
    expect(track.labels, UrgentLabels.trackLabels(l));
    expect(track.images, [
      'assets/images/statuses/request.png',
      'assets/images/glyphs/lawyer.png',
      'assets/images/glyphs/smartphone.png',
      'assets/images/statuses/done.png',
    ]);
    expect(track.ring, isNull);
    expect(track.allPassed, isFalse);
    expect(tester.getSemantics(find.byType(CaseStepTrack)).label, '3/4 · ${l.urgentHeadMeeting}');
    // Live Activity o'z nomlarida qoladi — kartada ular yo'q.
    expect(find.text(l.urgentStepConsult), findsNothing);
    handle.dispose();
  });

  testWidgets('group second opinion: "Advocates" and "Name +2" (+2 never alone), initials from the name', (
    tester,
  ) async {
    await _pump(tester, UrgentCaseCard(request: _panel), width: 320, scale: 1.3);
    expect(find.text(l.urgentCardLawyers), findsOneWidget);
    expect(find.text('Malika Tursunova +2'), findsOneWidget);
    expect(find.text('MT'), findsOneWidget);
    expect(find.text('Jasur Karimov'), findsNothing, reason: 'all names are in the request details');
    expect(_track(tester).step, 2);
    expect(_track(tester).images?[2], UrgentGlyphs.channelVideo);
    _expectWhole(tester, 'group 320 ×1.3');
  });

  testWidgets('searching: step 1, no advocate block (the magnifier line says it); YTH will be an audio call', (
    tester,
  ) async {
    await _pump(tester, UrgentCaseCard(request: _searching));
    expect(_track(tester).step, 1);
    // "Tayinlanmoqda" uchinchi takror bo'lardi — holat qatoridagi lupa va qadamlar aytadi (v3).
    expect(find.text(l.urgentOnDutyLawyer), findsNothing);
    expect(find.text(l.ordersCaseAssigning), findsNothing);
    expect(UrgentCaseCard.showLawyerOf(_searching), isFalse);
    expect(_track(tester).images?[2], UrgentGlyphs.channelAudio);
    expect(find.text(l.urgentKindTraffic), findsOneWidget);
  });

  testWidgets('chat consultation in progress: the chat icon on step 3', (tester) async {
    await _pump(
      tester,
      UrgentCaseCard(
        request: _req('in_progress', kind: 'chat_consultation', payload: const {'channel': 'chat'}),
      ),
    );
    expect(_track(tester).step, 3);
    expect(_track(tester).images?[2], UrgentGlyphs.channelChat);
  });

  testWidgets('cancelled / expired: no steps; the advocate block only if there was one', (tester) async {
    await _pump(tester, UrgentCaseCard(request: _cancelled));
    expect(find.byType(CaseStepTrack), findsNothing);
    expect(find.byType(CaseSpecialist), findsNothing);
    expect(find.text(l.ordersCaseAssigning), findsNothing);
    expect(find.text('#LGT-20261111-0C4F19B8'), findsOneWidget);

    await _pump(tester, UrgentCaseCard(request: _req('expired', kind: 'video_consultation')));
    expect(find.byType(CaseStepTrack), findsNothing);
    expect(find.text('Dilshod Rahimov'), findsOneWidget);

    await _pump(tester, UrgentCaseCard(request: _cancelled, showLawyer: true));
    expect(find.text(l.ordersCaseAssigning), findsOneWidget, reason: 'the page can force the block');
  });

  testWidgets('rating window open: a shrinking ring on "Result"; when it closes all steps are passed', (tester) async {
    await _pump(tester, UrgentCaseCard(request: _done()));
    expect(_track(tester).step, 4);
    expect(_track(tester).allPassed, isFalse);
    expect(_track(tester).ring, closeTo(10 / 15, 1e-6));

    // Har soniyada yangilanadi.
    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(_track(tester).ring, closeTo(5 / 15, 1e-6));

    // Muddat o'tdi: halqa yo'q, hamma qadam o'tilgan; soat to'xtaydi.
    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 11));
    await tester.pump(const Duration(seconds: 1));
    expect(_track(tester).ring, isNull);
    expect(_track(tester).allPassed, isTrue);
    UrgentCaseCard.debugClock = () => _now;
    await tester.pump(const Duration(seconds: 3));
    expect(_track(tester).ring, isNull, reason: 'the clock stopped — no rebuilds after the window');
  });

  testWidgets('rated, or no deadline: no ring (rated — all passed; no deadline — "Result" stays current)', (
    tester,
  ) async {
    await _pump(tester, UrgentCaseCard(request: _done(submitted: true)));
    expect(_track(tester).ring, isNull);
    expect(_track(tester).allPassed, isTrue);

    await _pump(tester, UrgentCaseCard(request: _done(left: null)));
    expect(_track(tester).ring, isNull);
    expect(_track(tester).allPassed, isFalse);
    expect(UrgentCaseCard.rateOpenAt(_done(left: null), _now), isTrue);
    expect(UrgentCaseCard.rateLeftAt(_done(), _now), const Duration(minutes: 10));
  });

  testWidgets('detail: the number copies on tap (target ≥ 48 pt); without onCopy the card says "Copied"', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add('${(call.arguments as Map)['text']}');
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await _pump(tester, UrgentCaseCard(request: _live, detail: true));
    final number = find.text('#LGT-20261114-7F3A21C9');
    final target = find.ancestor(of: number, matching: find.byType(InkWell)).first;
    expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
    await tester.tap(number);
    await tester.pump();
    expect(copied, ['LGT-20261114-7F3A21C9']);
    expect(find.text(l.commonCopied), findsOneWidget);

    var calls = 0;
    await _pump(tester, UrgentCaseCard(request: _live, detail: true, onCopy: () => calls++));
    await tester.tap(find.text('#LGT-20261114-7F3A21C9'));
    await tester.pump();
    expect(calls, 1);
    expect(copied, hasLength(1), reason: 'the page handles it');
  });

  testWidgets('list: the whole card opens the request; the number is not a separate button; footer below', (
    tester,
  ) async {
    var taps = 0;
    await _pump(tester, UrgentCaseCard(request: _live, onTap: () => taps++, footer: const Text('footer')));
    expect(find.ancestor(of: find.text('#LGT-20261114-7F3A21C9'), matching: find.byType(InkWell)), findsOneWidget);
    await tester.tap(find.text('#LGT-20261114-7F3A21C9'));
    await tester.tap(find.text(l.urgentKindExpress));
    expect(taps, 2);
    expect(tester.getRect(find.text('footer')).top, greaterThan(tester.getRect(find.byType(CaseStepTrack)).bottom));

    await _pump(tester, UrgentCaseCard(request: _live, showTitle: false));
    expect(find.text(l.urgentKindExpress), findsNothing);
  });

  testWidgets('dark theme: no errors', (tester) async {
    for (final r in [_live, _panel, _done(), _cancelled]) {
      await _pump(tester, UrgentCaseCard(request: r, detail: true), dark: true);
      _expectWhole(tester, 'dark ${r.status}');
    }
  });

  group('layout: nothing cut, no word split, no overflow', () {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final (width, scale) in [(320.0, 1.0), (320.0, 1.3), (320.0, 2.0), (393.0, 1.3), (430.0, 2.0)]) {
        testWidgets('$lang, $width pt, text ×$scale', (tester) async {
          for (final (name, r) in [
            ('live', _live),
            ('panel', _panel),
            ('searching', _searching),
            ('done', _done()),
            ('cancelled', _cancelled),
          ]) {
            await _pump(
              tester,
              UrgentCaseCard(request: r, detail: true),
              width: width,
              lang: lang,
              scale: scale,
            );
            _expectWhole(tester, '$name $lang $width ×$scale');
            // Raqam to'liq (kesilmaydi, bo'linmaydi).
            expect(find.textContaining('#LGT-', findRichText: true), findsOneWidget, reason: name);
          }
        });
      }
    }

    testWidgets('ru, 320 pt, ×1.3: "Экспресс-видеоконсультация" breaks after the hyphen, not shrunk to nothing', (
      tester,
    ) async {
      await _pump(tester, UrgentCaseCard(request: _live), width: 320, lang: 'ru', scale: 1.3);
      final title = tester.widget<Text>(find.descendant(of: find.byType(HyphenWrapText), matching: find.byType(Text)));
      expect(title.data, 'Экспресс-\nвидеоконсультация');
      expect(title.semanticsLabel, 'Экспресс-видеоконсультация');
      final base = Theme.of(tester.element(find.byType(HyphenWrapText))).textTheme.titleMedium!.fontSize!;
      expect(title.style!.fontSize, greaterThanOrEqualTo(base * 0.8), reason: 'readable, not shrunk to half');
      _expectWhole(tester, 'ru express 320 ×1.3');
    });
  });
}
