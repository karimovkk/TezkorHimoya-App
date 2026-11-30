import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/client_question.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'work_fakes.dart';

/// Yangi buyurtma kartasi (v3 "A", 2026-11-21 — egasi tasdiqlagan prototip;
/// avval "Kun tartibi"ning qaror kartasi): holatlari, 5 daqiqadan kam
/// qolganda qizil, qabul/rad oqimlari va joylashuv matritsasi (haqiqiy shriftlar).
const _question =
    "Ishdan noqonuniy bo'shatildim, oxirgi ikki oylik ish haqim to'lanmagan. Ish beruvchi buyruq nusxasini "
    "bermayapti. Sudga da'vo arizasi kerak — qaysi hujjatlarni yig'ishim kerak?";

AnswerItem _assignment({Duration left = const Duration(minutes: 24), String id = 'mo-1', String workId = ''}) {
  final now = DateTime.now().toUtc();
  final order = SellerOrder.fromJson({
    'id': id,
    'work_id': workId,
    'status': 'assigned',
    'service_title': "Mehnat nizosi bo'yicha da'vo arizasi",
    'payment_status': 'paid',
    'created_at': now.subtract(const Duration(minutes: 6)).toIso8601String(),
    'client': {'name': 'Jasur Toshmatov'},
    'details': {
      'assignment_status': 'waiting_seller_response',
      'acceptance_deadline_at': now.add(left).toIso8601String(),
      'client_note': _question,
      'preferred_channel': 'video',
      'contact_speed_label': '1 soat ichida',
    },
  });
  return buildAnswerQueue(orders: [order]).single;
}

AnswerItem _offer() {
  final now = DateTime.now().toUtc();
  return buildAnswerQueue(
    offers: [
      OpenOffer.fromJson({
        'id': 'of-1',
        'status': 'new',
        'region': 'tashkent',
        'created_at': now.subtract(const Duration(minutes: 2)).toIso8601String(),
        'service': {'name': 'Yetkazib berish shartnomasini tuzish'},
        'details': {'question': 'MChJ uchun yetkazib berish shartnomasi kerak'},
        'acceptance_deadline_at': now.add(const Duration(minutes: 41)).toIso8601String(),
      }),
    ],
  ).single;
}

AnswerItem _doc() => buildAnswerQueue(
  docs: [
    DocPoolItem.fromJson(const {
      'id': 'd-1',
      'status': 'open_pool',
      'title': "Da'vo arizasi",
      'need': 'Sudga ariza kerak',
      'client': {'name': 'Nodira Saidova'},
    }),
  ],
).single;

class _Session extends SessionController {
  _Session({this.acceptOrders = true});

  final bool acceptOrders;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u1', 'role': 'yurist', 'name': 'Jamshid Usmonov'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {})),
    seller: SellerAccess.fromJson({
      'limited_access': false,
      'available_actions': {'accept_orders': acceptOrders, 'secure_chat': true},
    }),
  );
}

Future<AppLocalizations> _pump(
  WidgetTester tester,
  Widget card, {
  FakeWorkApi? api,
  bool acceptOrders = true,
  double width = 393,
  double height = 1400,
  double text = 1,
  String lang = 'uz',
  bool dark = false,
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        ...workOverrides(api ?? FakeWorkApi({}), session: () => _Session(acceptOrders: acceptOrders)),
        ...extra,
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: [card]),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return AppLocalizations.of(tester.element(find.byType(DecisionCard)));
}

/// Daraxt yopiladi: sanoq, puls va holat belgilari taymerlari to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Kadrlar qo'lda (sanoq har soniyada qayta quriladi — `pumpAndSettle` tugamaydi).
Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Hech bir matn kesilmagan va so'z o'rtasidan bo'linmagan (matn maydonlari — alohida qoida).
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: where);
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final s = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$s" is cut');
    expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: '$where: "$s"');
  }
}

StateBar _bar(WidgetTester tester) =>
    tester.widget<StateBar>(find.descendant(of: find.byType(DecisionCard), matching: find.byType(StateBar)).first);

void main() {
  testWidgets('assignment: ISH number, client, service name, fading question, live blue countdown, two buttons', (
    tester,
  ) async {
    final l = await _pump(tester, DecisionCard(item: _assignment(workId: 'MP-20261121-0533')));
    expect(find.textContaining('MP-20261121-0533'), findsOneWidget);
    expect(find.textContaining("so'm"), findsNothing, reason: 'no sums');
    // 2026-11-27: yagona bosh — avatar va ism ("Mijoz" yozuvisiz).
    expect(find.text(l.sellerWorkFactClient), findsNothing);
    expect(find.text('Jasur Toshmatov'), findsOneWidget);
    expect(find.text("Mehnat nizosi bo'yicha da'vo arizasi"), findsOneWidget);
    expect(find.byType(ClientQuestion), findsOneWidget);
    expect(find.text(l.coreKitReadMore), findsOneWidget, reason: 'the long question fades and offers "More"');
    // Prototipda yo'q: manba yozuvi (raqam bor), halqa, kanal qatori, "To'langan".
    expect(find.text(l.sellerKitSourceAssignment), findsNothing);
    expect(find.textContaining(l.sellerWorkChannelVideo), findsNothing);
    final bar = _bar(tester);
    expect(bar.title, l.sellerKitAnswerNow);
    // Ixcham bar; nima bo'lishi — ostida kulrang izoh.
    expect(bar.text, isEmpty);
    expect(find.text(l.sellerOrdersAnswerAssignHint), findsOneWidget);
    expect(bar.tone, StateBarTone.info);
    expect(bar.time, matches(RegExp(r'^2[34]:\d\d$')));
    expect(find.widgetWithText(WideButton, l.sellerWorkAccept), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.sellerWorkDecline), findsOneWidget);
    await _close(tester);
  });

  testWidgets('no work number: the source on the left; no client name: no client block', (tester) async {
    final l = await _pump(tester, DecisionCard(item: _offer()));
    expect(find.text(l.sellerKitSourceOffer), findsOneWidget);
    expect(find.text(l.sellerWorkFactClient), findsNothing, reason: 'the client is hidden in an offer');
    await _close(tester);
  });

  testWidgets('"More" opens the whole question and "Less" closes it', (tester) async {
    final l = await _pump(tester, DecisionCard(item: _assignment()));
    final q = find.byType(ClientQuestion);
    final shut = tester.getSize(q).height;
    await tester.tap(find.text(l.coreKitReadMore));
    await _frames(tester);
    expect(find.text(l.coreKitReadLess), findsOneWidget);
    expect(tester.getSize(q).height, greaterThan(shut));
    await tester.tap(find.text(l.coreKitReadLess));
    await _frames(tester);
    expect(tester.getSize(q).height, closeTo(shut, 0.5));
    await _close(tester);
  });

  testWidgets('less than 5 minutes left: the countdown turns red', (tester) async {
    await _pump(tester, DecisionCard(item: _assignment(left: const Duration(minutes: 4, seconds: 30))));
    expect(_bar(tester).tone, StateBarTone.danger);
    await _close(tester);
  });

  testWidgets('more than 5 minutes: blue', (tester) async {
    await _pump(tester, DecisionCard(item: _assignment(left: const Duration(minutes: 5, seconds: 30))));
    expect(_bar(tester).tone, StateBarTone.info);
    await _close(tester);
  });

  testWidgets('deadline passed: red "time is over", no buttons', (tester) async {
    final l = await _pump(tester, DecisionCard(item: _assignment(left: const Duration(minutes: -1))));
    final bar = _bar(tester);
    expect(bar.title, l.sellerWorkRespondOver);
    expect(bar.tone, StateBarTone.danger);
    expect(find.byType(WideButton), findsNothing);
    await _close(tester);
  });

  testWidgets('accept_orders off: read-only — grey reason with the time, no buttons', (tester) async {
    final l = await _pump(tester, DecisionCard(item: _assignment()), acceptOrders: false);
    final bar = _bar(tester);
    expect(bar.title, l.sellerKitReadOnlyTitle);
    expect(bar.tone, StateBarTone.neutral);
    expect(bar.time, isNotEmpty);
    expect(find.byType(WideButton), findsNothing);
    await _close(tester);
  });

  testWidgets('offer: "Offer" on the left, another-specialist hint, not paid', (tester) async {
    final l = await _pump(tester, DecisionCard(item: _offer()));
    expect(find.text(l.sellerKitSourceOffer), findsOneWidget);
    expect(find.text(l.sellerOrdersAnswerOfferHint), findsOneWidget);
    await _close(tester);
  });

  testWidgets('accept: app action sheet (not a dialog) → POST accept → "Accepted" and "Open the order"', (
    tester,
  ) async {
    final api = FakeWorkApi({'POST /orders/mo-1/accept': (_, _) => const <String, dynamic>{}});
    final l = await _pump(tester, DecisionCard(item: _assignment()), api: api);
    await tester.tap(find.widgetWithText(WideButton, l.sellerWorkAccept));
    await _frames(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ActionSheet), findsOneWidget);
    expect(find.text(l.sellerWorkAcceptConfirmTitle), findsOneWidget);
    expect(api.calls, isNot(contains('POST /orders/mo-1/accept')), reason: 'nothing is sent before the confirmation');
    // Tasdiq oynasi (matnsiz) sudrab yopiladi — tutqich bor; yopilsa hech narsa yuborilmaydi.
    final handle = find.byKey(const ValueKey('sheet-handle'));
    expect(handle, findsOneWidget);
    await tester.dragFrom(tester.getCenter(handle), const Offset(0, 700));
    await _frames(tester);
    expect(find.byType(ActionSheet), findsNothing);
    expect(api.calls, isEmpty);
    await tester.tap(find.widgetWithText(WideButton, l.sellerWorkAccept));
    await _frames(tester);

    await tester.tap(find.text(l.sellerWorkAcceptConfirmYes));
    await _frames(tester);
    expect(api.count('POST /orders/mo-1/accept'), 1);
    expect(find.byType(ActionSheet), findsNothing);
    expect(_bar(tester).title, l.sellerWorkAccepted);
    expect(find.widgetWithText(WideButton, l.sellerWorkOpenOrder), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.sellerWorkAccept), findsNothing);
    await _close(tester);
  });

  testWidgets('decline: reason capsules, "Other" needs a note, the web body is sent', (tester) async {
    final api = FakeWorkApi({'POST /orders/mo-1/decline': (_, _) => const <String, dynamic>{}});
    final l = await _pump(tester, DecisionCard(item: _assignment()), api: api);
    await tester.tap(find.widgetWithText(WideButton, l.sellerWorkDecline));
    await _frames(tester);
    final sheet = find.byType(ActionSheet);
    expect(sheet, findsOneWidget);
    expect(find.text(l.sellerKitDeclineTitle), findsOneWidget);
    expect(find.text(l.sellerWorkReasonBusy), findsOneWidget);
    // Izoh ixtiyoriy — oyna sudrab yopiladi (tutqich bor).
    expect(find.byKey(const ValueKey('sheet-handle')), findsOneWidget);

    await tester.tap(find.text(l.sellerWorkReasonOther));
    await _frames(tester);
    final confirm = find.descendant(of: sheet, matching: find.widgetWithText(WideButton, l.sellerWorkDecline));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await _frames(tester);
    expect(find.text(l.sellerKitDeclineNoteNeeded), findsOneWidget);
    expect(api.calls, isEmpty);

    await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), 'Ish hajmi katta');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await _frames(tester);
    expect(api.bodies['POST /orders/mo-1/decline'], {
      'reason_code': 'other',
      'reason_text': 'Ish hajmi katta',
      'reason': 'Ish hajmi katta',
      'note': 'Ish hajmi katta',
    });
    expect(find.byType(ActionSheet), findsNothing);
    expect(_bar(tester).title, l.sellerWorkDeclined);
    await _close(tester);
  });

  testWidgets('409 on accept: "another provider took it"; 403: the reason, buttons hidden', (tester) async {
    final api = FakeWorkApi({
      'POST /orders/mo-1/accept': (_, _) => throw ApiError(409),
      'POST /orders/mo-2/accept': (_, _) => throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
    });
    var l = await _pump(tester, DecisionCard(item: _assignment()), api: api);
    await tester.tap(find.widgetWithText(WideButton, l.sellerWorkAccept));
    await _frames(tester);
    await tester.tap(find.text(l.sellerWorkAcceptConfirmYes));
    await _frames(tester);
    expect(_bar(tester).title, l.sellerWorkOrderTaken);
    expect(find.byType(WideButton), findsNothing);
    await _close(tester);

    l = await _pump(
      tester,
      DecisionCard(item: _assignment(id: 'mo-2')),
      api: api,
    );
    await tester.tap(find.widgetWithText(WideButton, l.sellerWorkAccept));
    await _frames(tester);
    await tester.tap(find.text(l.sellerWorkAcceptConfirmYes));
    await _frames(tester);
    expect(_bar(tester).title, "Ruxsat yo'q");
    expect(_bar(tester).tone, StateBarTone.neutral);
    expect(find.byType(WideButton), findsNothing);
    await _close(tester);
  });

  testWidgets('an answer made elsewhere (inbox, order page) shows here too', (tester) async {
    final api = FakeWorkApi({'POST /orders/mo-1/accept': (_, _) => const <String, dynamic>{}});
    final l = await _pump(tester, DecisionCard(item: _assignment()), api: api);
    final container = ProviderScope.containerOf(tester.element(find.byType(DecisionCard)));
    await container.read(answerProvider.notifier).accept('mo-1');
    await _frames(tester);
    expect(_bar(tester).title, l.sellerWorkAccepted);
    await _close(tester);
  });

  testWidgets('document request: first-come hint and one "Take this case" button', (tester) async {
    final l = await _pump(
      tester,
      DecisionCard(item: _doc()),
      api: FakeWorkApi({
        'GET /call-center/document-requests/open': (_, _) => const {'items': <Object>[]},
      }),
    );
    expect(find.text(l.sellerKitSourceDocument), findsWidgets);
    expect(find.text(l.sellerKitDocHint), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.sellerWorkDocClaim), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.sellerWorkAccept), findsNothing);
    await _close(tester);
  });

  group('layout: 320–430 pt × uz / uz_Cyrl / ru / en × text ×1 / ×1.3 / ×2 (real fonts)', () {
    setUpAll(loadPreviewFonts);

    for (final width in [320.0, 375.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final text in [1.0, 1.3, 2.0]) {
          testWidgets('$lang ${width.toInt()} ×$text', (tester) async {
            await _pump(
              tester,
              DecisionCard(item: _assignment()),
              width: width,
              text: text,
              lang: lang,
              height: 2400,
            );
            await tester.pump(const Duration(milliseconds: 400));
            expect(tester.takeException(), isNull);
            for (final e in find.byType(RichText).evaluate()) {
              final p = e.renderObject! as RenderParagraph;
              if (!p.attached || !p.hasSize) continue;
              final s = p.text.toPlainText();
              expect(p.didExceedMaxLines, isFalse, reason: '"$s" is cut');
              expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: '"$s"');
            }
            for (final b in find.byType(WideButton).evaluate()) {
              expect(tester.getSize(find.byWidget(b.widget)).height, greaterThanOrEqualTo(48));
            }
            // Prototipdagidek teng ikki tugma (chapda "Rad etish"); tor joyda (320 pt yoki
            // katta matn) nomlar yarim enga sig'masa — ustma-ust, asosiysi tepada.
            final l = AppLocalizations.of(tester.element(find.byType(DecisionCard)));
            final yes = tester.getRect(find.widgetWithText(WideButton, l.sellerWorkAccept));
            final no = tester.getRect(find.widgetWithText(WideButton, l.sellerWorkDecline));
            if (yes.top == no.top) {
              expect(no.right, lessThan(yes.left));
              expect(no.width, closeTo(yes.width, 0.5));
            } else {
              expect(yes.bottom, lessThanOrEqualTo(no.top));
            }
            if (width >= 375 && text == 1 && lang != 'ru') {
              expect(yes.top, no.top, reason: 'side by side on a regular phone');
            }
            // Oynalarning haqiqiy sarlavhalari ham (tasdiq va rad etish): so'z
            // o'rtasidan bo'linmaydi, hech narsa kesilmaydi.
            for (final (button, title) in [
              (l.sellerWorkAccept, l.sellerWorkAcceptConfirmTitle),
              (l.sellerWorkDecline, l.sellerKitDeclineTitle),
            ]) {
              await tester.tap(find.widgetWithText(WideButton, button).first);
              await _frames(tester, 6);
              expect(find.text(title), findsOneWidget, reason: '$lang $width ×$text "$title"');
              _expectWhole(tester, '$lang $width ×$text sheet "$title"');
              await tester.binding.handlePopRoute();
              await _frames(tester, 6);
              expect(find.byType(ActionSheet), findsNothing);
            }
            await _close(tester);
          });
        }
      }
    }
  });

  testWidgets('dark theme: draws without errors, red stays red under 5 minutes', (tester) async {
    await _pump(tester, DecisionCard(item: _assignment(left: const Duration(minutes: 3))), dark: true);
    expect(tester.takeException(), isNull);
    expect(_bar(tester).tone, StateBarTone.danger);
    await _close(tester);
  });
}
