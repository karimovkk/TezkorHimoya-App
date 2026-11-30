import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_request_detail_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_rating_panel.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_result_view.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_skeleton.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

import 'urgent_request_fixtures.dart';

// Tezkor advokat so'rov sahifasi (2026-11-21, v3 — egasi tasdiqlagan Buyurtma
// sahifasi uslubi): xizmat nomi va "Yuborildi: …", ish kartasi — uning ichida
// holat qatori (qidirilmoqda — tasdiqlangan jonli lupa; jonli qo'ng'iroq —
// qo'ng'iroq holati va vaqti) va BITTA amal; kapsulalar (natija, baholash,
// tafsilotlar, tarix, "Muammo bormi?"), bekor qilish pastki oynada. Alohida
// katta holat (2026-11-20) yo'q. Ma'lumot — xotiradagi soxta backend (tarmoq yo'q).

/// Bo'linmas bo'shliq (kapsula qiymatlari — `urgentKeep`).
String _keep(String s) => s.replaceAll(' ', '\u00A0');

void main() {
  late AppLocalizations l;

  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => UrgentCaseCard.debugClock = () => urgentPageNow);
  tearDown(() => UrgentCaseCard.debugClock = null);

  final card = find.byType(UrgentCaseCard);
  Finder inCard(Finder f) => find.descendant(of: card, matching: f);
  Finder button(String label) => find.widgetWithText(WideButton, label);
  // Ish kartasidagi holat qatori.
  final line = inCard(find.byType(UrgentStatusHead));
  StateBar lineBar(WidgetTester tester) => tester.widget<StateBar>(inCard(find.byType(StateBar)));
  CaseStepTrack track(WidgetTester tester) => tester.widget<CaseStepTrack>(find.byType(CaseStepTrack));
  List<WideButton> cardButtons(WidgetTester tester) =>
      tester.widgetList<WideButton>(inCard(find.byType(WideButton))).toList();
  UrgentRequest row(FakeUrgentBackend api, String id) =>
      UrgentRequest.fromJson(api.rows.firstWhere((r) => r['id'] == id));

  Future<void> tapIn(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  /// Kapsulani ochadi (ichidagi narsa birinchi ochilishgacha qurilmaydi).
  Future<void> openCapsule(WidgetTester tester, String title) =>
      tapIn(tester, find.descendant(of: find.byType(InfoCapsule), matching: find.text(title)));

  Finder capsule(String title) => find.ancestor(of: find.text(title), matching: find.byType(InfoCapsule)).first;

  testWidgets('searching: name and "Sent"; the live magnifier and waiting time in the card; no button; tracked', (
    tester,
  ) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.searching);
    final r = row(env.api, UrgentPageIds.searching);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text(l.urgentReqTitle)), findsOneWidget);
    // Sahifa boshi: xizmat nomi (sarlavha) va yuborilgan vaqt.
    final title = find.byWidgetPredicate((w) => w is Text && w.semanticsLabel == l.urgentKindTraffic);
    expect(title, findsOneWidget);
    expect(
      find.ancestor(of: title, matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.header == true)),
      findsWidgets,
      reason: 'the name is the page heading',
    );
    expect(find.text(l.urgentReqSentAt(formatDateTime(r.createdAt))), findsOneWidget, reason: 'top');
    // Tarix kapsulasi qiymati — sana va soat bo'linmas bo'shliq bilan (tor ekranda soat yolg'iz qolmaydi).
    expect(find.text(l.urgentReqSentAt(_keep(formatDateTime(r.createdAt)))), findsOneWidget, reason: 'history');
    // Alohida katta holat yo'q: yagona jonli belgi — kartadagi lupa.
    expect(find.byType(IconBadge), findsOneWidget);
    final badge = tester.widget<IconBadge>(inCard(find.byType(IconBadge)));
    expect(badge.icon, AppIcons.duoSearch);
    expect(StateGlyphs.of(badge.icon, motion: badge.motion).motion, StateMotion.search);
    expect(line, findsOneWidget);
    expect(inCard(find.text(l.urgentHeadOpenPool)), findsOneWidget);
    // Darhol xizmat navbatda — navbat oynasi o'rnida shu jumla.
    expect(inCard(find.text(l.urgentReqV3SearchingCall)), findsOneWidget);
    expect(inCard(find.text('03:00')), findsOneWidget);
    // Holat bir marta: qator va qadamlar (chip yoki uchinchi nusxa yo'q).
    expect(find.text(l.urgentHeadOpenPool), findsOneWidget);
    expect(find.text(l.urgentStatusOpenPool), findsNothing);
    expect(track(tester).step, 1);
    expect(track(tester).labels, UrgentLabels.trackLabels(l));
    // Qidirilayotganda advokat bloki yo'q ("Tayinlanmoqda" uchinchi takror bo'lardi).
    expect(inCard(find.text(l.ordersCaseAssigning)), findsNothing);
    expect(inCard(find.text(l.urgentOnDutyLawyer)), findsNothing);
    // Tugma yo'q — kutiladi; xizmat nomi kartada takrorlanmaydi.
    expect(inCard(find.byType(WideButton)), findsNothing);
    expect(inCard(find.text(l.urgentKindTraffic)), findsNothing);
    expect(find.text(l.ordersReviewProblemTitle), findsOneWidget);
    expect(urgentPageLive(tester).ids.toSet(), {UrgentPageIds.searching});

    // Kutish vaqti har soniyada.
    UrgentCaseCard.debugClock = () => urgentPageNow.add(const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 1));
    expect(inCard(find.text('03:06')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeUrgentPage(tester);
  });

  testWidgets('accepted: handshake line in the card, the advocate, one primary "Open chat"', (tester) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.accepted);
    final r = row(env.api, UrgentPageIds.accepted);
    final bar = lineBar(tester);
    expect(bar.icon, AppIcons.handshake);
    expect(bar.title, l.urgentHeadClaimed);
    expect(bar.text, l.urgentHintClaimed);
    expect(bar.time, '', reason: 'no timer while waiting for the advocate to call');
    expect(inCard(find.text('Dilshod Rahimov')), findsOneWidget);
    expect(inCard(find.text(l.urgentOnDutyLawyer)), findsOneWidget);
    expect(track(tester).step, 2);
    expect(track(tester).images?[1], UrgentGlyphs.stepLawyer);
    final buttons = cardButtons(tester);
    expect(buttons, hasLength(1));
    expect(buttons.single.label, l.urgentOpenChat);
    expect(buttons.single.kind ?? WideButtonKind.primary, WideButtonKind.primary);
    // Tugma holat qatori ostida.
    expect(tester.getRect(button(l.urgentOpenChat)).top, greaterThan(tester.getRect(line).bottom));
    // "Yuborildi" — faqat sahifa boshida; tarix kapsulasida — oxirgi voqea (advokat oldi).
    expect(find.text(l.urgentReqSentAt(formatDateTime(r.createdAt))), findsOneWidget);
    final taken = UrgentStatusHead.changedAt(r, const {'claimed'});
    expect(find.text('${l.urgentStepAccepted}: ${_keep(formatDateTime(taken))}'), findsOneWidget);
    await tapIn(tester, button(l.urgentOpenChat));
    expect(find.text('chat:room-accept'), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('scheduled: calendar, the meeting time and the time left in the card (not repeated in the details)', (
    tester,
  ) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.scheduled);
    final r = row(env.api, UrgentPageIds.scheduled);
    final bar = lineBar(tester);
    expect(bar.icon, AppIcons.calendar);
    expect(bar.title, l.urgentHeadScheduled);
    expect(bar.text, formatDateTime(r.scheduledAt));
    expect(bar.time, l.ordersDueDays(1));
    expect(inCard(button(l.urgentOpenChat)), findsOneWidget);
    await openCapsule(tester, l.urgentReqDetails);
    expect(find.text(l.urgentReqMeetingAt), findsNothing);
    expect(find.text(l.urgentChVideo), findsWidgets);
    await closeUrgentPage(tester);
  });

  testWidgets('group second opinion: "Advocates · Name +2" on the card; every name in the details once', (
    tester,
  ) async {
    await pumpUrgentPage(tester, UrgentPageIds.group);
    expect(inCard(find.text(l.urgentCardLawyers)), findsOneWidget);
    // "+2" ism bilan bo'linmas bo'shliq orqali (qatorda yolg'iz qolmaydi).
    expect(inCard(find.text('Malika Tursunova +2')), findsOneWidget);
    expect(find.text('Jasur Karimov'), findsNothing);
    expect(lineBar(tester).time, l.ordersDueHours(22));
    await openCapsule(tester, l.urgentReqDetails);
    for (final name in ['Malika Tursunova', 'Jasur Karimov', 'Nodira Saidova']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    // So'ralgan soni ismlar ro'yxatini takrorlamaydi (hammasi biriktirilgan).
    expect(find.text(l.urgentLawyersN(3)), findsNothing);
    await closeUrgentPage(tester);
  });

  testWidgets('live audio call: call state and time in the card, ONE action "Join"; join opens the call', (
    tester,
  ) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.live);
    final bar = lineBar(tester);
    expect(bar.icon, AppIcons.smartphone);
    expect(bar.title, l.urgentCallActive);
    expect(bar.text, l.urgentHintMeeting);
    expect(bar.time, '10:00', reason: 'counted from the meeting start');
    expect(find.byType(IconBadge), findsNothing, reason: 'no separate big head');
    expect(track(tester).step, 3);
    expect(track(tester).images?[2], UrgentGlyphs.channelAudio);

    final buttons = cardButtons(tester);
    expect(buttons, hasLength(1), reason: 'one primary action');
    expect(buttons.single.label, l.urgentJoinMeeting);
    expect(buttons.single.icon, AppIcons.callFill);
    expect(buttons.single.kind ?? WideButtonKind.primary, WideButtonKind.primary);
    final join = inCard(button(l.urgentJoinMeeting));
    expect(tester.getRect(join).top, greaterThan(tester.getRect(line).bottom));

    // Qo'ng'iroq vaqti har soniyada.
    UrgentCaseCard.debugClock = () => urgentPageNow.add(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    expect(lineBar(tester).time, '10:09');
    UrgentCaseCard.debugClock = () => urgentPageNow;

    // Token yo'q (503) — xato qisqa xabarda, sahifa joyida.
    await tapIn(tester, join);
    expect(env.api.joins, [('room-live', 'call-live')]);
    expect(find.byType(UrgentRequestDetailScreen), findsOneWidget);

    // Token bor — qo'ng'iroq sahifasi, sarlavhada tur va ish raqami.
    env.api.joinCreds = {'livekit_url': 'https://lk.example.uz', 'livekit_token': 'tok', 'livekit_room': 'r1'};
    await tapIn(tester, join);
    expect(find.text('call:${l.urgentKindExpress} · LGT-20261114-7F3A21C9'), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('live video meeting: video glyph, "Calling" and the minutes since the meeting started', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.liveVideo);
    final bar = lineBar(tester);
    expect(bar.icon, AppIcons.video);
    expect(bar.title, l.urgentCallCalling);
    expect(bar.time, '01:00');
    expect(tester.widget<WideButton>(button(l.urgentJoinMeeting)).icon, AppIcons.videoFill);
    await closeUrgentPage(tester);
  });

  testWidgets('call ended during the meeting: no join; a grey "Call ended" line; chat stays', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.ended);
    expect(button(l.urgentJoinMeeting), findsNothing);
    final bar = lineBar(tester);
    expect(bar.title, l.urgentCallEnded);
    expect(bar.tone, StateBarTone.neutral);
    expect(inCard(button(l.urgentOpenChat)), findsOneWidget);
    // Tafsilotlarda qo'ng'iroq holati takrorlanmaydi.
    await openCapsule(tester, l.urgentReqDetails);
    expect(find.text(l.callsTitle), findsNothing);
    expect(find.text(l.urgentCallEnded), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('chat consultation in progress: the chat glyph in the line and on step 3', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.working);
    final bar = lineBar(tester);
    expect(bar.icon, AppIcons.chat);
    expect(bar.title, l.urgentHeadInProgress);
    expect(track(tester).step, 3);
    expect(track(tester).images?[2], UrgentGlyphs.channelChat);
    expect(inCard(button(l.urgentOpenChat)), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('done: no status line; read-only "View chat"; result open; the rating panel; the clock ticks', (
    tester,
  ) async {
    await pumpUrgentPage(tester, UrgentPageIds.done, height: 852);
    expect(line, findsNothing, reason: 'the result and the rating say it');
    expect(track(tester).ring, closeTo(10 / 15, 1e-6));
    expect(track(tester).allPassed, isFalse);
    final buttons = cardButtons(tester);
    expect(buttons, hasLength(1));
    expect(buttons.single.label, l.ordersViewChat);
    expect(buttons.single.kind, WideButtonKind.tonal);
    expect(find.byWidgetPredicate((w) => w is WideButton && w.icon == AppIcons.star), findsNothing);

    // Natija — ochiq kapsula: xulosa, keyingi qadam va fayllar (nomlar to'liq).
    expect(find.textContaining("Bo'shatish buyrug'i"), findsOneWidget);
    expect(find.text('Talabnomani 3 kun ichida yuboring'), findsOneWidget);
    final files = tester.widgetList<UrgentFileRow>(find.byType(UrgentFileRow)).map((f) => f.file.name).toList();
    expect(files, ['xulosa.pdf', 'talabnoma_namuna.docx']);
    // Natijadan keyin — baholash paneli.
    final panel = find.byType(UrgentRatingPanel);
    expect(tester.getRect(panel).top, greaterThan(tester.getRect(capsule(l.urgentResultTitle)).bottom));
    expect(find.descendant(of: panel, matching: find.text(l.urgentRateLeft('10:00'))), findsOneWidget);

    // Oltin yulduzlar (faqat yulduzlar oltin) va so'z.
    await tapIn(tester, find.byTooltip(l.urgentRateStar(4)));
    final cs = Theme.of(tester.element(panel)).colorScheme;
    final gold = tester
        .widgetList<Icon>(find.descendant(of: panel, matching: find.byIcon(AppIcons.starFill)))
        .where((i) => i.color == AppColors.rating(cs));
    expect(gold, hasLength(4));
    expect(find.text(l.urgentRateW4), findsOneWidget);

    // Bir daqiqa o'tdi — halqa va panel birga sanaydi.
    UrgentCaseCard.debugClock = () => urgentPageNow.add(const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(l.urgentRateLeft('09:00')), findsOneWidget);
    expect(track(tester).ring, closeTo(9 / 15, 1e-6));
    await closeUrgentPage(tester);
  });

  testWidgets('"?focus=rate" (from the list) scrolls the page to the rating panel once', (tester) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.searching, height: 852);
    expect(
      UrgentRequestDetailScreen.rateRoute(UrgentPageIds.done),
      '/c/urgent/requests/${UrgentPageIds.done}?focus=rate',
    );
    env.router.go(UrgentRequestDetailScreen.rateRoute(UrgentPageIds.done));
    await tester.pumpAndSettle();
    final panel = find.byType(UrgentRatingPanel);
    expect(tester.getRect(panel).top, inInclusiveRange(0, 852 / 2), reason: 'scrolled to the panel');
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    expect(scroll.pixels, greaterThan(0));
    // Bir marta: foydalanuvchi tepaga qaytsa, yozuv yangilanganda ham sahifa yana surilmaydi.
    scroll.jumpTo(0);
    final container = ProviderScope.containerOf(tester.element(find.byType(UrgentRequestDetailScreen)));
    await container.read(myUrgentRequestsProvider.notifier).reload();
    await tester.pumpAndSettle();
    expect(scroll.pixels, 0);
    await closeUrgentPage(tester);

    // Oddiy kirish — surilmaydi.
    await pumpUrgentPage(tester, UrgentPageIds.done, height: 852);
    expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels, 0);
    await closeUrgentPage(tester);
  });

  testWidgets('going to another request reuses the page: tracking, focus and state follow the new request', (
    tester,
  ) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.searching);
    expect(urgentPageLive(tester).ids.toSet(), {UrgentPageIds.searching});
    // GoRouter sahifa kalitini yo'l namunasidan oladi — o'sha sahifa, boshqa so'rov.
    env.router.go(Routes.urgentRequest(UrgentPageIds.accepted));
    await tester.pumpAndSettle();
    expect(lineBar(tester).title, l.urgentHeadClaimed);
    expect(urgentPageLive(tester).ids.toSet(), {UrgentPageIds.searching, UrgentPageIds.accepted});
    expect(urgentPageLive(tester).ids.last, UrgentPageIds.accepted);
    await closeUrgentPage(tester);
  });

  testWidgets('rating: stars and a comment are sent; thanks with gold stars; the card keeps only "View chat"', (
    tester,
  ) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.done);
    await tapIn(tester, find.byTooltip(l.urgentRateStar(5)));
    expect(find.text(l.urgentRateW5), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, l.ordersRatingCommentLabel), 'Rahmat');
    await tapIn(tester, button(l.urgentRateSubmit));
    expect(env.api.ratings, hasLength(1));
    expect(env.api.ratings.single.$1, UrgentPageIds.done);
    expect(env.api.ratings.single.$2, {'rating': 5, 'comment': 'Rahmat'});
    expect(find.text(l.urgentRateThanks), findsOneWidget);
    expect(find.text(l.urgentRateGiven(5)), findsOneWidget);
    expect(track(tester).ring, isNull);
    expect(track(tester).allPassed, isTrue);
    final buttons = cardButtons(tester);
    expect(buttons.map((b) => b.label), [l.ordersViewChat]);
    expect(buttons.single.kind, WideButtonKind.tonal);
    await closeUrgentPage(tester);
  });

  testWidgets('low rating asks what went wrong and sends the complaint; the complaint is confirmed', (tester) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.done);
    env.api.rateReply = {
      'quality_complaint': {'id': 'qc-1', 'work_id': 'QC-0001'},
    };
    await tapIn(tester, find.byTooltip(l.urgentRateStar(2)));
    expect(find.text(l.urgentRateLowTitle), findsOneWidget);
    expect(find.text(l.urgentRateLowHint), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, l.urgentRateLowPh), '  Advokat kech qoldi  ');
    await tapIn(tester, button(l.urgentRateSubmit));
    expect(env.api.ratings.single.$2, {'rating': 2, 'comment': '', 'complaint': 'Advokat kech qoldi'});
    expect(find.text(l.urgentComplaintSent), findsOneWidget);
    expect(find.text('QC-0001'), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('rating window: 409 closes the panel (not an error); the deadline passing closes it too', (tester) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.done);
    env.api.rateError = ApiError(409, code: 'rating_window_closed');
    await tapIn(tester, find.byTooltip(l.urgentRateStar(3)));
    await tapIn(tester, button(l.urgentRateSubmit));
    expect(find.text(l.urgentRateClosedTitle), findsOneWidget);
    expect(find.text(l.urgentRateClosedText), findsOneWidget);
    expect(track(tester).ring, isNull);
    await closeUrgentPage(tester);

    await pumpUrgentPage(tester, UrgentPageIds.done);
    UrgentCaseCard.debugClock = () => urgentPageNow.add(const Duration(minutes: 11));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(l.urgentRateClosedTitle), findsOneWidget);
    expect(track(tester).ring, isNull);
    expect(track(tester).allPassed, isTrue);
    await closeUrgentPage(tester);
  });

  testWidgets('rated: thanks with gold stars, no form', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.rated);
    expect(find.text(l.urgentRateThanks), findsOneWidget);
    expect(find.text(l.urgentRateGiven(5)), findsOneWidget);
    expect(find.text(l.urgentRateSubmit), findsNothing);
    expect(track(tester).allPassed, isTrue);
    final panel = find.byType(UrgentRatingPanel);
    final cs = Theme.of(tester.element(panel)).colorScheme;
    final stars = tester.widgetList<Icon>(find.descendant(of: panel, matching: find.byIcon(AppIcons.starFill)));
    expect(stars.where((i) => i.color == AppColors.rating(cs)), hasLength(5));
    await closeUrgentPage(tester);
  });

  testWidgets('cancelled: a grey line with the reason; no steps, no cancel, no button; not tracked', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.cancelled);
    final bar = lineBar(tester);
    expect(bar.icon, AppIcons.cancel);
    expect(bar.tone, StateBarTone.neutral, reason: 'grey, not red');
    expect(bar.title, l.urgentHeadCancelled);
    expect(bar.text, l.urgentCancelReasonLine("Muammo kelishuv yo'li bilan hal bo'ldi"));
    expect(find.byType(CaseStepTrack), findsNothing);
    expect(find.text(l.ordersReviewProblemTitle), findsNothing);
    expect(urgentPageLive(tester).ids, isEmpty);

    // Tarix: yuborilgan va kulrang "×" — bekor qilindi.
    await openCapsule(tester, l.urgentReqHistory);
    final history = capsule(l.urgentReqHistory);
    expect(find.descendant(of: history, matching: find.text(l.urgentTrackRequest)), findsOneWidget);
    expect(find.descendant(of: history, matching: find.text(l.urgentStatusCancelled)), findsOneWidget);

    // Yangi so'rov ilovada yaratilmaydi; chat yo'q — advokat uni olmagan: tugma yo'q.
    expect(cardButtons(tester), isEmpty, reason: 'no chat — the advocate never took it');
    await closeUrgentPage(tester);
  });

  testWidgets('cancelled after the advocate took it: only a read-only "View chat"', (tester) async {
    final rows = urgentPageRows();
    final cancelled = rows.firstWhere((r) => r['id'] == UrgentPageIds.cancelled);
    cancelled['payload'] = {...(cancelled['payload'] as Map<String, dynamic>), 'secure_chat_room_id': 'room-old'};
    await pumpUrgentPage(tester, UrgentPageIds.cancelled, api: FakeUrgentBackend(rows));
    final buttons = cardButtons(tester);
    expect(buttons.map((b) => b.label), [l.ordersViewChat]);
    expect(buttons.last.kind, WideButtonKind.tonal);
    await tapIn(tester, inCard(button(l.ordersViewChat)));
    expect(find.text('chat:room-old'), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('expired: a grey clock line and the default sentence; no button', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.expired);
    final bar = lineBar(tester);
    expect(bar.icon, AppIcons.schedule);
    expect(bar.tone, StateBarTone.neutral);
    expect(bar.title, l.urgentHeadExpired);
    expect(bar.text, l.urgentHintExpired);
    expect(cardButtons(tester), isEmpty);
    expect(find.byType(CaseStepTrack), findsNothing);
    await closeUrgentPage(tester);
  });

  testWidgets('cancel: a bottom sheet (no drag); busy keeps it open; an error stays inside; success closes it', (
    tester,
  ) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.searching);
    await openCapsule(tester, l.ordersReviewProblemTitle);
    expect(find.text(l.urgentCancelHint), findsOneWidget);
    final start = button(l.urgentCancelRequest);
    expect(tester.widget<WideButton>(start).kind, WideButtonKind.dangerOutline);
    await tapIn(tester, start);
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(tester.widget<BottomSheet>(sheet).enableDrag, isFalse);
    expect(find.descendant(of: sheet, matching: find.text(l.urgentCancelTitle)), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text(l.urgentCancelReason)), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text(l.ordersOptional)), findsOneWidget);

    // Xato — oyna ichida, oyna ochiq qoladi.
    env.api.cancelError = ApiError(500);
    await tester.tap(find.descendant(of: sheet, matching: find.text(l.urgentCancelConfirm)));
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text(errorTextFor(l, 'uz', ApiError(500)))), findsOneWidget);

    // So'rov ketmoqda: aylana, fonni bosish yopmaydi.
    final hold = Completer<void>();
    env.api.holdCancel = hold;
    await tester.tap(find.descendant(of: sheet, matching: find.text(l.urgentCancelConfirm)));
    await tester.pump();
    expect(find.descendant(of: sheet, matching: find.text(l.ordersCancelling)), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.byType(CircularProgressIndicator)), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pump();
    expect(sheet, findsOneWidget);

    // Muvaffaqiyat: oyna yopiladi, sahifa — bekor qilingan; sabab bo'sh — standart sabab.
    hold.complete();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.text(l.urgentCancelledTitle), findsOneWidget, reason: 'snack');
    expect(env.api.cancels.last, (UrgentPageIds.searching, l.urgentCancelDefaultReason));
    expect(lineBar(tester).title, l.urgentHeadCancelled);
    expect(find.byType(IconBadge), findsNothing, reason: 'the magnifier is gone');
    await closeUrgentPage(tester);
  });

  testWidgets('cancel: the typed reason is sent trimmed; "Back" keeps the request', (tester) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.accepted);
    await openCapsule(tester, l.ordersReviewProblemTitle);
    await tapIn(tester, button(l.urgentCancelRequest));
    await tapIn(tester, find.descendant(of: find.byType(BottomSheet), matching: find.text(l.commonBack)));
    expect(find.byType(BottomSheet), findsNothing);
    expect(env.api.cancels, isEmpty);

    await tapIn(tester, button(l.urgentCancelRequest));
    await tester.enterText(
      find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)),
      '  Advokat kerak emas  ',
    );
    await tapIn(tester, find.text(l.urgentCancelConfirm));
    expect(env.api.cancels, [(UrgentPageIds.accepted, 'Advokat kerak emas')]);
    await closeUrgentPage(tester);
  });

  testWidgets('a socket update changes the card in place: searching → accepted (magnifier → handshake + chat)', (
    tester,
  ) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.searching);
    expect(inCard(find.byType(IconBadge)), findsOneWidget);
    final r = env.api.rows.firstWhere((r) => r['id'] == UrgentPageIds.searching);
    r['status'] = 'claimed';
    r['assigned_lawyer'] = {'id': 'u-adv-9', 'name': 'Jasur Karimov'};
    r['lifecycle'] = {
      'next_statuses': ['in_progress', 'cancelled'],
      'final_statuses': const ['completed', 'cancelled', 'expired'],
    };
    r['payload'] = {...(r['payload'] as Map<String, dynamic>), 'secure_chat_room_id': 'room-yth'};
    final container = ProviderScope.containerOf(tester.element(find.byType(UrgentRequestDetailScreen)));
    await container.read(myUrgentRequestsProvider.notifier).reload();
    await tester.pumpAndSettle();
    expect(inCard(find.byType(IconBadge)), findsNothing);
    expect(lineBar(tester).title, l.urgentHeadClaimed);
    expect(inCard(find.text('Jasur Karimov')), findsOneWidget);
    expect(inCard(button(l.urgentOpenChat)), findsOneWidget);
    expect(track(tester).step, 2);
    expect(tester.takeException(), isNull);
    await closeUrgentPage(tester);
  });

  testWidgets('files open through the Bearer download (never as a plain link); the row shows progress', (tester) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.live);
    await openCapsule(tester, l.urgentReqDetails);
    final pdf = find.byWidgetPredicate((w) => w is UrgentFileRow && w.file.name == 'ariza.pdf');
    final voice = find.byWidgetPredicate((w) => w is UrgentFileRow && w.voice);
    expect(pdf, findsOneWidget);
    expect(voice, findsOneWidget);
    expect(find.descendant(of: voice, matching: find.text('00:42')), findsOneWidget);
    expect(tester.getSize(pdf).height, greaterThanOrEqualTo(48));

    final hold = Completer<void>();
    env.api.holdDownload = hold;
    await tester.ensureVisible(pdf);
    await tester.pumpAndSettle();
    await tester.tap(pdf);
    await tester.pump();
    expect(find.descendant(of: pdf, matching: find.byType(CircularProgressIndicator)), findsOneWidget);
    expect(env.api.downloads, ['/uploads/ariza.pdf']);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.descendant(of: pdf, matching: find.byType(CircularProgressIndicator)), findsNothing);
    // Javob 404 — qisqa xato xabari (fayl havola sifatida ochilmaydi).
    expect(find.text(errorTextFor(l, 'uz', ApiError(404))), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('the number copies on tap; the target is at least 48 pt', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add('${(call.arguments as Map)['text']}');
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpUrgentPage(tester, UrgentPageIds.live);
    final number = find.text('#LGT-20261114-7F3A21C9');
    final target = find.ancestor(of: number, matching: find.byType(InkWell)).first;
    expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
    await tester.tap(number);
    await tester.pump();
    expect(copied, ['LGT-20261114-7F3A21C9']);
    expect(find.text(l.commonCopied), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('details: your text, areas, channel, duration, operator note — found after opening', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.live);
    // Yopiq kapsula: qisqa qiymat ko'rinadi, ichi hali qurilmagan. Son va birlik bo'linmas
    // bo'shliq bilan ("30 daqiqa" bir qatorda); bir qatorga sig'masa — bo'laklar ustma-ust, "·" siz
    // (testdagi shrift keng — qaysi biri chiqsa ham, ikkalasidan biri).
    final minutes = _keep(l.urgentMinutesN(30));
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            (w.data == '${l.urgentReqAudioCall} · $minutes' || w.data == '${l.urgentReqAudioCall}\n$minutes'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('kutilmagan tekshiruv'), findsNothing);
    await openCapsule(tester, l.urgentReqDetails);
    expect(find.text(l.urgentYourRequest), findsOneWidget);
    expect(find.textContaining('kutilmagan tekshiruv'), findsOneWidget);
    // Sohalar — forma kartalaridagi nomlar bilan ("Soha" qatori).
    expect(find.text(l.urgentAreaRow), findsOneWidget);
    expect(find.text('${l.urgentAreaAdministrative}, ${l.urgentAreaLabor}'), findsOneWidget);
    expect(find.text(l.urgentReqAudioCall), findsOneWidget);
    expect(find.text(l.urgentMinutesN(30)), findsOneWidget);
    expect(find.text(l.urgentByOperator), findsOneWidget);
    expect(find.text(l.urgentFilesInChat), findsOneWidget);
    // Jonli qo'ng'iroq holati — kartadagi qatorda; bu yerda takrorlanmaydi.
    expect(find.text(l.callsTitle), findsNothing);
    await closeUrgentPage(tester);
  });

  testWidgets('details of a finished call keep the call state (the card has no line then)', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.done);
    await openCapsule(tester, l.urgentReqDetails);
    expect(find.text(l.callsTitle), findsOneWidget);
    expect(find.text(l.urgentCallEnded), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('history: the same four steps with dates; the advocate on step 2', (tester) async {
    final env = await pumpUrgentPage(tester, UrgentPageIds.accepted);
    final r = row(env.api, UrgentPageIds.accepted);
    await openCapsule(tester, l.urgentReqHistory);
    final history = capsule(l.urgentReqHistory);
    for (final title in UrgentLabels.trackLabels(l)) {
      expect(
        find.descendant(of: history, matching: find.text(title)),
        findsOneWidget,
        reason: title,
      );
    }
    // Ism va sana (sana-vaqt bo'linmaydi); bir qatorga sig'masa — ustma-ust, ekran o'quvchiga bir yozuv.
    final taken = 'Dilshod Rahimov · ${_keep(formatDateTime(UrgentStatusHead.changedAt(r, const {'claimed'})))}';
    expect(
      find.descendant(of: history, matching: find.byWidgetPredicate((w) => w is Text && w.semanticsLabel == taken)),
      findsOneWidget,
    );
    expect(find.text(l.ordersHistoryResultLater), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('long LGT number and seven advocates: number whole, "Name +6", every name in the details', (
    tester,
  ) async {
    await pumpUrgentPage(tester, UrgentPageIds.longId, width: 320);
    expect(find.text('#LGT-20261231-FFFFFFFF-99999999'), findsOneWidget);
    expect(inCard(find.text('Malika Tursunova +6')), findsOneWidget);
    await openCapsule(tester, l.urgentReqDetails);
    expect(find.text('Abdulazizxon Muhammadqodirov'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeUrgentPage(tester);
  });

  testWidgets('a long name is balanced (no lone last word); the screen reader reads it whole', (tester) async {
    await pumpUrgentPage(tester, UrgentPageIds.longId, width: 320);
    final title = find.byWidgetPredicate((w) => w is Text && w.semanticsLabel == l.urgentKindSecondGroup);
    expect(title, findsOneWidget);
    // Ikki qator va oxirgisida "guruhi" yolg'iz emas: matn eni to'liq kenglikdan torroq.
    expect(tester.getSize(title).width, lessThan(320 - 32));
    expect(tester.getSize(title).height, greaterThan(40), reason: 'two lines');
    await closeUrgentPage(tester);
  });

  testWidgets('every state: the card holds the only status line, the headline once, no chip, no error', (tester) async {
    for (final id in UrgentPageIds.all) {
      final env = await pumpUrgentPage(tester, id);
      final r = row(env.api, id);
      final view = UrgentStatusHead.viewOf(l, r);
      if (view == null) {
        expect(find.byType(UrgentStatusHead), findsNothing, reason: id);
      } else {
        expect(find.byType(UrgentStatusHead), findsOneWidget, reason: id);
        expect(line, findsOneWidget, reason: '$id: inside the case card');
        expect(find.text(view.title), findsOneWidget, reason: id);
      }
      // Alohida katta bosh qism yo'q: jonli belgi faqat kartadagi lupa.
      expect(find.byType(IconBadge).evaluate().length, view?.searching == true ? 1 : 0, reason: id);
      // Holat yorlig'i (chip) yo'q; qadam nomi ("Jarayonda") bilan bir xil bo'lishi mumkin — u hisobga olinmaydi.
      final chip = find.text(UrgentLabels.status(l, r.status));
      final inTrack = find.descendant(of: find.byType(CaseStepTrack), matching: chip);
      expect(chip.evaluate().length, inTrack.evaluate().length, reason: '$id: no status chip');
      // Xizmat nomi sahifa boshida, kartada takrorlanmaydi.
      expect(inCard(find.text(UrgentLabels.kind(l, r.serviceKind, r.serviceTitle))), findsNothing, reason: id);
      // Kartada ko'pi bilan bitta asosiy (ko'k) tugma.
      final primary = cardButtons(tester).where((b) => (b.kind ?? WideButtonKind.primary) == WideButtonKind.primary);
      expect(primary.length, lessThanOrEqualTo(1), reason: id);
      expect(tester.takeException(), isNull, reason: id);
      await closeUrgentPage(tester);
    }
  });

  testWidgets('loading: the page-shaped skeleton (name, case card, capsules — no old big head), then the page', (
    tester,
  ) async {
    // "Harakatni kamaytirish": skelet to'lqinsiz — sahifa skelet holatida tinchiydi.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final api = _SlowBackend();
    await pumpUrgentPage(tester, UrgentPageIds.searching, api: api);
    expect(find.byType(UrgentCardSkeleton), findsOneWidget);
    expect(find.byType(UrgentCaseCard), findsNothing);
    expect(find.byType(IconBadge), findsNothing);
    // Eski katta holat doirasi (88 pt) yo'q.
    expect(find.byWidgetPredicate((w) => w is Skeleton && w.width == 88), findsNothing);
    api.gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(UrgentCardSkeleton), findsNothing);
    expect(find.byType(UrgentCaseCard), findsOneWidget);
    await closeUrgentPage(tester);
  });

  testWidgets('unknown id falls back to GET and shows not found with retry', (tester) async {
    await pumpUrgentPage(tester, 'missing');
    expect(find.text(l.commonNotFound), findsOneWidget);
    expect(find.text(l.commonRetry), findsOneWidget);
    await closeUrgentPage(tester);
  });
}

/// `/me` javobi [gate] gacha kutadi (yuklanish skeleti ko'rinsin).
class _SlowBackend extends FakeUrgentBackend {
  final gate = Completer<void>();

  @override
  Future<dynamic> mine() async {
    await gate.future;
    return super.mine();
  }
}
