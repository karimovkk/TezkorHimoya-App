// Haqiqiy telefonda scroll unumdorligi va 375 pt dizayn tekshiruvi (2026-11-21,
// iPhone 11 Pro — A13, 4 GB). Telefonda PROFILE rejimida — tayyor skript bilan
// (o'lchaydi, natija va rasmlarni oladi, oxirida oddiy release ilovani qayta
// o'rnatadi):
//
//   tool/device_perf.sh <UDID> [natija_papkasi] [--dart-define=DEVPERF_ONLY=c_home,s_home]
//
// Qo'lda: `flutter drive --profile --keep-app-running` (--keep-app-running SHART —
// usiz flutter drive ilovani telefondan o'chirib yuboradi), `--driver
// test_driver/perf_device_driver.dart`, API_BASE/WS_BASE/LIVEKIT_URL/WEB_BASE —
// ulanib bo'lmaydigan manzil, HOME_TOUR=false, SCREEN_PRIVACY=false. Simulyatorda
// (faqat debug — nisbiy solishtirish uchun) xuddi shunday, `--profile` siz.
//
// Sozlamalar (`--dart-define`):
// - DEVPERF_ONLY=c_home,s_orders — faqat shu ssenariylar (nom boshi bo'yicha);
// - DEVPERF_TRACE=c_home.first,... — shu ssenariylar timeline bilan (`--no-dds`,
//   uzun yozuv uchun `--endless-trace-buffer`): `DEVTRACE` qatorlari va
//   `trace_<ssenariy>.json` (kadrma-kadr tahlil uchun);
// - DEVPERF_NO_SEMANTICS=true — platforma semantikani yoqqan bo'lsa ham (iOS
//   simulyatori doim yoqadi) o'chiq deb o'lchash (ekran o'quvchisiz telefondagidek);
// - DEVPERF_OLD_DRAGS=true — barmoq yo'li cheklanmaydi (2026-11-21 kechki birinchi
//   o'lchov bilan solishtirish uchun; aks holda tepada "tortib yangilash" bo'lmaydi);
// - DEVPERF_LOCALE / DEVPERF_THEME — til va tema (standart: telefondagisi).
//
// Nima qiladi: haqiqiy ilovani (TezkorHimoyaApp) SOXTA ma'lumot bilan ochadi
// (test_preview/fakes; mijoz va advokat sessiyalari soxta), har ekranda
// barmoq kabi sudraydi va "fling" qiladi, har ssenariy uchun FrameTiming
// (build/raster, p50/p90/p99/max, > 16,7 va > 33,3 ms kadrlar, tushib qolgan
// vsync'lar) ni `DEVPERF {json}` qatori sifatida chiqaradi va ekran rasmini
// qurilmadagi `Library/Caches/device_perf/` ga yozadi (xostga
// `xcrun devicectl device copy from` bilan olinadi).
//
// Xavfsizlik: tarmoq yo'q (API_BASE/WS_BASE — ulanib bo'lmaydigan manzil,
// hamma repozitoriy soxta), hech narsa POST qilinmaydi. Telefondagi haqiqiy
// ma'lumotga tegilmaydi: sozlamalar xotirada (`SharedPreferences` mock —
// faqat til va tema haqiqiysidan nusxa), himoyalangan xotira (Keychain) —
// xotiradagi soxta ombor, ilova qulfi, Live Activity va tezkor menyu
// o'chiq. Faqat diagnostika — lib/ ga tegmaydi.
//
// Simulyatordagi natija (2026-11-21, iPhone 11 Pro simulyatori, debug, avvalgi
// barmoq yo'li): > 16,7 ms kadrlar 45 → 14, > 33 ms 5 → 1 (chat 6 → 0,
// profil 3 → 0, bosh sahifa pastga-tepaga 5 → 1) — FadeSlideIn qayta "so'nib chiqmaydi", bosh
// sahifa to'ri va yo'nalishlar tirik qoladi, surish chegarasida butun sahifa
// emas, faqat tugma/nom/panel qayta quriladi.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart' show FlutterExceptionHandler;
import 'package:flutter/rendering.dart' show debugProfileLayoutsEnabled, debugProfilePaintsEnabled;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/launch/quick_launch_sync.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/legal_areas_row.dart';

import '../test_preview/fakes/ai_fakes.dart';
import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/chat_fakes.dart';
import '../test_preview/fakes/documents_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';
import '../test_preview/fakes/lawyers_fakes.dart';
import '../test_preview/fakes/notifications_fakes.dart';
import '../test_preview/fakes/orders_fakes.dart';
import '../test_preview/fakes/profile_fakes.dart';
import '../test_preview/fakes/seller_cabinet_fakes.dart';
import '../test_preview/fakes/seller_profile_fakes.dart';
import '../test_preview/fakes/seller_work_fakes.dart';
import '../test_preview/fakes/sos_fakes.dart';
import '../test_preview/fakes/urgent_fakes.dart';

// ── Umumiy ─────────────────────────────────────────────────────────────

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

/// Konsolga va qurilmadagi `device_perf/devperf.log` ga (flutter drive ilova
/// chiqishini xostga uzatmaydi — fayl `devicectl copy from` bilan olinadi).
void _say(String s) {
  // ignore: avoid_print
  print(s);
  final dir = _shotDir;
  if (dir == null) return;
  try {
    File('${dir.path}/devperf.log').writeAsStringSync('$s\n', mode: FileMode.append, flush: true);
  } catch (_) {}
}

/// `DEVPERF_ONLY=c_home,s_home` — faqat shu ssenariylar (qayta o'lchash uchun).
const _only = String.fromEnvironment('DEVPERF_ONLY');

bool _want(String name) => _only.isEmpty || _only.split(',').any((p) => p.isNotEmpty && name.startsWith(p));

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

/// Keychain'ga tegmaydigan ombor: telefondagi haqiqiy sessiya va qulf yozuvlari
/// o'qilmaydi va o'zgarmaydi.
class _MemoryStore extends SecureStore {
  final _m = <String, String>{};

  @override
  Future<String?> readStrict(String key) async => _m[key];

  @override
  Future<void> writeStrict(String key, String? value) async {
    if (value == null) {
      _m.remove(key);
    } else {
      _m[key] = value;
    }
  }

  @override
  Future<String?> readAccess() async => null;

  @override
  Future<String?> readRefresh() async => null;

  @override
  Future<void> saveTokens(String access, String refresh) async {}

  @override
  Future<Map<String, dynamic>?> readUser() async => null;

  @override
  Future<void> saveUser(Map<String, dynamic> user) async {}

  @override
  Future<void> clear() async => _m.clear();
}

/// Ko'p xabarli xona (180 ta: matn, javob iqtibosi, fayl, tizim xabari).
const _bigRoomId = 'perf-big-room';

class _BigChatRepository extends PreviewChatRepository {
  _BigChatRepository({required super.me});

  @override
  Future<List<SecureMessage>> messages(String roomId) async {
    if (roomId != _bigRoomId) return super.messages(roomId);
    return _bigMessages(me).map(SecureMessage.fromJson).toList();
  }
}

List<Map<String, dynamic>> _bigMessages(String me) {
  const lawyer = {'id': 'lw-dilnoza', 'name': 'Dilnoza Rahimova', 'role': 'advokat'};
  const texts = [
    "Assalomu alaykum! Hujjatlarni oldim, bugun ko'rib chiqaman.",
    'Rahmat!',
    "Shartnomaning 4.2-bandi sizning manfaatingizga zid: ijara muddati bir tomonlama qisqartirilishi mumkin deb yozilgan. "
        "Buni o'zgartirishni taklif qilaman.",
    'Ijara muddatini ham tekshirib bera olasizmi?',
    "Albatta. Muddat 11 oy, uzaytirish sharti yo'q. Uzaytirish bandini qo'shamiz.",
    "Uy egasi depozitni qaytarmasa nima qilamiz?",
    "Avval yozma talabnoma yuboriladi, 10 kun ichida javob bo'lmasa — sudga da'vo arizasi. "
        "Talabnoma namunasini tayyorlab beraman.",
    'Yaxshi, kutaman.',
    "Yozishmalarning hammasini yuboring, iltimos — ular dalil bo'ladi.",
    'Ok 👍',
  ];
  final now = DateTime.now().toUtc();
  final out = <Map<String, dynamic>>[];
  for (var i = 0; i < 180; i++) {
    final at = now.subtract(Duration(minutes: (180 - i) * 23));
    final mine = i % 3 == 1;
    final id = 'big-$i';
    if (i % 37 == 5) {
      out.add({
        'id': id,
        'sender_user_id': 'system',
        'sender': {'id': 'system', 'name': '', 'role': ''},
        'message_type': 'system',
        'content': "Buyurtma ish jarayoniga o'tdi",
        'created_at': at.toIso8601String(),
        'meta': const <String, dynamic>{},
      });
      continue;
    }
    if (i % 11 == 7) {
      out.add({
        'id': id,
        'sender_user_id': mine ? me : lawyer['id'],
        if (!mine) 'sender': lawyer,
        'message_type': 'file',
        'content': '',
        'created_at': at.toIso8601String(),
        'meta': {
          'file_name': i.isEven ? 'ijara-shartnomasi-$i.pdf' : 'taklif-$i.docx',
          'download_url': '/preview/file-$i',
          'size': 48213 + i * 1000,
          'mime_type': i.isEven
              ? 'application/pdf'
              : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        },
      });
      continue;
    }
    final reply = i % 9 == 4 && out.isNotEmpty ? out[out.length - 1] : null;
    out.add({
      'id': id,
      'sender_user_id': mine ? me : lawyer['id'],
      if (!mine) 'sender': lawyer,
      'message_type': 'text',
      'content': texts[i % texts.length],
      'created_at': at.toIso8601String(),
      'meta': const <String, dynamic>{},
      if (reply != null && reply['message_type'] == 'text')
        'reply_to': {'id': reply['id'], 'sender': reply['sender'] ?? lawyer, 'content': reply['content']},
    });
  }
  return out;
}

// ── Kadr darvozasi ─────────────────────────────────────────────────────
//
// `LiveTestWidgetsFlutterBinding` har kadrdan keyin o'zi yana kadr so'raydi —
// shunda ekran doim 60 fps qayta chizilardi (raster ham). Darvoza framework
// so'ramagan kadrlarni o'tkazib yuboradi: kadr faqat ilova (ticker, setState,
// surish) so'raganda — haqiqiy ilovadagidek.
bool _gateOn = false;

void _installGate() {
  if (_gateOn) return;
  final pd = SchedulerBinding.instance.platformDispatcher;
  final begin = pd.onBeginFrame;
  final draw = pd.onDrawFrame;
  if (begin == null || draw == null) return;
  _gateOn = true;
  var skip = false;
  pd.onBeginFrame = (Duration t) {
    if (!SchedulerBinding.instance.hasScheduledFrame) {
      skip = true;
      return;
    }
    begin(t);
  };
  pd.onDrawFrame = () {
    if (skip) {
      skip = false;
      return;
    }
    draw();
  };
}

// ── O'lchov ────────────────────────────────────────────────────────────

final _results = <String, Object>{};

int _pct(List<int> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];

double _ms(int us) => (us / 100).round() / 10;

Map<String, Object> _summary(List<FrameTiming> timings, int elapsedMs) {
  final t = [...timings]
    ..sort(
      (a, b) =>
          a.timestampInMicroseconds(FramePhase.vsyncStart).compareTo(b.timestampInMicroseconds(FramePhase.vsyncStart)),
    );
  final build = [for (final x in t) x.buildDuration.inMicroseconds]..sort();
  final raster = [for (final x in t) x.rasterDuration.inMicroseconds]..sort();
  final total = [for (final x in t) x.totalSpan.inMicroseconds]..sort();
  final worst = [for (final x in t) math.max(x.buildDuration.inMicroseconds, x.rasterDuration.inMicroseconds)];
  int over(List<int> v, int limit) => v.where((x) => x > limit).length;
  // Tushib qolgan vsync'lar: bitta harakat ichida (oraliq < 250 ms) ketma-ket
  // kadrlar orasidagi 16,7 ms dan ortiq bo'shliqlar.
  var dropped = 0;
  var bursts = t.isEmpty ? 0 : 1;
  for (var i = 1; i < t.length; i++) {
    final gap =
        t[i].timestampInMicroseconds(FramePhase.vsyncStart) - t[i - 1].timestampInMicroseconds(FramePhase.vsyncStart);
    if (gap > 250000) {
      bursts++;
      continue;
    }
    dropped += math.max(0, (gap / 16667).round() - 1);
  }
  return {
    'frames': t.length,
    'ms': elapsedMs,
    'bursts': bursts,
    'build': {
      'p50': _ms(_pct(build, .5)),
      'p90': _ms(_pct(build, .9)),
      'p99': _ms(_pct(build, .99)),
      'max': _ms(_pct(build, 1)),
    },
    'raster': {
      'p50': _ms(_pct(raster, .5)),
      'p90': _ms(_pct(raster, .9)),
      'p99': _ms(_pct(raster, .99)),
      'max': _ms(_pct(raster, 1)),
    },
    'total': {'p50': _ms(_pct(total, .5)), 'p90': _ms(_pct(total, .9)), 'max': _ms(_pct(total, 1))},
    'buildOver16': over(build, 16667),
    'rasterOver16': over(raster, 16667),
    'over16': over(worst, 16667),
    'over33': over(worst, 33333),
    'dropped': dropped,
    'rssMB': (ProcessInfo.currentRss / 1048576).round(),
    // Eng og'ir 6 kadr: [build, raster] ms.
    'worst': [
      for (final x
          in ([...t]..sort(
                (a, b) => math
                    .max(b.buildDuration.inMicroseconds, b.rasterDuration.inMicroseconds)
                    .compareTo(math.max(a.buildDuration.inMicroseconds, a.rasterDuration.inMicroseconds)),
              ))
              .take(6))
        [_ms(x.buildDuration.inMicroseconds), _ms(x.rasterDuration.inMicroseconds)],
    ],
  };
}

// ── Timeline (sababni topish) ─────────────────────────────────────────
//
// `DEVPERF_TRACE=c_home.first,...` — shu ssenariylar timeline bilan yoziladi
// (`--no-dds` kerak): har vidjet qurilishi, joylashuvi va chizilishi
// (`debugProfile*Enabled`, profile'da ishlaydi) va engine hodisalari. Natija
// qurilmaning o'zida yig'iladi — nom bo'yicha o'z vaqti (self) va soni
// (`DEVTRACE` qatorlari). Bu o'tishdagi kadr vaqtlari haqiqiy emas (yozish
// og'irligi) — faqat qaysi vidjet/qatlam qimmatligini ko'rsatadi.
const _trace = String.fromEnvironment('DEVPERF_TRACE');

bool _traced(String name) => _trace.isNotEmpty && _trace.split(',').any((p) => p.isNotEmpty && name.startsWith(p));

class _Span {
  _Span(this.name, this.start, this.end);
  final String name;
  final int start;
  final int end;
  int child = 0;
  int get dur => end - start;
}

void _aggregate(String scenario, List<Map<String, dynamic>> events) {
  final threadNames = <Object?, String>{};
  final open = <Object?, List<(String, int)>>{};
  final spans = <Object?, List<_Span>>{};
  for (final e in events) {
    final ph = e['ph'];
    final tid = e['tid'];
    final name = '${e['name']}';
    final ts = (e['ts'] as num?)?.toInt() ?? 0;
    if (ph == 'M' && name == 'thread_name') {
      final args = e['args'];
      if (args is Map) threadNames[tid] = '${args['name']}';
    } else if (ph == 'X') {
      final dur = (e['dur'] as num?)?.toInt() ?? 0;
      (spans[tid] ??= []).add(_Span(name, ts, ts + dur));
    } else if (ph == 'B') {
      (open[tid] ??= []).add((name, ts));
    } else if (ph == 'E') {
      final st = open[tid];
      if (st == null || st.isEmpty) continue;
      final b = st.removeLast();
      (spans[tid] ??= []).add(_Span(b.$1, b.$2, ts));
    }
  }
  final byThread = <String, Map<String, List<int>>>{};
  for (final entry in spans.entries) {
    final list = entry.value..sort((a, b) => a.start != b.start ? a.start.compareTo(b.start) : b.end.compareTo(a.end));
    final stack = <_Span>[];
    for (final s in list) {
      while (stack.isNotEmpty && stack.last.end <= s.start) {
        stack.removeLast();
      }
      if (stack.isNotEmpty) stack.last.child += s.dur;
      stack.add(s);
    }
    final tname = threadNames[entry.key] ?? 'tid${entry.key}';
    final group = tname.contains('raster')
        ? 'raster'
        : tname.contains('ui') || tname.contains('1.ui')
        ? 'ui'
        : tname;
    final agg = byThread[group] ??= {};
    for (final s in list) {
      final a = agg[s.name] ??= [0, 0, 0];
      a[0]++;
      a[1] += s.dur;
      a[2] += math.max(0, s.dur - s.child);
    }
  }
  for (final g in byThread.entries) {
    final rows = g.value.entries.toList()..sort((a, b) => b.value[2].compareTo(a.value[2]));
    for (final r in rows.take(g.key == 'ui' || g.key == 'raster' ? 45 : 8)) {
      _say('DEVTRACE $scenario ${g.key} self=${_ms(r.value[2])} total=${_ms(r.value[1])} n=${r.value[0]} ${r.key}');
    }
  }
}

/// [body] davomidagi (va keyin [settleMs] — "fling" to'xtaguncha) hamma kadr.
Future<void> _perf(String name, Future<void> Function() body, {int settleMs = 1800}) async {
  if (!_want(name)) return;
  _where = name;
  final timings = <FrameTiming>[];
  void collect(List<FrameTiming> t) => timings.addAll(t);
  // Oldingi kadrlar to'plami (profile'da har 100 ms) kelib bo'lsin.
  await _wait(300);
  SchedulerBinding.instance.addTimingsCallback(collect);
  final sw = Stopwatch()..start();
  try {
    if (_traced(name)) {
      debugProfileBuildsEnabled = true;
      debugProfileLayoutsEnabled = true;
      debugProfilePaintsEnabled = true;
      try {
        final tl = await IntegrationTestWidgetsFlutterBinding.instance.traceTimeline(() async {
          await body();
          await _wait(settleMs);
        });
        debugProfileBuildsEnabled = false;
        debugProfileLayoutsEnabled = false;
        debugProfilePaintsEnabled = false;
        final events = <Map<String, dynamic>>[
          for (final e in tl.traceEvents ?? const []) e.json ?? const <String, dynamic>{},
        ];
        _aggregate(name, events);
        // Kadrma-kadr tahlil uchun (xostda): qaysi kadrda nima qimmat bo'lgan.
        final dir = _shotDir;
        if (dir != null) {
          try {
            File('${dir.path}/trace_$name.json').writeAsStringSync(jsonEncode(events), flush: true);
          } catch (_) {}
        }
      } finally {
        debugProfileBuildsEnabled = false;
        debugProfileLayoutsEnabled = false;
        debugProfilePaintsEnabled = false;
      }
    } else {
      await body();
      await _wait(settleMs);
    }
  } catch (e) {
    _say('DEVPERF_ERROR $name $e');
  }
  final elapsed = sw.elapsedMilliseconds;
  await _wait(400);
  SchedulerBinding.instance.removeTimingsCallback(collect);
  final s = _summary(timings, elapsed);
  _results[name] = s;
  _say('DEVPERF ${jsonEncode({'name': name, ...s})}');
}

/// Tinch turganda (hech kim tegmasa) ilova so'ragan kadrlar.
Future<void> _idle(String name, {int ms = 2500}) => _perf('$name.idle', () => _wait(ms), settleMs: 0);

// ── Barmoq ─────────────────────────────────────────────────────────────

/// Ekrandagi eng katta tik (yoki [horizontal]) surish maydoni.
Finder? _mainScrollable({bool horizontal = false, Finder? within}) {
  Element? best;
  var bestArea = 0.0;
  final finder = within == null
      ? find.byType(Scrollable)
      : find.descendant(of: within, matching: find.byType(Scrollable));
  for (final e in finder.evaluate()) {
    final w = e.widget as Scrollable;
    final isH = axisDirectionToAxis(w.axisDirection) == Axis.horizontal;
    if (isH != horizontal) continue;
    final box = e.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final area = box.size.width * box.size.height;
    if (area > bestArea) {
      bestArea = area;
      best = e;
    }
  }
  final pick = best;
  return pick == null ? null : find.byElementPredicate((e) => identical(e, pick));
}

/// Bitta barmoq harakati: [delta] ni [speed] (pt/s) tezlikda, har kadrda bir
/// qadam (60 Hz). [fling] — oxirida qo'yib yuboradi (inersiya bilan davom
/// etadi); aks holda barmoq to'xtab, keyin ko'tariladi.
Future<void> _stroke(WidgetTester tester, Offset from, Offset delta, {double speed = 1000, bool fling = false}) async {
  final g = await tester.startGesture(from);
  const dt = 16667;
  final steps = math.max(3, (delta.distance / speed * 60).round());
  final step = delta / steps.toDouble();
  var t = 0;
  for (var i = 0; i < steps; i++) {
    t += dt;
    await g.moveBy(step, timeStamp: Duration(microseconds: t));
    await tester.pump();
  }
  if (!fling) {
    await _wait(90);
    t += 90000;
  }
  await g.up(timeStamp: Duration(microseconds: t));
}

/// Sahifani sekin pastga (yoki [up] — tepaga) sudrash: [strokes] marta.
Future<void> _dragPage(WidgetTester tester, {int strokes = 3, bool up = false, double speed = 900}) async {
  for (var i = 0; i < strokes; i++) {
    final s = _mainScrollable();
    if (s == null) return;
    final r = tester.getRect(s);
    final x = r.center.dx;
    final h = math.min(r.height, 640.0);
    final top = r.top + math.max(80.0, r.height * 0.18);
    final bottom = math.min(r.bottom - 40, top + h * 0.7);
    final travel = _travel(tester, s, bottom - top, fingerDown: up);
    if (travel < 60) return;
    final from = up ? Offset(x, top) : Offset(x, top + travel);
    await _stroke(tester, from, Offset(0, up ? travel : -travel), speed: speed);
    await _wait(140);
  }
}

/// `DEVPERF_OLD_DRAGS=true` — avvalgi (2026-11-21 kechki) o'lchovdagidek: barmoq
/// yo'li cheklanmaydi (avvalgi natijalar bilan solishtirish uchun).
const _oldDrags = bool.fromEnvironment('DEVPERF_OLD_DRAGS');

/// Barmoq yo'li ro'yxat chetidan oshmasin: tepada barmoq bilan ortiqcha
/// tortish "tortib yangilash" ni ishga tushirib, sahifani qayta qurardi (oddiy
/// surishda bunday bo'lmaydi). [fingerDown] — barmoq pastga (oddiy ro'yxatda
/// tepaga qaytish, teskarisida — eskiroq xabarlar).
double _travel(WidgetTester tester, Finder scrollable, double wanted, {required bool fingerDown}) {
  if (_oldDrags) return wanted;
  final st = tester.state<ScrollableState>(scrollable);
  final p = st.position;
  if (!p.hasPixels || !p.hasContentDimensions) return wanted;
  final reverse = st.axisDirection == AxisDirection.up;
  final room = fingerDown != reverse ? p.pixels - p.minScrollExtent : p.maxScrollExtent - p.pixels;
  return math.min(wanted, room - 30);
}

/// Tez "fling"lar: [n] marta pastga, keyin [n] marta tepaga.
Future<void> _flingPage(WidgetTester tester, {int n = 2, double speed = 3200, int gapMs = 900}) async {
  for (final up in [false, true]) {
    for (var i = 0; i < n; i++) {
      final s = _mainScrollable();
      if (s == null) return;
      final r = tester.getRect(s);
      final x = r.center.dx;
      final a = r.top + math.max(90.0, r.height * 0.22);
      final b = math.min(r.bottom - 60, a + 420);
      final travel = _travel(tester, s, b - a, fingerDown: up);
      if (travel < 60) break;
      await _stroke(
        tester,
        Offset(x, up ? a : a + travel),
        Offset(0, up ? travel : -travel),
        speed: speed,
        fling: true,
      );
      await _wait(gapMs);
    }
  }
}

/// Gorizontal ro'yxatni chapga va o'ngga surish.
Future<void> _swipeRow(WidgetTester tester, Finder row, {int n = 2, double speed = 2200}) async {
  if (row.evaluate().isEmpty) return;
  final s = _mainScrollable(horizontal: true, within: row) ?? row;
  final r = tester.getRect(s.first);
  final y = r.center.dy;
  final left = r.left + r.width * 0.2;
  final right = r.left + r.width * 0.85;
  for (final back in [false, true]) {
    for (var i = 0; i < n; i++) {
      await _stroke(
        tester,
        Offset(back ? left : right, y),
        Offset(back ? right - left : left - right, 0),
        speed: speed,
        fling: true,
      );
      await _wait(700);
    }
  }
}

// ── Ekran rasmi ────────────────────────────────────────────────────────

const _itChannel = MethodChannel('plugins.flutter.io/integration_test');
Directory? _shotDir;

Future<void> _prepareShots() async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/device_perf');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
  _shotDir = dir;
  _say('DEVPERF_SHOTDIR ${dir.path}');
}

/// Tizim ekran rasmi (iOS: butun oyna — native pastki menyu ham).
Future<void> _shot(String name) async {
  _where = name;
  final dir = _shotDir;
  if (dir == null) return;
  try {
    // Nomi doim bir xil: plagin oxirgi rasmni xotirada saqlaydi (to'planmasin).
    final bytes = await _itChannel.invokeMethod<List<int>>('captureScreenshot', {'name': 'devperf'});
    if (bytes == null) return;
    await File('${dir.path}/$name.png').writeAsBytes(bytes, flush: true);
    _say('DEVPERF_SHOT $name ${bytes.length}');
  } catch (e) {
    _say('DEVPERF_SHOT_ERROR $name $e');
  }
  await _wait(250);
}

// ── Ilova ──────────────────────────────────────────────────────────────

/// Sinov davomida ekran o'chmasin (barmoq soxta — iOS avto-qulf taymerini
/// to'xtatmaydi): ilovaning o'z kanali (`CallDeviceBridge.keepScreenOn`).
Future<void> _keepAwake(bool on) async {
  try {
    await const MethodChannel('tezkor/call_device').invokeMethod<bool>('keepScreenOn', {'on': on});
  } catch (e) {
    _say('DEVPERF_KEEPAWAKE_ERROR $e');
  }
}

/// Telefondagi til va tema (faqat shu ikkisi) — Akhmad aka ko'radigan holat.
Future<Prefs> _prefs() async {
  String? locale;
  String? theme;
  try {
    final real = await SharedPreferences.getInstance();
    locale = real.getString('locale');
    theme = real.getString('theme_mode');
  } catch (_) {}
  final forced = const String.fromEnvironment('DEVPERF_LOCALE');
  final forcedTheme = const String.fromEnvironment('DEVPERF_THEME');
  _say('DEVPERF_PREFS locale=$locale theme=$theme forced=$forced/$forcedTheme');
  SharedPreferences.setMockInitialValues({
    'locale': forced.isNotEmpty ? forced : (locale ?? 'uz'),
    'theme_mode': forcedTheme.isNotEmpty ? forcedTheme : (theme ?? 'light'),
  });
  return Prefs.load();
}

List<Override> _safety(Prefs prefs) => [
  prefsProvider.overrideWithValue(prefs),
  introDoneProvider.overrideWith(_IntroDone.new),
  secureStoreProvider.overrideWithValue(_MemoryStore()),
  liveActivityProvider.overrideWithValue(LiveActivityService(enabled: false)),
  quickLaunchSyncProvider.overrideWith((ref) {}),
];

/// Flutter xatolari (debug'da — masalan, RenderFlex overflow) sinovni
/// to'xtatmasin: qisqacha logga (qaysi ssenariy, qaysi vidjet).
String _where = '';
final _seenErrors = <String>{};

FlutterExceptionHandler? _testHandler;

void _restoreErrors() {
  if (_testHandler != null) FlutterError.onError = _testHandler;
  _testHandler = null;
}

void _captureErrors() {
  _testHandler ??= FlutterError.onError;
  FlutterError.onError = (d) {
    var ex = '';
    try {
      ex = d.exceptionAsString().split('\n').first;
    } catch (_) {
      ex = d.exception.runtimeType.toString();
    }
    var at = '';
    try {
      at = d
          .toString()
          .split('\n')
          .where((l) => l.contains('file:///') || l.contains('package:tezkor_himoya_app/'))
          .take(3)
          .map((l) => l.trim())
          .join(' | ');
    } catch (_) {}
    final key = '$_where $ex $at';
    if (_seenErrors.add(key)) _say('FLUTTER_ERROR [$_where] $ex :: $at');
  };
}

/// `DEVPERF_NO_SEMANTICS=true` — platforma semantikani yoqqan bo'lsa ham (iOS
/// simulyatori doim yoqadi) ilova uni o'chiq deb biladi: ekran o'quvchisiz
/// oddiy telefondagidek o'lchash uchun. Telefonda — platformaning o'z qiymati.
const _noSemantics = bool.fromEnvironment('DEVPERF_NO_SEMANTICS');

/// Platformaning o'z semantika holati (sinov o'zgartirishidan oldin).
bool? _platformSemantics;

Future<ProviderContainer> _start(WidgetTester tester, List<Override> overrides) async {
  _platformSemantics ??= tester.platformDispatcher.semanticsEnabled;
  if (_noSemantics) tester.platformDispatcher.semanticsEnabledTestValue = false;
  await tester.pumpWidget(ProviderScope(retry: (_, _) => null, overrides: overrides, child: const TezkorHimoyaApp()));
  _captureErrors();
  _installGate();
  return ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
}

void _deviceInfo(WidgetTester tester) {
  final v = tester.view;
  final size = v.physicalSize / v.devicePixelRatio;
  final pd = SchedulerBinding.instance.platformDispatcher;
  _say(
    'DEVPERF_DEVICE logical=${size.width.toStringAsFixed(0)}x${size.height.toStringAsFixed(0)} '
    'dpr=${v.devicePixelRatio} pad=${(v.padding.top / v.devicePixelRatio).toStringAsFixed(0)}/'
    '${(v.padding.bottom / v.devicePixelRatio).toStringAsFixed(0)} '
    'textScale=${pd.textScaleFactor} bold=${pd.accessibilityFeatures.boldText} '
    'reduceMotion=${pd.accessibilityFeatures.reduceMotion} brightness=${pd.platformBrightness.name} '
    'refresh=${pd.views.first.display.refreshRate} semantics=$_platformSemantics '
    'semanticsNow=${pd.semanticsEnabled}',
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('device perf: mijoz', (tester) async {
    await initializeDateFormatting();
    await _prepareShots();
    await _keepAwake(true);
    final prefs = await _prefs();
    final container = await _start(tester, [
      ..._safety(prefs),
      ...basePreviewOverrides(),
      ...homePreviewOverrides(),
      ...lawyersPreviewOverrides(),
      ...urgentPreviewOverrides(),
      ...aiPreviewOverrides(),
      chatRepositoryProvider.overrideWith(
        (ref) => _BigChatRepository(me: ref.watch(sessionProvider.select((s) => s.user?.id ?? ''))),
      ),
      chatSocketFactoryProvider.overrideWith(
        (ref) => PreviewChatSocketFactory(me: ref.watch(sessionProvider.select((s) => s.user?.id ?? ''))),
      ),
      ...ordersPreviewOverrides(),
      ...documentsPreviewOverrides(),
      ...profilePreviewOverrides(),
      ...notificationsPreviewOverrides(),
      ...sosPreviewOverrides(),
    ]);
    _deviceInfo(tester);
    final router = container.read(routerProvider);
    Future<void> go(String path, {int settle = 2500}) async {
      router.go(path);
      await _wait(settle);
    }

    await _wait(2500);

    // 1) Bosh sahifa: bannerlar, AI maydoni, xizmatlar, yo'nalishlar, ishlar.
    if (_want('c_home')) {
      await go(Routes.clientHome, settle: 3000);
      await _shot('c01_home_top');
      await _idle('c_home');
      await _perf('c_home.first', () => _dragPage(tester, strokes: 2));
      await _shot('c01_home_mid');
      await _perf('c_home.first2', () => _dragPage(tester, strokes: 3));
      await _shot('c01_home_bottom');
      await _perf('c_home.fling', () => _flingPage(tester, n: 3));
      await _dragPage(tester, strokes: 6, up: true, speed: 2500);
      await _wait(800);
      // Huquqiy yo'nalishlar qatori (gorizontal).
      final row = find.byType(LegalAreasRow);
      if (row.evaluate().isNotEmpty) {
        await tester.ensureVisible(row);
        await _wait(900);
        await _shot('c01_home_areas');
        await _perf('c_home.areasRow', () => _swipeRow(tester, row));
      }
      await go(Routes.clientHome, settle: 600);
    }

    // 2) Xizmatlar tabi: kategoriyalar to'ri, keyin kategoriya xizmatlari ro'yxati.
    if (_want('c_services')) {
      await go(Routes.lawyersFiltered(view: 'areas'), settle: 3000);
      await _shot('c02_services_top');
      await _idle('c_services');
      await _perf('c_services.first', () => _dragPage(tester, strokes: 4));
      await _shot('c02_services_bottom');
      await _perf('c_services.fling', () => _flingPage(tester, n: 2));
      await go(Routes.lawyersFiltered(category: 'uy_joy_va_kochmas_mulk'), settle: 2500);
      await _shot('c02_services_category');
      await _perf('c_services.category', () async {
        await _dragPage(tester, strokes: 2);
        await _flingPage(tester, n: 1);
      });
      await go(Routes.lawyersFiltered(view: 'all'), settle: 2500);
      await _shot('c02_lawyers_all');
      await _perf('c_lawyers.all', () async {
        await _dragPage(tester, strokes: 3);
        await _flingPage(tester, n: 2);
      });
      await _shot('c02_lawyers_all_after');
    }

    // 3) Buyurtmalar ro'yxati.
    if (_want('c_orders')) {
      await go(Routes.orders, settle: 2500);
      await _shot('c03_orders_top');
      await _idle('c_orders');
      await _perf('c_orders.first', () => _dragPage(tester, strokes: 4));
      await _shot('c03_orders_bottom');
      await _perf('c_orders.fling', () => _flingPage(tester, n: 2));
      await go(Routes.order(ordersPreviewOrderId), settle: 2500);
      await _shot('c03_order_detail');
      await _perf('c_orders.detail', () async {
        await _dragPage(tester, strokes: 2);
        await _flingPage(tester, n: 1);
      });
    }

    // 4) AI tabi: qum halqasi + ro'yxat.
    if (_want('c_ai')) {
      await go(Routes.ai, settle: 5500);
      await _shot('c04_ai_top');
      await _idle('c_ai', ms: 3000);
      await _perf('c_ai.first', () async {
        await _dragPage(tester, strokes: 2);
        await _dragPage(tester, strokes: 2, up: true);
      });
      await _perf('c_ai.fling', () => _flingPage(tester, n: 2));
      await _shot('c04_ai_after');
    }

    // 5) Ko'p xabarli chat xonasi.
    if (_want('c_chat')) {
      await go(Routes.clientChat(_bigRoomId), settle: 3000);
      await _shot('c05_chat_bottom');
      await _idle('c_chat');
      // Teskari ro'yxat: barmoq pastga — eski xabarlar.
      await _perf('c_chat.first', () => _dragPage(tester, strokes: 5, up: true));
      await _shot('c05_chat_older');
      await _perf('c_chat.fling', () => _flingPage(tester, n: 3));
      await go(Routes.clientChats, settle: 2000);
      await _shot('c05_chats_list');
    }

    // 6) Dizayn uchun boshqa sahifalar (rasm + qisqa fling).
    if (_want('c_more')) {
      for (final (path, name) in [
        (Routes.clientProfile, 'c07_profile'),
        (Routes.urgent, 'c08_urgent'),
        (Routes.sos, 'c09_sos'),
        (Routes.notifications, 'c10_notifications'),
        (Routes.documents, 'c11_documents'),
        (Routes.serviceDetail(lawyersPreviewServiceId), 'c12_service_detail'),
      ]) {
        await go(path, settle: 2500);
        await _shot(name);
        await _perf('c_more.$name', () => _flingPage(tester, n: 1, gapMs: 700));
        await _shot('${name}_b');
      }
    }
    binding.reportData = {'perf': _results};
    tester.platformDispatcher.clearSemanticsEnabledTestValue();
    _restoreErrors();
    // Ekran o'quvchi yo'q telefondagidek: sinov o'zi semantika daraxtini yoqmaydi
    // (yoqilsa har kadrda +1–2 ms — oddiy foydalanuvchida bunday xarajat yo'q).
  }, semanticsEnabled: false);

  testWidgets('device perf: advokat', (tester) async {
    await initializeDateFormatting();
    final prefs = await _prefs();
    final container = await _start(tester, [
      ..._safety(prefs),
      ...sellerBasePreviewOverrides(),
      ...sellerCabinetPreviewOverrides(),
      ...sellerProfilePreviewOverrides(),
      ...sellerWorkPreviewOverrides(),
      ...chatPreviewOverrides(),
      ...profilePreviewOverrides(),
      ...notificationsPreviewOverrides(),
    ]);
    final router = container.read(routerProvider);
    Future<void> go(String path, {int settle = 2500}) async {
      router.go(path);
      await _wait(settle);
    }

    await _wait(2500);

    // 7) Advokat bosh sahifasi: AI maydoni, bo'limlar, ishlar, Natijalarim.
    if (_want('s_home')) {
      await go(Routes.cabinet, settle: 3000);
      await _shot('s01_home_top');
      await _idle('s_home');
      await _perf('s_home.first', () => _dragPage(tester, strokes: 2));
      await _shot('s01_home_mid');
      await _perf('s_home.first2', () => _dragPage(tester, strokes: 3));
      await _shot('s01_home_bottom');
      await _perf('s_home.fling', () => _flingPage(tester, n: 3));
    }

    // 8) Buyurtmalar tabi (Yangi / Faol / Yakunlangan).
    if (_want('s_orders')) {
      await go(Routes.sellerRequests, settle: 2500);
      await _shot('s02_orders_new');
      await _idle('s_orders');
      await _perf('s_orders.first', () => _dragPage(tester, strokes: 3));
      await _perf('s_orders.fling', () => _flingPage(tester, n: 2));
      await go(Routes.sellerRequestsAt(Routes.sectionActive), settle: 2500);
      await _shot('s02_orders_active');
      await _perf('s_orders.active', () async {
        await _dragPage(tester, strokes: 3);
        await _flingPage(tester, n: 2);
      });
      await _shot('s02_orders_active_b');
      await go(Routes.sellerRequestsAt(Routes.sectionDone), settle: 2000);
      await _shot('s02_orders_done');
    }

    // 9) Dizayn uchun: Xizmatlarim, Profil, chatlar.
    if (_want('s_more')) {
      for (final (path, name) in [
        (Routes.services, 's03_services'),
        (Routes.sellerProfile, 's04_profile'),
        (Routes.sellerChats, 's05_chats'),
        (Routes.sellerOrder(sellerWorkPreviewOrderId), 's06_order'),
      ]) {
        await go(path, settle: 2500);
        await _shot(name);
        await _perf('s_more.$name', () => _flingPage(tester, n: 1, gapMs: 700));
        await _shot('${name}_b');
      }
    }
    binding.reportData = {'perf': _results};
    await _keepAwake(false);
    _say('DEVPERF_DONE');
    tester.platformDispatcher.clearSemanticsEnabledTestValue();
    _restoreErrors();
  }, semanticsEnabled: false);
}
