import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_feedback_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_composer.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_list_skeleton.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_message_bubble.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_ticket_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

import 'support_fakes.dart';

void main() {
  late FakeSupportApi api;

  setUp(() => api = FakeSupportApi());

  group('SupportScreen', () {
    testWidgets('loading, then active and closed sections; a tap opens the chat', (tester) async {
      api.ticketRows.addAll([
        ticketJson(
          't1',
          subject: 'Karta ishlamayapti',
          status: 'waiting_operator',
          priority: 'high',
          unread: 2,
          lastMessage: 'Operator: tekshiryapmiz',
          at: '2026-11-12T09:00:00Z',
        ),
        ticketJson(
          't2',
          subject: 'Tarif savoli',
          status: 'resolved',
          category: 'subscription',
          at: '2026-11-11T09:00:00Z',
        ),
      ]);
      api.details['t1'] = api.ticketRows.first;
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Assalomu alaykum, tekshiryapmiz')];
      api.ticketsGate = Completer<void>();
      // Baland ekran: tepadagi qo'ng'iroq markazi kartasi va qidiruvdan keyin ham ikkala bo'lim ko'rinsin.
      tester.view.physicalSize = const Size(400 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(supportTestApp(api));
      await tester.pump();
      expect(find.byType(SupportListSkeleton), findsOneWidget);

      api.ticketsGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Yordam markazi'), findsOneWidget);
      expect(find.text('Faol suhbatlar'), findsOneWidget);
      expect(find.text('Yakunlangan suhbatlar'), findsOneWidget);
      expect(find.byType(SupportTicketTile), findsNWidgets(2));
      expect(find.text('Karta ishlamayapti'), findsOneWidget);
      expect(find.text('Operator: tekshiryapmiz'), findsOneWidget);
      expect(find.text('Operator kutilmoqda'), findsOneWidget);
      expect(find.text('Shoshilinch'), findsOneWidget);
      expect(find.text('Hal qilingan'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Yangi suhbat'), findsOneWidget);

      await tester.tap(find.text('Karta ishlamayapti'));
      await tester.pumpAndSettle();
      expect(find.text('Assalomu alaykum, tekshiryapmiz'), findsOneWidget);
      expect(api.calls, contains('ticket t1'));
    });

    testWidgets('empty state offers a new chat', (tester) async {
      await tester.pumpWidget(supportTestApp(api));
      await tester.pumpAndSettle();
      expect(find.text('Operator bilan hali yozishmagansiz'), findsOneWidget);
      await tester.tap(find.text('Yangi suhbat'));
      await tester.pumpAndSettle();
      expect(find.text('Chatni boshlash'), findsOneWidget);
    });

    testWidgets('error state retries', (tester) async {
      api.ticketsError = ApiError.network();
      await tester.pumpWidget(supportTestApp(api));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorView), findsOneWidget);

      api.ticketsError = null;
      api.ticketRows.add(ticketJson('t1', subject: 'Hisob savoli'));
      await tester.tap(find.text('Qayta urinish'));
      await tester.pumpAndSettle();
      expect(find.text('Hisob savoli'), findsOneWidget);
    });

    testWidgets('pull to refresh reloads the list', (tester) async {
      api.ticketRows.add(ticketJson('t1', subject: 'Birinchi'));
      await tester.pumpWidget(supportTestApp(api));
      await tester.pumpAndSettle();
      api.ticketRows.insert(0, ticketJson('t0', subject: 'Yangi savol', at: '2026-11-13T09:00:00Z'));
      await tester.fling(find.text('Birinchi'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Yangi savol'), findsOneWidget);
      expect(api.calls.where((c) => c == 'tickets active 0/50'), hasLength(2));
      expect(api.calls.where((c) => c == 'tickets closed 0/20'), hasLength(2));
    });

    testWidgets('each section loads more on its own', (tester) async {
      api.ticketRows.addAll([
        ticketJson('a1', subject: 'Eski faol savol', at: '2026-10-01T09:00:00Z'),
        for (var i = 0; i < 21; i++)
          ticketJson(
            'c$i',
            subject: 'Yopiq $i',
            status: 'closed',
            at: DateTime.utc(2026, 11, 12, 0, 59 - i).toIso8601String(),
          ),
      ]);
      await tester.pumpWidget(supportTestApp(api));
      await tester.pumpAndSettle();
      // Eski faol suhbat yakunlanganlar ortida qolib ketmaydi.
      expect(find.text('Faol suhbatlar'), findsOneWidget);
      expect(find.text('Eski faol savol'), findsOneWidget);
      expect(find.byKey(const ValueKey('support-more-active')), findsNothing);

      // Pastga yetganda yakunlanganlarning keyingi sahifasi o'zi yuklanadi.
      final list = find.byType(Scrollable).first;
      await tester.drag(list, const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(api.calls, contains('tickets closed 20/20'));
      expect(api.calls.where((c) => c.startsWith('tickets active')), hasLength(1));
      await tester.drag(list, const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(find.text('Yopiq 20'), findsOneWidget);
      expect(find.byKey(const ValueKey('support-more-closed')), findsNothing);
    });
  });

  group('SupportNewTicketScreen', () {
    testWidgets('?kind=feedback opens «Xato va takliflar» instead of the chat form (w3-account)', (tester) async {
      await tester.pumpWidget(supportTestApp(api, initial: '${Routes.supportNew}?kind=feedback'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SupportFeedbackScreen), findsOneWidget);
      expect(find.text('Matndan aniqlansin'), findsNothing);
      expect(find.text('Chatni boshlash'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('validates, sends the form and opens the new chat', (tester) async {
      await tester.pumpWidget(supportTestApp(api, initial: Routes.supportNew));
      await tester.pumpAndSettle();
      expect(find.text('Matndan aniqlansin'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'ab');
      await tester.pump();
      await tester.tap(find.text('Chatni boshlash'));
      await tester.pumpAndSettle();
      expect(find.text('Kamida 3 ta belgi yozing'), findsOneWidget);
      expect(api.created, isEmpty);

      // Matndan mavzu aniqlanadi.
      await tester.enterText(find.byType(TextFormField), 'Parolni unutdim');
      await tester.pump();
      expect(find.text('Mavzu matndan aniqlandi: Hisob'), findsOneWidget);

      // Mavzuni qo'lda tanlash va "Shoshilinch".
      await tester.tap(find.text('Matndan aniqlansin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Texnik muammo').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pump();

      await tester.tap(find.text('Chatni boshlash'));
      await tester.pumpAndSettle();
      final body = api.created.single;
      expect(body['category'], 'technical');
      expect(body['priority'], 'high');
      expect(body['message'], 'Parolni unutdim');
      // "Murojaat yuborildi" oynasi (15-band) — raqami bilan; "Ajoyib!" dan keyin suhbat.
      expect(find.byType(ProcessBadge), findsOneWidget);
      expect(find.text('Murojaat yuborildi'), findsOneWidget);
      expect(find.textContaining('SUP-0099'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('process-done-button')));
      await tester.pumpAndSettle();
      // Suhbat ekrani ochildi (forma uning o'rniga).
      expect(find.byType(SupportComposer), findsOneWidget);
      expect(find.text('Parolni unutdim'), findsWidgets);
    });

    testWidgets('a contact-blocked answer is shown and the text is kept', (tester) async {
      api.createError = ApiError(422, code: 'platform_contact_blocked');
      await tester.pumpWidget(supportTestApp(api, initial: Routes.supportNew));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Menga 90 123 45 67 ga yozing');
      await tester.pump();
      await tester.tap(find.text('Chatni boshlash'));
      await tester.pumpAndSettle();
      expect(find.textContaining("bog'lanish ma'lumotini yozish mumkin emas"), findsOneWidget);
      expect(find.text('Menga 90 123 45 67 ga yozing'), findsOneWidget);
      expect(find.byType(SupportComposer), findsNothing);
    });

    testWidgets('leaving with text asks first', (tester) async {
      await tester.pumpWidget(supportTestApp(api));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yangi suhbat'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Savolim bor');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text("O'zgarishlar saqlanmasinmi?"), findsOneWidget);
      // Yagona qizil "Saqlanmagan o'zgarishlar" pastki oynasi (Material dialog emas).
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.widget<ActionSheet>(find.byType(ActionSheet)).danger, isTrue);
      await tester.tap(find.text('Saqlamasdan yopish'));
      await tester.pumpAndSettle();
      expect(find.text('Operator bilan hali yozishmagansiz'), findsOneWidget);
    });
  });

  group('SupportTicketScreen', () {
    testWidgets('shows the header and the thread; sends a message', (tester) async {
      api.details['t1'] = ticketJson('t1', subject: 'Karta ishlamayapti', status: 'claimed', operatorName: 'Dilshod');
      api.messageRows['t1'] = [
        messageJson('m1', 't1', 'Kartam ishlamayapti', sender: 'me', senderName: 'Aziz', at: '2026-11-10T09:00:00Z'),
        messageJson('m2', 't1', 'Raqamingiz +998 90 123 45 67 mi?', role: 'operator', at: '2026-11-10T09:01:00Z'),
        messageJson(
          'm3',
          't1',
          'Operator ulandi',
          type: 'system',
          sender: '',
          senderName: '',
          at: '2026-11-10T09:00:30Z',
        ),
      ];
      await tester.pumpWidget(supportTestApp(api, initial: Routes.supportTicket('t1')));
      await tester.pumpAndSettle();
      expect(find.text('Karta ishlamayapti'), findsOneWidget);
      // Tizim xabari (vaqti bilan) va holat belgisi.
      expect(find.textContaining('Operator ulandi · '), findsOneWidget);
      expect(find.text('Operator ulandi'), findsOneWidget);
      expect(find.text('Dilshod'), findsOneWidget);
      expect(find.text('Dilshod · Operator'), findsOneWidget);
      expect(find.text('Kartam ishlamayapti'), findsOneWidget);
      // Operator xabaridagi telefon yashirilgan.
      expect(find.text('Raqamingiz +998 90 *** ** 67 mi?'), findsOneWidget);
      expect(find.byType(SupportMessageBubble), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'Ha, shu raqam');
      await tester.pump();
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pumpAndSettle();
      expect(api.sent.single, ('t1', 'Ha, shu raqam'));
      expect(find.text('Ha, shu raqam'), findsOneWidget);
      expect(find.byType(SupportMessageBubble), findsNWidgets(3));
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, isEmpty);
    });

    testWidgets('a send error keeps the text and shows the reason', (tester) async {
      api.details['t1'] = ticketJson('t1', status: 'claimed');
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom', sender: 'me')];
      api.sendError = ApiError(422, code: 'platform_contact_blocked');
      await tester.pumpWidget(supportTestApp(api, initial: Routes.supportTicket('t1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'telegram: @aziz_uz');
      await tester.pump();
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pumpAndSettle();
      expect(find.textContaining("bog'lanish ma'lumotini yozish mumkin emas"), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'telegram: @aziz_uz');
    });

    testWidgets('closed chat: resolution, reopen with a reason, then the composer', (tester) async {
      api.details['t1'] = ticketJson(
        't1',
        subject: 'Tarif savoli',
        status: 'resolved',
        resolution: 'Tarif almashtirildi',
      );
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Tarifni almashtiring', sender: 'me')];
      await tester.pumpWidget(supportTestApp(api, initial: Routes.supportTicket('t1')));
      await tester.pumpAndSettle();
      expect(find.text('Suhbat yakunlandi'), findsOneWidget);
      expect(find.text('Tarif almashtirildi'), findsOneWidget);
      expect(find.byType(SupportComposer), findsNothing);

      await tester.tap(find.text('Qayta ochish'));
      await tester.pumpAndSettle();
      // Ilovaning sabab oynasi: belgi, sarlavha, izoh va ustma-ust tugmalar (yonma-yon emas — nom kesilmaydi).
      expect(find.byType(ReasonSheet), findsOneWidget);
      final reopen = tester.getRect(find.widgetWithText(WideButton, 'Qayta ochish'));
      final back = tester.getRect(find.widgetWithText(WideButton, 'Orqaga'));
      expect(reopen.bottom, lessThanOrEqualTo(back.top), reason: 'stacked, the main one on top');
      expect(find.byKey(const ValueKey('sheet-handle')), findsNothing, reason: 'a typed reason is not dragged away');
      await tester.enterText(find.byType(TextFormField), 'Hali ham ishlamayapti');
      await tester.tap(find.widgetWithText(WideButton, 'Qayta ochish'));
      await tester.pumpAndSettle();
      expect(api.reopened.single, ('t1', 'Hali ham ishlamayapti'));
      expect(find.byType(SupportComposer), findsOneWidget);
      expect(find.text('Suhbat qayta ochildi. Operatorga yozishingiz mumkin'), findsOneWidget);
    });

    testWidgets('a missing chat says so', (tester) async {
      api.messagesError = ApiError(404, message: 'Not Found');
      await tester.pumpWidget(supportTestApp(api, initial: Routes.supportTicket('nope')));
      await tester.pumpAndSettle();
      expect(find.text('Suhbat topilmadi'), findsOneWidget);
      expect(find.byType(SupportComposer), findsNothing);
    });

    testWidgets('an attachment from another site is not downloaded', (tester) async {
      api.details['t1'] = ticketJson('t1', status: 'claimed');
      api.messageRows['t1'] = [
        messageJson(
          'm1',
          't1',
          '',
          attachments: [
            {'name': 'chek.pdf', 'url': '/support/files/1'},
            {'name': 'tashqi.pdf', 'url': 'https://cdn.example/tashqi.pdf'},
          ],
        ),
      ];
      await tester.pumpWidget(supportTestApp(api, initial: Routes.supportTicket('t1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('tashqi.pdf'));
      await tester.pumpAndSettle();
      expect(find.text("Bu faylni ilovada ochib bo'lmaydi."), findsOneWidget);
      expect(api.downloads, isEmpty);
    });
  });
}
