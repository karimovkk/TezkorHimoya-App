// Live Activity (Dynamic Island, ekran qulfi, Apple Watch / CarPlay) dizayn
// sayohati, iOS 16.2+ simulyatori (Dynamic Island'li iPhone; rejalashtirish —
// iOS 26+):
//
//   tool/design_tour.sh integration_test/live_activity_tour_test.dart img-live
//
// 1. Har namuna uchun ko'rinishlar PNG qilinadi (ekran qulfi oddiy va AOD,
//    ixcham — oddiy va iOS 27 tor, minimal, Apple Watch `.small`,
//    kengaytirilgan orol maketi) — `PREVIEW:` qatorlarida yo'l.
// 2. Haqiqiy Live Activity'lar ochiladi, ilova fonga o'tkaziladi va
//    tizimning orolidan rasm olinadi; fonda yangilanish (alert) yuborilib
//    kengaygan orol ham olinadi ("+2" raqami aylanadi, sarlavha suriladi).
// 3. iOS 26+: rejalashtirilgan Live Activity — ilova fonda, tizim o'zi
//    ochadi (alert bilan).
//
// Namunalar faqat shu testda (soxta ism va raqamlar), tarmoq yo'q.
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

const _appName = 'Tezkor Himoya';
const _urgentSteps = ['Yuborildi', 'Qabul qilindi', 'Maslahat', 'Yakunlandi'];
const _supportSteps = ['Yuborildi', 'Operator ulandi', 'Hal qilindi'];
const _orderSteps = ["So'rov", 'Qabul', 'Jarayonda', 'Natija'];

LiveHeader _urgent(String id, {List<LiveAction> actions = const []}) => LiveHeader(
  kind: LiveKind.urgent,
  refId: id,
  appName: _appName,
  headline: 'Tezkor advokat',
  steps: _urgentSteps,
  route: '/c/urgent/requests/$id',
  staleText: 'Uchrashuv vaqti keldi',
  actions: actions,
);

LiveHeader _call(String id, {String headline = "Qo'ng'iroq"}) =>
    LiveHeader(kind: LiveKind.call, refId: id, appName: _appName, headline: headline, staleText: "Qo'ng'iroq uzildi");

LiveHeader _deadline(String id, {bool action = false}) => LiveHeader(
  kind: LiveKind.deadline,
  refId: id,
  appName: _appName,
  headline: 'Javob muddati',
  route: '/s/requests/orders/$id',
  staleText: 'Javob muddati tugadi',
  actions: [if (action) LiveAction(label: 'Javob berish', route: '/s/requests/orders/$id')],
);

LiveHeader _support(String id) =>
    LiveHeader(kind: LiveKind.support, refId: id, appName: _appName, headline: 'Yordam', steps: _supportSteps);

LiveHeader _order(String id, {bool steps = true}) => LiveHeader(
  kind: LiveKind.order,
  refId: id,
  appName: _appName,
  headline: 'Buyurtma',
  steps: steps ? _orderSteps : const [],
  route: '/c/orders/$id',
  staleText: 'Boshqa mutaxassis tanlanmoqda',
  actions: [LiveAction(label: 'Buyurtmani ochish', route: '/c/orders/$id')],
);

LiveHeader _duty(String id) => LiveHeader(
  kind: LiveKind.duty,
  refId: id,
  appName: _appName,
  headline: "Tezkor so'rov",
  route: '/s/requests/urgent/$id',
  staleText: 'Uchrashuv vaqti keldi',
  actions: [LiveAction(label: 'Kirish', route: '/s/requests/urgent/$id')],
);

LiveHeader _delivery(String id) => LiveHeader(
  kind: LiveKind.delivery,
  refId: id,
  appName: _appName,
  headline: 'Topshirish muddati',
  route: '/s/requests/orders/$id',
  staleText: "Topshirish muddati o'tdi",
  actions: [LiveAction(label: 'Ishni ochish', route: '/s/requests/orders/$id')],
);

typedef _Sample = (String, LiveHeader, LiveContent, bool);

List<_Sample> _samples(DateTime now) {
  DateTime ago(int s) => now.subtract(Duration(seconds: s));
  DateTime ahead(int s) => now.add(Duration(seconds: s));
  return [
    (
      'urgent_1_searching',
      _urgent('u1'),
      LiveContent(
        phase: 'searching',
        title: 'Advokat qidirilmoqda',
        subtitle: "So'rovingiz navbatchi advokatlarga yuborildi",
        startedAt: ago(134),
        step: 0,
        timerLabel: 'kutilmoqda',
      ),
      false,
    ),
    (
      'urgent_2_assigned',
      _urgent('u1'),
      const LiveContent(
        phase: 'assigned',
        title: 'Advokat biriktirildi',
        subtitle: "Dilnoza Rahimova tez orada bog'lanadi",
        person: 'Dilnoza Rahimova',
        step: 1,
      ),
      false,
    ),
    (
      'urgent_3_scheduled',
      _urgent(
        'u1',
        actions: [const LiveAction(label: 'Kirish', route: '/c/urgent/requests/u1')],
      ),
      LiveContent(
        phase: 'scheduled',
        title: 'Uchrashuv 14:30 da',
        subtitle: 'Dilnoza Rahimova bilan video uchrashuv',
        person: 'Dilnoza Rahimova',
        endsAt: ahead(1490),
        step: 1,
        timerLabel: 'qoldi',
      ),
      false,
    ),
    (
      'urgent_4_time_came',
      _urgent(
        'u1',
        actions: [const LiveAction(label: 'Kirish', route: '/c/urgent/requests/u1')],
      ),
      LiveContent(
        phase: 'scheduled',
        title: 'Uchrashuv 14:30 da',
        subtitle: 'Dilnoza Rahimova bilan video uchrashuv',
        person: 'Dilnoza Rahimova',
        endsAt: ago(20),
        step: 1,
        timerLabel: 'qoldi',
      ),
      true,
    ),
    (
      'urgent_5_live',
      _urgent('u1'),
      LiveContent(
        phase: 'live',
        title: 'Maslahat davom etmoqda',
        subtitle: 'Dilnoza Rahimova',
        person: 'Dilnoza Rahimova',
        startedAt: ago(723),
        step: 2,
      ),
      false,
    ),
    (
      'urgent_6_done',
      _urgent('u1'),
      const LiveContent(
        phase: 'done',
        title: 'Maslahat yakunlandi',
        subtitle: 'Advokatni baholashni unutmang',
        step: 3,
      ),
      false,
    ),
    (
      'call_1_live',
      _call('c1'),
      LiveContent(
        phase: 'live',
        title: 'Dilnoza Rahimova',
        subtitle: "Audio qo'ng'iroq",
        person: 'Dilnoza Rahimova',
        startedAt: ago(252),
      ),
      false,
    ),
    (
      'call_2_muted',
      _call('c1'),
      LiveContent(
        phase: 'live',
        title: 'Dilnoza Rahimova',
        subtitle: "Mikrofon o'chiq",
        person: 'Dilnoza Rahimova',
        startedAt: ago(280),
        muted: true,
      ),
      false,
    ),
    (
      'call_3_ringing',
      _call('c2'),
      const LiveContent(
        phase: 'ringing',
        title: 'Akmal Yusupov',
        subtitle: "Video qo'ng'iroq",
        person: 'Akmal Yusupov',
        badge: 'Chaqirilmoqda',
        video: true,
      ),
      false,
    ),
    (
      'call_4_dropped',
      _call('c1'),
      LiveContent(
        phase: 'live',
        title: 'Dilnoza Rahimova',
        subtitle: "Audio qo'ng'iroq",
        person: 'Dilnoza Rahimova',
        startedAt: ago(600),
      ),
      true,
    ),
    (
      'call_5_paused',
      _call('c3', headline: 'Uchrashuv'),
      LiveContent(
        phase: 'live',
        title: 'Huquqiy maslahat',
        subtitle: "To'xtatildi",
        person: 'Dilnoza Rahimova',
        startedAt: ago(900),
        endsAt: ahead(760),
        timerLabel: 'qoldi',
        pausedAt: ago(40),
      ),
      false,
    ),
    (
      // Vaqti cheklangan uchrashuv (w1-calls, 2026-11-23): teskari sanoq.
      'call_6_timed',
      _call('c4', headline: 'Uchrashuv'),
      LiveContent(
        phase: 'live',
        title: 'Aziz Karimov',
        subtitle: "Audio qo'ng'iroq",
        person: 'Aziz Karimov',
        startedAt: ago(1500),
        endsAt: ahead(754),
        timerLabel: 'qoldi',
      ),
      false,
    ),
    (
      'deadline_1_waiting',
      _deadline('o1'),
      LiveContent(
        phase: DeadlineLivePhase.waiting,
        title: 'Buyurtmaga javob bering',
        subtitle: 'Mehnat shartnomasini tekshirish',
        startedAt: ago(1500),
        endsAt: ahead(297),
        timerLabel: 'qoldi',
      ),
      false,
    ),
    (
      'deadline_2_plus2',
      _deadline('o1', action: true),
      LiveContent(
        phase: DeadlineLivePhase.waiting,
        title: 'Buyurtmaga javob bering',
        subtitle: 'Mehnat shartnomasini tekshirish',
        startedAt: ago(300),
        endsAt: ahead(1499),
        timerLabel: 'qoldi',
        count: 2,
        countLabel: '+2 buyurtma',
      ),
      false,
    ),
    (
      'deadline_3_expired',
      _deadline('o1', action: true),
      LiveContent(
        phase: DeadlineLivePhase.waiting,
        title: 'Buyurtmaga javob bering',
        subtitle: 'Mehnat shartnomasini tekshirish',
        startedAt: ago(1860),
        endsAt: ago(60),
        timerLabel: 'qoldi',
      ),
      true,
    ),
    (
      'deadline_4_accepted',
      _deadline('o1'),
      const LiveContent(
        phase: DeadlineLivePhase.accepted,
        title: 'Qabul qilindi',
        subtitle: 'Mehnat shartnomasini tekshirish',
      ),
      false,
    ),
    (
      'support_1_waiting',
      _support('s1'),
      LiveContent(
        phase: 'waiting',
        title: 'Operator kutilmoqda',
        subtitle: 'SUP-0012 · murojaatingiz navbatda',
        startedAt: ago(65),
        step: 0,
        timerLabel: 'kutilmoqda',
      ),
      false,
    ),
    (
      'support_2_replied',
      _support('s1'),
      const LiveContent(
        phase: 'replied',
        title: 'Operator javob berdi',
        subtitle: 'Nodira Karimova · SUP-0012',
        person: 'Nodira Karimova',
        count: 2,
        step: 1,
      ),
      false,
    ),
    (
      'order_1_awaiting',
      _order('o7'),
      LiveContent(
        phase: OrderLivePhase.awaiting,
        title: 'Mutaxassis javobi kutilmoqda',
        subtitle: 'Mehnat shartnomasini tekshirish',
        startedAt: ago(480),
        endsAt: ahead(1320),
        step: 1,
        timerLabel: 'qoldi',
      ),
      false,
    ),
    (
      'order_2_accepted',
      _order('o7'),
      const LiveContent(
        phase: OrderLivePhase.accepted,
        title: 'Mutaxassis qabul qildi',
        subtitle: 'Dilnoza Rahimova · ish boshlanmoqda',
        person: 'Dilnoza Rahimova',
        step: 2,
      ),
      false,
    ),
    (
      'order_3_reassign',
      _order('o7'),
      LiveContent(
        phase: OrderLivePhase.awaiting,
        title: 'Mutaxassis javobi kutilmoqda',
        subtitle: 'Mehnat shartnomasini tekshirish',
        startedAt: ago(1830),
        endsAt: ago(30),
        step: 1,
        timerLabel: 'qoldi',
      ),
      true,
    ),
    (
      'order_4_rate',
      _order('o7', steps: false),
      LiveContent(
        phase: OrderLivePhase.rate,
        title: 'Ishni baholang',
        subtitle: 'Dilnoza Rahimova · Mehnat shartnomasi',
        startedAt: ago(300),
        endsAt: ahead(600),
        timerLabel: 'qoldi',
      ),
      false,
    ),
    (
      'duty_1_scheduled',
      _duty('d1'),
      LiveContent(
        phase: DutyLivePhase.scheduled,
        title: 'Uchrashuv 14:30 da',
        subtitle: "YTH bo'yicha konsultatsiya",
        startedAt: ago(60),
        endsAt: ahead(540),
        timerLabel: 'qoldi',
      ),
      false,
    ),
    (
      'duty_2_waiting',
      _duty('d1'),
      LiveContent(
        phase: DutyLivePhase.waiting,
        title: 'Mijoz xonada kutmoqda',
        subtitle: "YTH bo'yicha konsultatsiya",
        startedAt: ago(72),
        timerLabel: 'kutmoqda',
      ),
      false,
    ),
    (
      'duty_3_time_came',
      _duty('d1'),
      LiveContent(
        phase: DutyLivePhase.scheduled,
        title: 'Uchrashuv 14:30 da',
        subtitle: "YTH bo'yicha konsultatsiya",
        startedAt: ago(660),
        endsAt: ago(60),
        timerLabel: 'qoldi',
        count: 1,
        countLabel: "+1 so'rov",
      ),
      true,
    ),
    (
      'delivery_1_working',
      _delivery('w1'),
      LiveContent(
        phase: DeliveryLivePhase.working,
        title: 'Natijani topshiring',
        subtitle: "Da'vo arizasini tayyorlash",
        startedAt: ago(1070),
        endsAt: ahead(6130),
        timerLabel: 'qoldi',
      ),
      false,
    ),
    (
      'delivery_2_overdue',
      _delivery('w1'),
      LiveContent(
        phase: DeliveryLivePhase.working,
        title: 'Natijani topshiring',
        subtitle: "Da'vo arizasini tayyorlash",
        startedAt: ago(7300),
        endsAt: ago(100),
        timerLabel: 'qoldi',
      ),
      true,
    ),
  ];
}

Map<String, Object?> _sample(String name, LiveHeader h, LiveContent c, bool stale) => {
  'name': name,
  'attributes': h.toMap(),
  'state': c.toMap(),
  'isStale': stale,
};

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('Live Activity dizayni', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Live Activity'))),
      ),
    );
    const ch = MethodChannel('tezkor/live_activity');
    final la = LiveActivityService();
    await la.endAll();
    final now = DateTime.now();
    final samples = _samples(now);
    _Sample named(String name) => samples.firstWhere((s) => s.$1 == name);

    // 1. Ko'rinishlar rasmi.
    final paths = await ch.invokeListMethod<String>('debugRenderPreviews', {
      'samples': [for (final (n, h, c, s) in samples) _sample(n, h, c, s)],
    });
    for (final p in paths ?? const <String>[]) {
      _say('PREVIEW:$p');
    }
    _say('PULL:32_live_activity/maket');
    await _wait(2500);
    _say('SUPPORTED:${await la.supported()} SCHEDULE:${await la.scheduleSupported()}');

    // 2. Haqiqiy orol (SHOTB — kamera kesimi atrofi ham rasmga tushadi).
    Future<void> island(String name, _Sample first, _Sample next, LiveAlert alert, int n) async {
      await la.endAll();
      await _wait(600);
      final shown = await la.show(first.$2, first.$3, relevance: 50, staleAt: first.$3.endsAt);
      _say('SHOW:$name:$shown:${la.lastError?.name ?? '-'}');
      await _wait(800);
      await ch.invokeMethod<void>('debugBackgroundWindow');
      _say('HOME:$n');
      await _wait(3200);
      _say('SHOTB:32_live_activity/${name}_1_compact');
      await _wait(1500);
      await la.update(next.$2.kind, next.$2.refId, next.$3, alert: alert, staleAt: next.$3.endsAt);
      await _wait(900);
      _say('SHOTB:32_live_activity/${name}_2_expanded');
      await _wait(6000);
      _say('SHOTB:32_live_activity/${name}_3_compact');
      await _wait(1200);
      _say('APP:$n');
      await _wait(2500);
    }

    await island(
      'a_urgent',
      named('urgent_1_searching'),
      named('urgent_2_assigned'),
      const LiveAlert(title: 'Advokat biriktirildi', body: 'Dilnoza Rahimova'),
      1,
    );
    await island(
      'b_call',
      named('call_1_live'),
      named('call_2_muted'),
      const LiveAlert(title: "Qo'ng'iroq", body: "Mikrofon o'chiq"),
      2,
    );
    // Uchrashuv: teskari sanoq, keyin pauza (sanoq qotadi, belgi — pauza).
    await island(
      'b_call_timed',
      named('call_6_timed'),
      named('call_5_paused'),
      const LiveAlert(title: 'Uchrashuv', body: "To'xtatildi"),
      2,
    );
    // "+2": raqam aylanadi, halqa ixcham orolda ham.
    final plus = named('deadline_2_plus2');
    final plus3 = (
      plus.$1,
      plus.$2,
      LiveContent(
        phase: plus.$3.phase,
        title: plus.$3.title,
        subtitle: plus.$3.subtitle,
        startedAt: plus.$3.startedAt,
        endsAt: plus.$3.endsAt,
        timerLabel: plus.$3.timerLabel,
        count: 3,
        countLabel: '+3 buyurtma',
      ),
      false,
    );
    await island(
      'c_deadline',
      plus,
      plus3,
      const LiveAlert(title: 'Yangi buyurtma', body: 'Mehnat shartnomasini tekshirish'),
      3,
    );
    await island(
      'd_support',
      named('support_1_waiting'),
      named('support_2_replied'),
      const LiveAlert(title: 'Operator javob berdi', body: 'Nodira Karimova'),
      4,
    );
    await island(
      'e_order',
      named('order_1_awaiting'),
      named('order_2_accepted'),
      const LiveAlert(title: 'Mutaxassis qabul qildi', body: 'Dilnoza Rahimova'),
      5,
    );
    await island(
      'f_duty',
      named('duty_1_scheduled'),
      named('duty_2_waiting'),
      const LiveAlert(title: 'Mijoz xonada kutmoqda', body: "YTH bo'yicha konsultatsiya"),
      6,
    );

    // 3. iOS 26+: rejalashtirilgan ochilish — ilova fonda, push'siz.
    if (await la.scheduleSupported()) {
      await la.endAll();
      await _wait(600);
      final d = named('delivery_1_working');
      final ok = await la.schedule(
        d.$2,
        d.$3,
        startAt: DateTime.now().add(const Duration(seconds: 12)),
        alert: const LiveAlert(title: 'Topshirishga 2 soat qoldi', body: "Da'vo arizasini tayyorlash"),
        staleAt: d.$3.endsAt,
      );
      _say('SCHEDULED:$ok:${la.lastError?.name ?? '-'}');
      final pending = await la.activities();
      _say('PENDING:${pending.map((a) => '${a.kind.name}:${a.refId}:${a.state.name}').join(',')}');
      await ch.invokeMethod<void>('debugBackgroundWindow');
      _say('HOME:7');
      await _wait(14000);
      _say('SHOTB:32_live_activity/g_scheduled_1_started');
      await _wait(6000);
      _say('SHOTB:32_live_activity/g_scheduled_2_compact');
      await _wait(1200);
      _say('APP:7');
      await _wait(2500);
    }
    await la.endAll();
  });
}
