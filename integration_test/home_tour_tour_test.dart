// Bosh sahifa tanishtiruvi (iOS simulyatori): tanishtiruv oynasi → AI maydoniga
// ko'rsatkich → "Xizmatlar" kartasi → "Avtoavariya (YTH)" kartasi → (o'ngga
// surish — yana "Xizmatlar", chapga — yana YTH) → "Tezkor navbatchi advokat"
// kartasi → "Shoshilinch yordam" kartasi → bosh sahifa (2026-11-21 tartibi).
// Haqiqiy tugmalar va barmoq bilan surish. Ko'rsatkichda faqat oq "Keyingisi" /
// "Tushunarli" — "Orqaga" va "Keyin ko'raman" yo'q (2026-11-21, egasi: "kerak
// emas, dizaynni buzyapti"); oldingi qadamga — o'ngga surish yoki tizim
// "orqaga"si. Strelka kod bilan chiziladi (rasm emas) — `tour.mp4` da
// chizilishi ko'rinadi.
//
//   HOME_TOUR=true tool/design_tour.sh integration_test/home_tour_tour_test.dart img-live
//
// `38_tanishtiruv/` — rasmlar, `tour.mp4` — butun tanishtiruv videosi,
// `TIMINGS` — kadr vaqtlari (har bosqich va o'tish alohida, umumiy),
// `FRAMEGAP`/`LONGFRAME` — qotishlar, `TOUR` — vaqt belgilari (REC:start dan,
// ms), nishon, teshik, strelka, matn, tugma va pastki menyu joylari.
// Soxta mijoz, tarmoq yo'q. `Prefs` xotirada — ilova yangi o'rnatilgandek
// (tanishtiruv hali ko'rsatilmagan); simulyatordagi ilova sozlamalari o'zgarmaydi.
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/hand_drawn_arrow.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_tour.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/tour/tour_intro_sheet.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_ai_input.dart';

import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';

const _dir = '38_tanishtiruv';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

/// [finder] paydo bo'lguncha (yoki [gone] — yo'qolguncha) kutadi.
Future<void> _until(Finder finder, {bool gone = false, int timeoutMs = 15000}) async {
  final sw = Stopwatch()..start();
  while (finder.evaluate().isEmpty != gone) {
    if (sw.elapsedMilliseconds > timeoutMs) {
      throw TestFailure('${gone ? "Yo'qolmadi" : 'Chiqmadi'}: $finder');
    }
    await _wait(16);
  }
}

String _r(Rect r) =>
    '(${r.left.toStringAsFixed(1)},${r.top.toStringAsFixed(1)} '
    '${r.width.toStringAsFixed(1)}x${r.height.toStringAsFixed(1)})';

String _o(Offset o) => '(${o.dx.toStringAsFixed(1)},${o.dy.toStringAsFixed(1)})';

/// Devor soati (µs) — kadr vaqtlari va belgilar bir o'lchovda.
int _now() => DateTime.now().microsecondsSinceEpoch;

/// Kadr vaqtlari: har bosqich alohida va umumiy (faqat tanishtiruv
/// bosqichlari; ilova ochilishi va bosh sahifa paydo bo'lishi alohida).
/// Kadr bosqichga devor soati bo'yicha (chizish tugagan payt) bog'lanadi.
/// Format boshqa sayohatlardagidek, oxirida `total` — vsync'dan ekrangacha
/// (navbatda kutish ham kiradi). `FRAMEGAP` — tanishtiruv paytida ikki kadr
/// orasidagi 50 ms dan uzun uzilish (hamma narsa harakatda — bu qotish),
/// `LONGFRAME` — 50 ms dan uzun kadr.
class _Frames {
  _Frames(this._t0);

  static const _tour = {
    'oyna',
    'oyna>ai',
    'ai',
    'ai>xizmatlar',
    'xizmatlar',
    'xizmatlar>yth',
    'yth',
    'yth>xizmatlar',
    'xizmatlar_qayta',
    'xizmatlar>yth_qayta',
    'yth_qayta',
    'yth>tezkor',
    'tezkor',
    'tezkor>sos',
    'sos',
    'sos>yakun',
    'yakun',
  };

  /// REC:start payti.
  final int _t0;
  final _seen = <FrameTiming>[];
  final _marks = <(int, String)>[];

  void _collect(List<FrameTiming> t) => _seen.addAll(t);

  void start() => SchedulerBinding.instance.addTimingsCallback(_collect);

  void stop() => SchedulerBinding.instance.removeTimingsCallback(_collect);

  set phase(String name) => _marks.add((_now(), name));

  static int _wall(FrameTiming t) => t.timestampInMicroseconds(FramePhase.rasterFinishWallTime);

  String _phaseOf(FrameTiming t) {
    final w = _wall(t);
    var p = 'ochilish';
    for (final (at, name) in _marks) {
      if (at > w) break;
      p = name;
    }
    return p;
  }

  static String _stats(List<FrameTiming> timings) {
    int ms(Duration d) => d.inMicroseconds ~/ 1000;
    final build = [for (final t in timings) ms(t.buildDuration)]..sort();
    final raster = [for (final t in timings) ms(t.rasterDuration)]..sort();
    final total = [for (final t in timings) ms(t.totalSpan)]..sort();
    int pct(List<int> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];
    final over = timings.where((t) => t.buildDuration + t.rasterDuration > const Duration(milliseconds: 16)).length;
    return 'frames=${timings.length} over16ms=$over '
        'build p50=${pct(build, .5)} p90=${pct(build, .9)} max=${pct(build, 1)} '
        'raster p50=${pct(raster, .5)} p90=${pct(raster, .9)} max=${pct(raster, 1)} '
        'total p50=${pct(total, .5)} p90=${pct(total, .9)} max=${pct(total, 1)}';
  }

  void report() {
    final byPhase = <String, List<FrameTiming>>{};
    for (final t in _seen) {
      (byPhase[_phaseOf(t)] ??= []).add(t);
    }
    for (final e in byPhase.entries) {
      _say('TIMINGS[${e.key}] ${_stats(e.value)}');
    }
    _say(
      'TIMINGS ${_stats([for (final e in byPhase.entries)
        if (_tour.contains(e.key)) ...e.value])}',
    );
    final sorted = [..._seen]..sort((a, b) => _wall(a).compareTo(_wall(b)));
    int rel(int us) => (us - _t0) ~/ 1000;
    for (var i = 1; i < sorted.length; i++) {
      final gap = _wall(sorted[i]) - _wall(sorted[i - 1]);
      if (gap > 50000 && _tour.contains(_phaseOf(sorted[i]))) {
        _say('FRAMEGAP t=${rel(_wall(sorted[i - 1]))} gap=${gap ~/ 1000}ms phase=${_phaseOf(sorted[i])}');
      }
    }
    for (final t in sorted) {
      if (t.totalSpan > const Duration(milliseconds: 50) && _tour.contains(_phaseOf(t))) {
        _say(
          'LONGFRAME t=${rel(_wall(t))} phase=${_phaseOf(t)} total=${t.totalSpan.inMilliseconds} '
          'build=${t.buildDuration.inMilliseconds} raster=${t.rasterDuration.inMilliseconds} '
          'vsyncOverhead=${t.vsyncOverhead.inMilliseconds}',
        );
      }
    }
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('bosh sahifa tanishtiruvi', (tester) async {
    await initializeDateFormatting();
    // Ilova yangi o'rnatilgandek: tanishtiruv hali ko'rsatilmagan.
    SharedPreferences.setMockInitialValues({});
    final prefs = await Prefs.load();
    expect(prefs.homeTourDone, isFalse);

    final t0 = _now();
    final frames = _Frames(t0)..start();
    void mark(String what) => _say('TOUR t=${(_now() - t0) ~/ 1000} $what');

    // Video ilova ochilishidan oldin boshlanadi: tanishtiruv sahifa ochilgach
    // 1,2 s da o'zi chiqadi — yozuv ulgurishi kerak.
    _say('REC:start');
    mark('REC:start');
    await _wait(2200);
    mark('pumpWidget');
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          homeTourEnabledProvider.overrideWithValue(true),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await _until(find.byType(HomeScreen));
    frames.phase = 'bosh_sahifa';
    mark('home');
    final home = tester.element(find.byType(HomeScreen));
    final l = AppLocalizations.of(home);
    final media = MediaQuery.of(home);
    _say(
      'TOUR screen=${media.size.width.toStringAsFixed(0)}x${media.size.height.toStringAsFixed(0)} '
      'padding top=${media.padding.top.toStringAsFixed(0)} bottom=${media.padding.bottom.toStringAsFixed(0)}',
    );

    // Ko'rsatkich: teshik nishon ustidami (o'lchangan va hozirgi joy), strelka
    // qayerdan qayerga, matn/yo'ldosh/tugma bir-birini to'smaydimi; "Orqaga" va
    // "Keyin ko'raman" yo'qmi (faqat oq tugma).
    void inspect(String step, String keyLabel, Finder text, String actionLabel) {
      final view = find.ancestor(of: text, matching: find.byType(CoachMarkView));
      final target = tester.widget<CoachMarkView>(view).target;
      // `GlobalKey(debugLabel: …)` → `[GlobalKey#1a2b3 home-tour-services]` (aynan shu nom).
      final now = tester.getRect(find.byWidgetPredicate((w) => '${w.key}'.endsWith(' $keyLabel]')));
      final hole = target.inflate(8);
      final below = hole.center.dy < media.size.height * 0.56;
      final arrowPaint = find.descendant(
        of: view,
        matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter is HandDrawnArrowPainter),
      );
      final arrow = tester.widget<CustomPaint>(arrowPaint).painter! as HandDrawnArrowPainter;
      final textRect = tester.getRect(text);
      final action = tester.getRect(
        find.ancestor(
          of: find.descendant(of: view, matching: find.text(actionLabel)),
          matching: find.byType(FilledButton),
        ),
      );
      // Yo'ldosh (maskot yoki robot) — tanishtiruv rasmlarining umumiy chegarasi
      // (`cacheWidth` bo'lsa rasm `ResizeImage` ichida).
      bool tourArt(ImageProvider p) =>
          (p is ResizeImage && tourArt(p.imageProvider)) || (p is AssetImage && p.assetName.contains('images/tour/'));
      final art = find.descendant(of: view, matching: find.byWidgetPredicate((w) => w is Image && tourArt(w.image)));
      final mascot = art.evaluate().isEmpty
          ? null
          : [for (var i = 0; i < art.evaluate().length; i++) tester.getRect(art.at(i))]
                .reduce((a, b) => a.expandToInclude(b));
      // Pastki menyu (iOS 26+ da tizimniki — xira qatlam ostida qoladi): tugmalar unga tegmasin.
      final tabBarFinder = find.byType(AppTabBar);
      final tabBar = tabBarFinder.evaluate().isEmpty ? null : tester.getRect(tabBarFinder.first);
      // 2026-11-21, egasi: ko'rsatkich ostidagi "Orqaga" va "Keyin ko'raman" olib tashlangan — faqat oq tugma.
      for (final gone in [l.homeTourLater, l.commonBack]) {
        expect(
          find.descendant(of: view, matching: find.text(gone)),
          findsNothing,
          reason: '$step: "$gone"',
        );
      }
      expect(
        find.descendant(of: view, matching: find.byType(TextButton)),
        findsNothing,
        reason: step,
      );
      _say(
        'TOUR $step target=${_r(target)} now=${_r(now)} '
        'shift=${(now.topLeft - target.topLeft).distance.toStringAsFixed(1)} '
        'below=$below arrow from=${_o(arrow.from)} to=${_o(arrow.to)} '
        'progress=${arrow.progress.toStringAsFixed(2)}',
      );
      _say(
        'TOUR $step text=${_r(textRect)} companion=${mascot == null ? '-' : _r(mascot)} action=${_r(action)} '
        'textOverAction=${textRect.overlaps(action)} companionOverAction=${mascot?.overlaps(action) ?? false} '
        'textInHole=${textRect.overlaps(hole)} gapTextToAction=${(action.top - textRect.bottom).toStringAsFixed(1)}',
      );
      _say(
        'TOUR $step tabBar=${tabBar == null ? '-' : _r(tabBar)} '
        'actionOverTabBar=${tabBar != null && action.overlaps(tabBar)}',
      );
    }

    // 1. Tanishtiruv oynasi (sahifa ochilgach ~1,2 s da o'zi chiqadi).
    await _until(find.byType(TourIntroSheet));
    frames.phase = 'oyna';
    mark('sheet');
    // Kirish: oyna 0,46 s, qahramon, buyumlar va matn ~1,5 s da to'liq.
    await _wait(1900);
    _say('SHOT:$_dir/01_oyna');
    await _wait(1900);
    // Mijoz javob bergach belgilanadi ("Qani, ko'rsating" ham javob).
    expect(prefs.homeTourDone, isFalse);
    await tester.tap(find.descendant(of: find.byType(TourIntroSheet), matching: find.text(l.homeTourStart)));
    frames.phase = 'oyna>ai';
    mark('tap ${l.homeTourStart}');
    await _wait(50);
    expect(prefs.homeTourDone, isTrue);

    Finder inCoach(Finder text, String label) => find.descendant(
      of: find.ancestor(of: text, matching: find.byType(CoachMarkView)),
      matching: find.text(label),
    );

    /// Ko'rsatkich [text] chiqib, to'liq kirgunicha (teshik, robot, strelka ~1,5 s).
    Future<void> shown(Finder text, String phase) async {
      await _until(text);
      frames.phase = phase;
      mark(phase);
      await _wait(1900);
    }

    /// Barmoq bilan yonga surish (chapga — keyingisi, o'ngga — oldingisi).
    Future<void> swipe(double dx, String phase) async {
      await tester.timedDrag(find.byType(CoachMarkView), Offset(dx, 0), const Duration(milliseconds: 260));
      frames.phase = phase;
      mark('swipe ${dx < 0 ? 'left' : 'right'}');
    }

    // 2. AI maydoni: teshik torayadi, robot chiqadi, strelka chiziladi (0,6–1,3 s).
    final aiText = find.text(l.homeTourAiText);
    await shown(aiText, 'ai');
    inspect('ai', 'home-tour-ai', aiText, l.homeTourNext);
    _say('SHOT:$_dir/02_ai_korsatkich');
    await _wait(1900);
    await tester.tap(inCoach(aiText, l.homeTourNext));
    frames.phase = 'ai>xizmatlar';
    mark('tap ${l.homeTourNext}');

    // 3. "Xizmatlar" kartasining o'zi (2026-11-21): sahifa unga suriladi, keyin ko'rsatkich.
    final servicesText = find.text(l.homeTourServicesText);
    await shown(servicesText, 'xizmatlar');
    inspect('xizmatlar', 'home-tour-services', servicesText, l.homeTourNext);
    _say('SHOT:$_dir/03_xizmatlar_korsatkich');
    await _wait(1900);
    // Chapga surish — keyingisi.
    await swipe(-170, 'xizmatlar>yth');

    // 4. "Avtoavariya (YTH)" kartasi — o'sha qatorda, ikkinchi.
    final trafficText = find.text(l.homeTourTrafficText);
    await shown(trafficText, 'yth');
    inspect('yth', 'home-tour-traffic', trafficText, l.homeTourNext);
    _say('SHOT:$_dir/04_yth_korsatkich');
    await _wait(1900);
    // O'ngga surish — yana "Xizmatlar" (sahifa o'sha ko'rinishga qaytadi).
    await swipe(170, 'yth>xizmatlar');
    await shown(servicesText, 'xizmatlar_qayta');
    inspect('xizmatlar_qayta', 'home-tour-services', servicesText, l.homeTourNext);
    _say('SHOT:$_dir/05_xizmatlar_qayta');
    await _wait(900);
    await swipe(-170, 'xizmatlar>yth_qayta');
    await shown(trafficText, 'yth_qayta');
    await tester.tap(inCoach(trafficText, l.homeTourNext));
    frames.phase = 'yth>tezkor';
    mark('tap ${l.homeTourNext}');

    // 5. "Tezkor navbatchi advokat" kartasi — o'sha qatorda, uchinchi.
    final urgentText = find.text(l.homeTourUrgentText);
    await shown(urgentText, 'tezkor');
    inspect('tezkor', 'home-tour-urgent', urgentText, l.homeTourNext);
    _say('SHOT:$_dir/06_tezkor_korsatkich');
    await _wait(1900);
    await tester.tap(inCoach(urgentText, l.homeTourNext));
    frames.phase = 'tezkor>sos';
    mark('tap ${l.homeTourNext}');

    // 6. "Shoshilinch yordam" (SOS) kartasi — oxirgisi: faqat "Tushunarli".
    final sosText = find.text(l.homeTourSosText);
    await shown(sosText, 'sos');
    inspect('sos', 'home-tour-sos', sosText, l.homeTourDone);
    _say('SHOT:$_dir/07_sos_korsatkich');
    await _wait(1900);
    await tester.tap(inCoach(sosText, l.homeTourDone));
    frames.phase = 'sos>yakun';
    mark('tap ${l.homeTourDone}');

    // 5. Tanishtiruv tugadi: sahifa yana boshiga qaytadi.
    await _until(find.byType(CoachMarkView), gone: true);
    frames.phase = 'yakun';
    mark('done');
    await _wait(1400);
    final scroll = Scrollable.of(tester.element(find.byType(HomeAiInput))).position;
    _say('TOUR end scroll=${scroll.pixels.toStringAsFixed(1)} min=${scroll.minScrollExtent.toStringAsFixed(1)}');
    _say('SHOT:$_dir/08_tanishtiruvdan_keyin');
    await _wait(1900);
    _say('REC:stop');
    mark('REC:stop');
    frames.stop();
    frames.report();
    expect(prefs.homeTourDone, isTrue);
    expect(scroll.pixels, closeTo(scroll.minScrollExtent, 1));
    await _wait(1500);
  });
}
