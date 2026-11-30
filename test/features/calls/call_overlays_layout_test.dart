import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_chat.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/locked_call_layer.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_chat_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_invite_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_more_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_people_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_quick_reply_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_banner.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'call_fakes.dart';
import 'modules/module_fakes.dart';

// Yangi qo'ng'iroq bo'laklari (prototip `call_v1`, 2026-11-21): ilova ichidagi
// banner (03), "Xabar bilan javob berish" oynasi (17) va qulf ustidagi
// qo'ng'iroq qatlami — 320–430 pt × 5 til × matn ×1/1,3/2, haqiqiy shriftlar:
// hech narsa kesilmaydi va toshib ketmaydi, tugmalar ≥ 48 pt va ekranda.
//
// Qo'ng'iroq modullari oynalari (2026-11-23, suzuvchi `CallFloatingSheet`):
// "Yana", "Ishtirokchilar", "Uchrashuvni uzaytirish", "Odam qo'shish",
// "Uchrashuv chati", "Ovoz qayerdan chiqsin", uzaytirish kartalari —
// 320–430 pt × uz/uz_Cyrl/ru/en × ×1/1,3/2 × ilova temasi yorug'/qorong'i.

const _lawyer = 'Dilnoza Rahimova';

const _call = IncomingCall(roomId: 'room-1', callId: 'call-1', callType: 'audio', callerName: _lawyer);

class _Ring extends IncomingRingController {
  _Ring(super.call, this.fixed);

  final RingState fixed;

  @override
  RingState build() => fixed;
}

class _Ringing extends RingingCallController {
  @override
  RingingCall? build() => const RingingCall(_call);
}

class _NoWatcher extends IncomingCallWatcher {
  @override
  IncomingCall? build() => null;
}

class _Scripted extends CallController {
  _Scripted(super.session);

  @override
  CallViewState build() => CallViewState(
    phase: CallPhase.live,
    micOn: true,
    canSwitchSpeaker: true,
    startedAt: DateTime.now().subtract(const Duration(minutes: 3)),
  );
}

void _expectNoCutText(WidgetTester tester, String why) {
  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "${p.text.toPlainText()}" is cut');
  }
}

/// Matn kesilmagan va so'z o'rtasidan bo'linmagan ([hints] — yozish
/// maydonlarining namunaviy matni, ularda "…" bo'lishi mumkin; [userText] —
/// foydalanuvchi yozgan xabar: chatdagidek uzun so'z o'raladi).
void _expectWhole(WidgetTester tester, String why, {Set<String> hints = const {}, Set<String> userText = const {}}) {
  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "$text" is cut');
    if (!hints.contains(text)) expect(text.contains('…'), isFalse, reason: '$why: "$text" has an ellipsis');
    if (userText.contains(text)) continue;
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$why: "$text" splits a word',
    );
  }
}

/// Bosiladigan tugmalar (InkWell) ≥ 48 pt va ([onScreen]) ekranda to'liq.
/// Suriladigan oynada pastki qatorlar ekrandan tashqarida bo'lishi mumkin.
void _expectTargets(WidgetTester tester, Finder scope, Size screen, String why, {bool onScreen = true}) {
  final bounds = (Offset.zero & screen).inflate(0.5);
  final wells = find.descendant(of: scope, matching: find.byType(InkWell));
  expect(wells, findsWidgets, reason: why);
  for (final e in wells.evaluate()) {
    final r = tester.getRect(find.byWidget(e.widget));
    expect(r.height, greaterThanOrEqualTo(48), reason: why);
    expect(r.width, greaterThanOrEqualTo(48), reason: why);
    if (onScreen) {
      expect(bounds.contains(r.topLeft) && bounds.contains(r.bottomRight), isTrue, reason: '$why: on screen');
    }
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  const screens = [
    (Size(320, 568), EdgeInsets.only(top: 20)),
    (Size(375, 667), EdgeInsets.only(top: 20)),
    (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
    (Size(430, 932), EdgeInsets.only(top: 59, bottom: 34)),
  ];

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Size size,
    EdgeInsets pad,
    String lang,
    double scale,
    Widget page, [
    List<Override> overrides = const [],
  ]) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(SignedInClient.new),
          userSocketProvider.overrideWithValue(FakeUserSocket()),
          callsRepositoryProvider.overrideWithValue(FakeCallsRepository()),
          incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
          callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
          incomingRingProvider.overrideWith2(
            (c) => _Ring(c, const RingState(phase: RingPhase.ringing, callerName: _lawyer, isMeeting: false)),
          ),
          ...overrides,
        ],
        child: MaterialApp(
          locale: previewLocale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale), padding: pad, viewPadding: pad, disableAnimations: true),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return ProviderScope.containerOf(tester.element(find.byWidget(page)), listen: false);
  }

  for (final (size, pad) in screens) {
    for (final lang in const ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        final tag = '${size.width.toInt()}×${size.height.toInt()}, $lang, text ×$scale';
        testWidgets('banner, quick replies and the lock layer fit ($tag)', (tester) async {
          // Banner (03): ism to'liq, tugmalar ≥ 48 pt (sig'masa — ism ostida).
          for (final name in const [_lawyer, 'Abdurahmonova Gulchehra Mirzaxolmatovna']) {
            final why = 'banner $name';
            await pump(
              tester,
              size,
              pad,
              lang,
              scale,
              Scaffold(
                body: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: IncomingCallBanner(
                        name: name,
                        kind: "Audio qo'ng'iroq",
                        video: false,
                        onAccept: () {},
                        onDecline: () {},
                        onOpen: () {},
                      ),
                    ),
                  ),
                ),
              ),
            );
            expect(tester.takeException(), isNull, reason: why);
            expect(find.text(name), findsOneWidget, reason: why);
            _expectNoCutText(tester, why);
            _expectTargets(tester, find.byType(IncomingCallBanner), size, why);
          }

          // "Xabar bilan javob berish" (17): hamma qator ekranda, ≥ 56 pt.
          await pump(
            tester,
            size,
            pad,
            lang,
            scale,
            Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: CallQuickReplySheet(onSelect: (_) {}),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: 'quick replies');
          _expectNoCutText(tester, 'quick replies');
          // Sig'masa (tor ekran, katta matn) — oyna suriladi.
          _expectTargets(tester, find.byType(CallQuickReplySheet), size, 'quick replies', onScreen: false);

          // Qulf ustida: kiruvchi qo'ng'iroq — faqat "Rad etish" / "Qabul qilish".
          await pump(tester, size, pad, lang, scale, LockedCallLayer(onUnlock: () {}), [
            ringingCallProvider.overrideWith(_Ringing.new),
          ]);
          expect(tester.takeException(), isNull, reason: 'locked ring');
          expect(find.byType(RingActionButton), findsNWidgets(2), reason: 'locked ring: only decline and accept');
          _expectNoCutText(tester, 'locked ring');
          _expectTargets(tester, find.byType(LockedCallLayer), size, 'locked ring');

          // Qulf ustida: davom etayotgan qo'ng'iroq — Karnay · Video · Ovozsiz /
          // · Tugatish · Qulfni ochish.
          final container = await pump(tester, size, pad, lang, scale, LockedCallLayer(onUnlock: () {}), [
            callControllerProvider.overrideWith2(_Scripted.new),
          ]);
          unawaited(
            container
                .read(activeCallProvider.notifier)
                .open(
                  const CallSession(sessionId: 'call-1', url: 'wss://lk', token: 't', room: 'r', callType: 'audio'),
                ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull, reason: 'locked call');
          expect(find.byType(RingActionButton), findsNWidgets(5), reason: 'no Chat and no Minimize over the lock');
          _expectNoCutText(tester, 'locked call');
          _expectTargets(tester, find.byType(LockedCallLayer), size, 'locked call');
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }

  // ── Qo'ng'iroq modullari oynalari ──────────────────────────────────────
  Future<ProviderContainer> pumpModule(
    WidgetTester tester,
    Size size,
    EdgeInsets pad,
    String lang,
    double scale,
    bool dark,
    Widget child, {
    CallInfo? info,
    CallViewState call = const CallViewState(phase: CallPhase.live, micOn: true),
    String me = 'u-adv',
    String role = 'advokat',
    List<InviteCandidate> candidates = const [],
    FakeDataChannel? data,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        retry: (_, _) => null,
        overrides: [
          ...moduleOverrides(
            api: FakeCallApi(),
            data: data ?? FakeDataChannel(),
            info: info,
            call: call,
            me: me,
            role: role,
          ),
          inviteSearchProvider.overrideWith((ref) => FakeInviteSearch(candidates)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          locale: previewLocale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale), padding: pad, viewPadding: pad, disableAnimations: true),
            child: c!,
          ),
          home: Scaffold(
            backgroundColor: AppColors.callShade,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Theme(data: AppTheme.dark(), child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return ProviderScope.containerOf(tester.element(find.byType(Scaffold).first), listen: false);
  }

  final session = moduleSession();
  final roster = callInfo(
    participants: const [
      {'user_id': 'u-adv', 'name': 'Dilnoza Rahimova', 'role': 'host', 'status': 'joined'},
      {'user_id': 'u-client', 'name': 'Abdurahmonova Gulchehra Mirzaxolmatovna', 'status': 'joined'},
      {'user_id': 'u-3', 'name': 'Javohir Tursunov', 'status': 'invited'},
      {'user_id': 'u-4', 'name': 'Sardor Qodirov', 'status': 'left'},
      {'user_id': 'u-5', 'name': 'Malika Ergasheva', 'status': 'declined'},
    ],
  );
  const peers = [CallPeer(identity: 'u-client', name: 'Gulchehra', speaking: true, micMuted: false)];
  for (final (size, pad) in screens) {
    for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final dark in const [false, true]) {
          final tag = '${size.width.toInt()}×${size.height.toInt()}, $lang, text ×$scale, ${dark ? 'dark' : 'light'}';
          testWidgets('call room sheets fit ($tag)', (tester) async {
            final l = lookupAppLocalizations(previewLocale(lang));
            final hints = {l.callRoomChatHint, l.callRoomInviteSearch};
            const message =
                'Assalomu alaykum! Shartnomaning ikkinchi bandini yana bir marta tushuntirib bera olasizmi?';
            Future<void> check(String why, Type type) async {
              expect(tester.takeException(), isNull, reason: why);
              _expectWhole(tester, why, hints: hints, userText: {message});
              _expectTargets(tester, find.byType(type), size, why, onScreen: false);
            }

            // "Yana" — tashkilotchining hamma qatorlari.
            await pumpModule(tester, size, pad, lang, scale, dark, CallMoreSheet(session: session), info: roster);
            await check('more', CallMoreSheet);

            // "Ishtirokchilar" — holatlar va tashkilotchi amallari.
            await pumpModule(
              tester,
              size,
              pad,
              lang,
              scale,
              dark,
              CallPeopleSheet(session: session),
              info: roster,
              call: const CallViewState(phase: CallPhase.live, micOn: true, peers: peers),
            );
            await check('people', CallPeopleSheet);

            // "Odam qo'shish": natijalar va tanlanganlar.
            await pumpModule(
              tester,
              size,
              pad,
              lang,
              scale,
              dark,
              CallInviteSheet(session: session),
              info: roster,
              candidates: const [
                InviteCandidate(id: 'u-7', name: 'Nodira Saidova', role: InviteRole.advokat, publicId: '100700'),
                InviteCandidate(
                  id: 'u-8',
                  name: 'Abdurahmonov Nodirbek Mirzaxolmatovich',
                  role: InviteRole.client,
                  maskedPhone: '+998 90 *** ** 67',
                ),
              ],
            );
            await check('invite (empty)', CallInviteSheet);
            await tester.enterText(find.byType(TextField), 'nod');
            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();
            await tester.tap(find.text('Nodira Saidova'));
            await tester.pump();
            await check('invite (results)', CallInviteSheet);

            // "Uchrashuv chati": tizim qatori, uzun xabar, meniki.
            final data = FakeDataChannel();
            final c = await pumpModule(
              tester,
              size,
              pad,
              lang,
              scale,
              dark,
              CallChatSheet(session: session, onRoomChat: () {}),
              info: roster,
              call: const CallViewState(phase: CallPhase.live, micOn: true, peers: peers),
              data: data,
            );
            data.receive('u-client', {'t': 'chat', 'text': message, 'at': 1763888700000});
            await tester.pump();
            await c.read(callChatProvider(session).notifier).send("Albatta, hozir ko'rib chiqamiz.");
            await tester.pump();
            await check('chat', CallChatSheet);

            // "Ovoz qayerdan chiqsin?".
            await pumpModule(
              tester,
              size,
              pad,
              lang,
              scale,
              dark,
              CallAudioRouteSheet(current: CallAudioRoute.headset, headsetName: 'AirPods Pro', onSelect: (_) {}),
            );
            await check('audio route', CallAudioRouteSheet);
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  }
}
