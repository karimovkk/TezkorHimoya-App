import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_text.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_tile.dart';

import '../../helpers/app_harness.dart';

const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

NotificationItem _item(String? event, Map<String, dynamic> data, {String title = '', String body = ''}) =>
    NotificationItem.fromJson({
      'id': 'n-1',
      'kind': 'in_app',
      'title': title,
      'body': body,
      'data': {'event': ?event, ...data},
      'created_at': '2026-11-12T10:00:00Z',
    });

/// Backend sarlavha va matni (2026-11-18): o'zbek interfeysida ilova yozuvida —
/// kirill va yangi lotin; odam yozgan chat xabari o'zgarmaydi.
void main() {
  final cyrl = lookupAppLocalizations(_cyrl);
  final latn = lookupAppLocalizations(_latn);
  final uz = lookupAppLocalizations(const Locale('uz'));
  final en = lookupAppLocalizations(const Locale('en'));

  group('notificationText', () {
    test('a server title and body follow the Uzbek script', () {
      final n = _item('identity_verified', {}, title: 'Hisob tasdiqlandi', body: "Shaxsiy ma'lumotlar tekshirildi");
      expect(notificationText(cyrl, n), (title: 'Ҳисоб тасдиқланди', body: 'Шахсий маълумотлар текширилди'));
      expect(notificationText(latn, n), (title: 'Hisob tasdiqlandi', body: 'Şaxsiy maʼlumotlar tekşirildi'));
      expect(notificationText(uz, n), (title: 'Hisob tasdiqlandi', body: "Shaxsiy ma'lumotlar tekshirildi"));
    });

    test('a Cyrillic catalog name in a template is Latin for uz and en', () {
      final n = _item('marketplace_purchase_approved', {}, body: 'Ижара шартномасини текшириш');
      expect(notificationText(uz, n).body, contains('Ijara shartnomasini tekshirish'));
      expect(notificationText(en, n).body, contains('Ijara shartnomasini tekshirish'));
      expect(notificationText(cyrl, n).body, contains('Ижара шартномасини текшириш'));
    });

    test('template values from the server are converted, ids and names are not', () {
      final n = _item('order_created', {'order_work_id': 'ORD-77', 'status': 'new'}, body: 'Mehnat nizosi');
      final body = notificationText(cyrl, n).body;
      expect(body, contains('Меҳнат низоси'));
      expect(body, contains('ORD-77'));
      final call = _item('meeting_invite', {'caller_name': 'Dilnoza Rahimova'});
      expect(notificationText(cyrl, call).body, contains('Dilnoza Rahimova'));
      // Ism matn bo'lib kelsa ham — ism.
      final byBody = _item('meeting_invite', {}, body: 'Dilnoza Rahimova');
      expect(notificationText(cyrl, byBody).body, contains('Dilnoza Rahimova'));
    });

    test('a chat message (typed by a person) stays exactly as written', () {
      final n = _item('secure_chat_message', {'room_id': 'r-1'}, body: "Salom, ertaga ko'rishamiz");
      expect(notificationText(cyrl, n).body, "Salom, ertaga ko'rishamiz");
      expect(notificationText(latn, n).body, "Salom, ertaga ko'rishamiz");
    });
  });

  group('NotificationTile', () {
    Future<void> pump(WidgetTester tester, NotificationItem n, Locale locale) => tester.pumpWidget(
      appHarness(
        Scaffold(
          body: NotificationTile(item: n, onTap: () {}),
        ),
        locale: locale,
      ),
    );

    testWidgets('renders the server text in Cyrillic and in the new alphabet', (tester) async {
      final n = _item(null, {}, title: "Hujjat tayyor bo'ldi", body: "Ish bo'yicha xulosa yuklandi");
      await pump(tester, n, _cyrl);
      expect(find.text('Ҳужжат тайёр бўлди'), findsOneWidget);
      expect(find.text('Иш бўйича хулоса юкланди'), findsOneWidget);

      await pump(tester, n, _latn);
      await tester.pumpAndSettle();
      expect(find.text('Hujjat tayyor böldi'), findsOneWidget);
      expect(find.text('Iş böyiça xulosa yuklandi'), findsOneWidget);
    });
  });
}
