// Advokatning jonli qisqa xabarlari (web `MarketWatcher`, sotuvchi tomoni):
// hodisalarni o'qish (to'g'ridan-to'g'ri va bildirishnoma ichida), xabar
// navbati — takrorsiz, bittadan, muddat ko'rsatilgandan sanaladi; ilova
// qulfi va kiruvchi qo'ng'iroq paytida kutadi; qayta biriktirish va tasdiq
// yangi buyurtma oynasi bilan takrorlanmaydi; qatlamda: tepadagi karta,
// bosilsa — buyurtma, o'sha buyurtma sahifasi ochiq bo'lsa — chiqmaydi;
// 320–430 pt × 4 til × matn ×1/1,3/2 — butun. Tarmoq yo'q.
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:fake_async/fake_async.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/ringing_call.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_event_toasts.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_alert_host.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_event_toast.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

class _Socket implements UserSocket {
  final frames = StreamController<Map<String, dynamic>>.broadcast(sync: true);
  int listeners = 0;

  @override
  Stream<Map<String, dynamic>> get events {
    listeners++;
    return frames.stream;
  }

  @override
  Stream<void> get reconnected => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session extends SessionController {
  _Session(this._initial);
  final SessionState _initial;

  @override
  SessionState build() => _initial;

  void put(SessionState s) => state = s;
}

SessionState _seller({String id = 'u-1', String role = 'advokat', bool limited = false, bool accept = true}) =>
    SessionState(
      status: AuthStatus.signedIn,
      user: AppUser.fromJson({'id': id, 'role': role, 'name': 'Dilshod Rahimov'}),
      policy: const RolePolicyState.off(),
      seller: SellerAccess.fromJson({
        'account_status': 'active',
        'limited_access': limited,
        'available_actions': {'accept_orders': accept},
      }),
    );

SessionState _client() => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson(const {'id': 'c-1', 'role': 'client', 'name': 'Mijoz'}),
  policy: const RolePolicyState.off(),
);

class _Flag extends Notifier<bool> {
  @override
  bool build() => false;

  void put(bool v) => state = v;
}

final _heldProvider = NotifierProvider<_Flag, bool>(_Flag.new);

/// Yangi buyurtma oynasi: holatini test beradi (oyna ko'rsatayotgan buyurtma).
class _Alerts extends NewOrderAlertController {
  @override
  NewOrderAlertState build() => NewOrderAlertState.idle;

  void put(NewOrderAlertState s) => state = s;
}

class _Queue extends Notifier<AnswerQueue> {
  @override
  AnswerQueue build() => AnswerQueue.empty;

  void put(AnswerQueue q) => state = q;
}

final _queueProvider = NotifierProvider<_Queue, AnswerQueue>(_Queue.new);

final _t0 = DateTime.utc(2026, 11, 23, 9);

Map<String, dynamic> _ev(String event, [Map<String, dynamic> extra = const {}]) => {
  'event': 'marketplace.$event',
  'order_id': 'o1',
  'work_id': 'MP-20261123-0601',
  'service_title': "Ajrashish bo'yicha maslahat",
  ...extra,
};

Map<String, dynamic> _note(String event, [Map<String, dynamic> data = const {}]) => {
  'event': 'notification.created',
  'notification': {
    'id': 'n-$event',
    'body': 'Xabar',
    'data': {'event': 'marketplace_$event', 'order_id': 'o1', 'work_id': 'MP-20261123-0601', ...data},
  },
};

class _Rig {
  _Rig(this.async, {SessionState? session}) {
    c = ProviderContainer(
      overrides: [
        userSocketProvider.overrideWithValue(socket),
        sessionProvider.overrideWith(() => _Session(session ?? _seller())),
        newOrderHeldProvider.overrideWith((ref) => ref.watch(_heldProvider)),
        newOrderAlertProvider.overrideWith(_Alerts.new),
        answerQueueProvider.overrideWith((ref, _) => ref.watch(_queueProvider)),
        sellerEventToastsProvider.overrideWith(() => SellerEventToastsController(now: () => now)),
      ],
      retry: (_, _) => null,
    );
    c.listen(sellerEventToastsProvider, (_, _) {});
    settle();
  }

  final FakeAsync async;
  final socket = _Socket();
  late final ProviderContainer c;

  DateTime get now => _t0.add(async.elapsed);
  SellerToastState get state => c.read(sellerEventToastsProvider);
  SellerEventToastsController get ctl => c.read(sellerEventToastsProvider.notifier);

  void settle([Duration d = Duration.zero]) {
    async.flushMicrotasks();
    async.elapse(d);
    async.flushMicrotasks();
  }

  void emit(Map<String, dynamic> ev) {
    socket.frames.add(ev);
    settle();
  }

  /// Host ko'rsatdi.
  void show() {
    final t = state.current;
    if (t != null) ctl.shown(t.key);
    settle();
  }

  void dispose() {
    c.dispose();
    settle();
  }
}

void main() {
  group('SellerEventSignal', () {
    SellerToastKind? kind(Map<String, dynamic> ev) => SellerEventSignal.of(ev)?.kind;

    test('bekor qilish so\'rovi: to\'g\'ridan-to\'g\'ri va bildirishnoma ichida — bir xil kalit', () {
      final a = SellerEventSignal.of(_ev('cancellation_review_created'))!;
      final b = SellerEventSignal.of(_note('cancellation_review_created'))!;
      expect(a.kind, SellerToastKind.reviewCreated);
      expect(b.kind, SellerToastKind.reviewCreated);
      expect(a.key, b.key);
      expect((a.orderId, a.workId, a.serviceTitle), ('o1', 'MP-20261123-0601', "Ajrashish bo'yicha maslahat"));
      expect(b.serviceTitle, isEmpty, reason: 'notification body is not a service name');
    });

    test('hisob-kitob va kelishuv hodisalari — advokatga xabar emas', () {
      for (final e in [
        'payout_paid',
        'payout_created',
        'negotiation_created',
        'negotiation_updated',
        'additional_payment_requested',
        'additional_payment_approved',
        'additional_payment_rejected',
        'refund_approved',
        'refund_processing',
      ]) {
        expect(kind(_ev(e)), isNull, reason: e);
        expect(kind(_note(e)), isNull, reason: e);
      }
    });

    test('shikoyat qarori: qayta bajarish, asossiz, boshqa', () {
      expect(kind(_ev('complaint_resolved', {'resolution': 'valid_rework'})), SellerToastKind.complaintRework);
      expect(kind(_note('complaint_resolved', {'action': 'full_refund'})), SellerToastKind.complaintOther);
      expect(kind(_ev('complaint_resolved', {'decision': 'invalid'})), SellerToastKind.complaintClosed);
      expect(kind(_ev('complaint_resolved', {'resolution': 'resolved'})), SellerToastKind.complaintClosed);
      expect(
        kind(
          _ev('complaint_resolved', {
            'complaint': {'resolution': 'VALID_REWORK'},
          }),
        ),
        SellerToastKind.complaintRework,
      );
      expect(kind(_ev('complaint_resolved')), SellerToastKind.complaintOther);
      expect(kind(_ev('complaint_created')), isNull);
    });

    test('bekor qilish so\'rovi: ko\'rib chiqilmoqda, qaror (natijasi bilan), muhokama', () {
      expect(kind(_ev('cancellation_review_created')), SellerToastKind.reviewCreated);
      for (final (out, k) in [
        ('continue', SellerToastKind.reviewContinue),
        ('cancel', SellerToastKind.reviewCancel),
        ('reassign', SellerToastKind.reviewReassign),
        ('new_price', SellerToastKind.reviewOther),
        ('something', SellerToastKind.reviewOther),
      ]) {
        expect(kind(_ev('cancellation_review_resolved', {'action': out})), k, reason: out);
      }
      // Qaror ichki obyektda va guruh chati bilan.
      final s = SellerEventSignal.of(
        _ev('cancellation_review_resolved', {
          'data': {
            'review': {'id': 'r1'},
            'resolution': {'action': 'continue', 'group_chat_room_id': 'g1'},
          },
        }),
      )!;
      expect(s.kind, SellerToastKind.reviewContinue);
      expect(s.groupChat, isTrue);
      expect(kind(_ev('cancellation_chat_created')), SellerToastKind.reviewChatOpened);
      expect(kind(_note('cancellation_chat_closed')), SellerToastKind.reviewChatClosed);
    });

    test('qayta biriktirish: boshlandi — xabar; qabul/rad/muddat — yo\'q', () {
      expect(kind(_ev('reassignment_started')), SellerToastKind.reassigned);
      for (final e in ['reassignment_accepted', 'reassignment_declined', 'reassignment_expired']) {
        expect(kind(_ev(e)), isNull, reason: e);
      }
    });

    test('tasdiqlangan buyurtma; boshqalar (yangi buyurtma oynasi, mijoz xabarlari) — yo\'q', () {
      expect(kind(_ev('order_paid')), SellerToastKind.orderReady);
      expect(kind(_ev('purchase_approved')), SellerToastKind.orderReady);
      expect(kind(_note('order_paid')), SellerToastKind.orderReady);
      expect(kind(_note('something_paid')), isNull, reason: 'notification: only the two exact names');
      for (final e in [
        'full_payment_paid',
        'order_accepted',
        'assignment_received',
        'assignment_deadline_soon',
        'order_completed',
        'order_started',
        'checklist_updated',
        'rule_accepted',
        'contact_started',
      ]) {
        expect(kind(_ev(e)), isNull, reason: e);
      }
      expect(kind(const {'event': 'secure_chat.message_created'}), isNull);
      expect(
        kind(const {
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'payment_paid'},
          },
        }),
        isNull,
      );
      expect(kind(const {}), isNull);
    });
  });

  group('SellerEventToastsController', () {
    test('mijoz va tasdiqlanmagan hisob — hech narsa, socket tinglanmaydi', () {
      fakeAsync((async) {
        final r = _Rig(async, session: _client());
        r.emit(_ev('cancellation_review_created'));
        expect(r.state, SellerToastState.idle);
        expect(r.socket.listeners, 0);
        r.dispose();
        final l = _Rig(async, session: _seller(limited: true));
        l.emit(_ev('cancellation_review_created'));
        expect(l.state.current, isNull);
        l.dispose();
      });
    });

    test('xabar — ko\'rsatilgandan 9 s keyin yopiladi; shikoyat qarori — 30 s', () {
      fakeAsync((async) {
        final r = _Rig(async);
        r.emit(_ev('cancellation_review_created'));
        expect(r.state.current?.kind, SellerToastKind.reviewCreated);
        // Host ko'rsatmaguncha muddat sanalmaydi.
        r.settle(const Duration(seconds: 20));
        expect(r.state.current, isNotNull);
        r.show();
        r.settle(SellerEventToastsController.shortFor - const Duration(milliseconds: 1));
        expect(r.state.current, isNotNull);
        r.settle(const Duration(milliseconds: 2));
        expect(r.state.current, isNull);

        r.emit(_ev('complaint_resolved', {'resolution': 'valid_rework', 'order_id': 'o2'}));
        r.show();
        r.settle(const Duration(seconds: 20));
        expect(r.state.current?.kind, SellerToastKind.complaintRework);
        r.settle(const Duration(seconds: 11));
        expect(r.state.current, isNull);
        r.dispose();
      });
    });

    test('takrorsiz: socket va bildirishnoma nusxasi — bitta; 20 s dan keyin — yana', () {
      fakeAsync((async) {
        final r = _Rig(async);
        r.emit(_ev('cancellation_review_created'));
        r.emit(_note('cancellation_review_created'));
        expect(r.state.queued, 0);
        r.settle(const Duration(seconds: 10));
        r.emit(_ev('cancellation_review_created'));
        expect(r.state.queued, 0, reason: 'within 20 s — not a new toast');
        r.settle(const Duration(seconds: 21));
        r.emit(_ev('cancellation_review_created'));
        expect(r.state.queued, 1);
        r.dispose();
      });
    });

    test('navbat: bittadan; yopilsa — keyingisi; 4 tadan oshsa eskisi tushadi', () {
      fakeAsync((async) {
        final r = _Rig(async);
        for (var i = 0; i < 6; i++) {
          r.emit(_ev('cancellation_review_created', {'order_id': 'o$i'}));
        }
        expect(r.state.current?.signal.orderId, 'o2', reason: 'the two oldest dropped');
        expect(r.state.queued, 3);
        r.ctl.dismiss(r.state.current!.key);
        r.settle();
        expect(r.state.current?.signal.orderId, 'o3');
        r.show();
        // Ko'rsatilayotgani navbat to'lsa ham tushmaydi.
        for (var i = 6; i < 10; i++) {
          r.emit(_ev('cancellation_review_created', {'order_id': 'o$i'}));
        }
        expect(r.state.current?.signal.orderId, 'o3');
        expect(r.state.queued, SellerEventToastsController.maxQueue - 1);
        r.dispose();
      });
    });

    test('ilova qulfi: kutadi, ochilgach chiqadi; ko\'rsatilayotgani — yashirinib, to\'liq muddat bilan qaytadi', () {
      fakeAsync((async) {
        final r = _Rig(async);
        r.c.read(_heldProvider.notifier).put(true);
        r.settle();
        r.emit(_ev('cancellation_chat_created'));
        expect(r.state.current, isNull);
        expect(r.state.queued, 0);
        r.c.read(_heldProvider.notifier).put(false);
        r.settle();
        expect(r.state.current?.kind, SellerToastKind.reviewChatOpened);
        r.show();
        r.settle(const Duration(seconds: 8));
        r.c.read(_heldProvider.notifier).put(true);
        r.settle(const Duration(seconds: 30));
        expect(r.state.current, isNull, reason: 'hidden, not expired');
        r.c.read(_heldProvider.notifier).put(false);
        r.settle();
        expect(r.state.current?.kind, SellerToastKind.reviewChatOpened);
        r.show();
        r.settle(const Duration(seconds: 8));
        expect(r.state.current, isNotNull, reason: 'a full 9 s again');
        r.settle(const Duration(seconds: 2));
        expect(r.state.current, isNull);
        r.dispose();
      });
    });

    test('kiruvchi qo\'ng\'iroq jiringlayotganda — kutadi, tugagach chiqadi', () {
      fakeAsync((async) {
        final r = _Rig(async);
        r.c.read(ringingCallIdProvider.notifier).set('call-1');
        r.settle();
        r.emit(_ev('cancellation_review_created'));
        expect(r.state.current, isNull);
        r.settle(const Duration(minutes: 1));
        r.c.read(ringingCallIdProvider.notifier).set(null);
        r.settle();
        expect(r.state.current?.kind, SellerToastKind.reviewCreated);
        r.dispose();
      });
    });

    test('qayta biriktirish va tasdiq: yangi buyurtma oynasi ko\'rsatsa — xabar yo\'q, aks holda 3 s dan keyin', () {
      fakeAsync((async) {
        final r = _Rig(async);
        // Buyurtma javob kutayotganlar navbatida — oyna ko'rsatadi.
        r.emit(_ev('reassignment_started', {'order_id': 'o7'}));
        expect(r.state.current, isNull, reason: 'waits for the queue');
        r.c
            .read(_queueProvider.notifier)
            .put(
              AnswerQueue(
                items: [
                  AnswerItem(
                    id: 'o7',
                    source: AnswerSource.assignment,
                    deadlineAt: _t0.add(const Duration(minutes: 30)),
                  ),
                ],
                at: _t0,
              ),
            );
        r.settle(SellerEventToastsController.settleFor);
        expect(r.state.current, isNull, reason: 'the new-order sheet covers it');
        // Oyna ko'rsatayotgan buyurtma.
        (r.c.read(newOrderAlertProvider.notifier) as _Alerts).put(
          NewOrderAlertState(
            current: NewOrderAlert(
              item: const AnswerItem(id: 'o8', source: AnswerSource.assignment),
              reason: NewOrderReason.arrived,
              at: _t0,
            ),
          ),
        );
        r.emit(_ev('order_paid', {'order_id': 'o8'}));
        r.settle(SellerEventToastsController.settleFor);
        expect(r.state.current, isNull);
        // Oynada ham, navbatda ham yo'q — xabar chiqadi.
        r.emit(_ev('reassignment_started', {'order_id': 'o9'}));
        r.settle(SellerEventToastsController.settleFor);
        expect(r.state.current?.kind, SellerToastKind.reassigned);
        r.dispose();
      });
    });

    test('javob bera olmaydigan advokat (accept_orders yo\'q): oyna yo\'q — qayta biriktirish darhol xabar', () {
      fakeAsync((async) {
        final r = _Rig(async, session: _seller(accept: false));
        r.emit(_ev('reassignment_started'));
        expect(r.state.current?.kind, SellerToastKind.reassigned);
        r.dispose();
      });
    });

    test('boshqa hisob bilan kirilsa — navbat tozalanadi', () {
      fakeAsync((async) {
        final r = _Rig(async);
        r.emit(_ev('cancellation_review_created'));
        expect(r.state.current, isNotNull);
        (r.c.read(sessionProvider.notifier) as _Session).put(_seller(id: 'u-2'));
        r.settle();
        expect(r.state.current, isNull);
        r.dispose();
      });
    });
  });

  group('qatlam (NewOrderAlertHost)', () {
    setUpAll(loadPreviewFonts);
    setUp(() => IconBadge.debugPhaseOverride = 0.3);
    tearDown(() => IconBadge.debugPhaseOverride = null);

    testWidgets('xabar tepada; bosilsa — buyurtma sahifasi; "×" — yopiladi', (tester) async {
      final h = await _Host.pump(tester);
      h.emit(_ev('cancellation_review_created'));
      await _frames(tester);
      final l = h.l;
      expect(find.byType(SellerEventToast), findsOneWidget);
      expect(find.text(l.sellerWorkToastReviewCreatedTitle), findsOneWidget);
      expect(find.text(l.sellerWorkToastReviewCreatedText), findsOneWidget);
      expect(find.text("«Ajrashish bo'yicha maslahat»"), findsOneWidget);
      expect(tester.getRect(find.byType(SellerEventToast)).top, lessThan(80));
      await tester.tap(find.byKey(const ValueKey('seller-toast-reviewCreated')));
      await _frames(tester);
      expect(find.text('page:order:o1'), findsOneWidget);
      expect(find.byType(SellerEventToast), findsNothing);

      h.emit(_ev('cancellation_chat_created', {'order_id': 'o2'}));
      await _frames(tester);
      expect(find.text(l.sellerWorkToastChatOpenedTitle), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('seller-toast-close')));
      await _frames(tester);
      expect(find.byType(SellerEventToast), findsNothing);
      expect(find.text('page:order:o1'), findsOneWidget, reason: '"×" does not navigate');
      await _close(tester);
    });

    testWidgets('o\'sha buyurtma sahifasi ochiq — xabar chiqmaydi (sahifa o\'zi yangilanadi)', (tester) async {
      final h = await _Host.pump(tester, initial: '/s/requests/orders/o1');
      h.emit(_ev('complaint_resolved', {'resolution': 'valid_rework'}));
      await _frames(tester);
      expect(find.byType(SellerEventToast), findsNothing);
      expect(h.container.read(sellerEventToastsProvider).current, isNull);
      // Boshqa buyurtmaniki — chiqadi.
      h.emit(_ev('complaint_resolved', {'resolution': 'valid_rework', 'order_id': 'o5'}));
      await _frames(tester);
      expect(find.byType(SellerEventToast), findsOneWidget);
      await _close(tester);
    });

    testWidgets('hamma xabar turlari: 320–430 pt × 4 til × matn ×1/1,3/2 — butun, so\'z bo\'linmaydi', (tester) async {
      for (final width in const [320.0, 375.0, 393.0, 430.0]) {
        for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
          for (final scale in const [1.0, 1.3, 2.0]) {
            final where = 'all $width/$lang/×$scale';
            tester.view.physicalSize = Size(width * 3, 9000 * 3);
            tester.view.devicePixelRatio = 3;
            final locale = previewLocale(lang);
            await initializeDateFormatting();
            Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: scale == 2.0 ? ThemeMode.dark : ThemeMode.light,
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
                home: const _AllToasts(),
              ),
            );
            await tester.pump();
            expect(find.byType(SellerEventToast), findsNWidgets(SellerToastKind.values.length), reason: where);
            _expectWhole(tester, where);
          }
        }
      }
      Intl.defaultLocale = null;
      tester.view.reset();
      await _close(tester);
    });

    testWidgets('320–430 pt × 4 til × matn ×1/1,3/2 — butun, "×" ≥ 48 pt', (tester) async {
      for (final width in const [320.0, 375.0, 393.0, 430.0]) {
        for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
          for (final scale in const [1.0, 1.3, 2.0]) {
            final where = '$width/$lang/×$scale';
            final h = await _Host.pump(tester, width: width, lang: lang, scale: scale, dark: scale == 2.0);
            h.emit(
              _ev('cancellation_review_resolved', {
                'action': 'continue',
                'group_chat_room_id': 'g1',
                'service_title': "Mehnat nizolari bo'yicha sudda vakillik va hujjatlarni tayyorlash",
              }),
            );
            await _frames(tester);
            expect(find.byType(SellerEventToast), findsOneWidget, reason: where);
            _expectWhole(tester, where);
            final close = tester.getSize(find.byKey(const ValueKey('seller-toast-close')));
            expect(close.height, greaterThanOrEqualTo(48), reason: where);
            final r = tester.getRect(find.byType(SellerEventToast));
            expect(r.left, greaterThanOrEqualTo(0), reason: where);
            expect(r.right, lessThanOrEqualTo(width), reason: where);
            await _close(tester);
          }
        }
      }
    });
  });
}

/// Hamma xabar turlari ustma-ust (xizmat nomi bilan, ish raqami bilan va
/// guruh chati bilan) — kartaning o'zi, qatlamsiz.
class _AllToasts extends StatelessWidget {
  const _AllToasts();

  @override
  Widget build(BuildContext context) {
    final toasts = [
      for (final k in SellerToastKind.values)
        SellerToast(
          signal: SellerEventSignal(
            kind: k,
            orderId: 'o1',
            workId: 'MP-20261123-0601',
            serviceTitle: k.index.isEven ? "Mehnat nizolari bo'yicha sudda vakillik va hujjatlarni tayyorlash" : '',
            groupChat: k.reviewDecision,
          ),
          at: _t0,
          serial: k.index,
        ),
    ];
    // Surilmaydigan ustun: hamma karta quriladi va tekshiriladi.
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final t in toasts) ...[
              SellerEventToast(toast: t, onTap: () {}, onClose: () {}),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('page:$name')));
}

class _Host {
  _Host(this.socket, this.container, this.l);

  final _Socket socket;
  final ProviderContainer container;
  final AppLocalizations l;

  void emit(Map<String, dynamic> ev) => socket.frames.add(ev);

  static Future<_Host> pump(
    WidgetTester tester, {
    String initial = '/home',
    double width = 393,
    String lang = 'uz',
    double scale = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = Size(width * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final locale = previewLocale(lang);
    await initializeDateFormatting();
    Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
    addTearDown(() => Intl.defaultLocale = null);
    final socket = _Socket();
    final nav = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: nav,
      initialLocation: initial,
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const _Page('home')),
        GoRoute(path: '/s/requests/orders/:id', builder: (_, s) => _Page('order:${s.pathParameters['id']}')),
        GoRoute(path: '/s/requests', builder: (_, s) => _Page('requests:${s.uri.query}')),
        GoRoute(path: '/s/money', builder: (_, _) => const _Page('money')),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        userSocketProvider.overrideWithValue(socket),
        sessionProvider.overrideWith(() => _Session(_seller())),
        newOrderHeldProvider.overrideWithValue(false),
        newOrderAlertProvider.overrideWith(_Alerts.new),
        answerQueueProvider.overrideWith((ref, _) => AnswerQueue.empty),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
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
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 47)),
            child: NewOrderAlertHost(navigatorKey: nav, child: child!),
          ),
        ),
      ),
    );
    await _frames(tester);
    final l = await AppLocalizations.delegate.load(locale);
    return _Host(socket, container, l);
  }
}

Future<void> _frames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan, "…" yo'q, hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has "…"');
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}
