import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/pending_consent.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_queue.dart';

void main() {
  late Prefs prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
  });

  final privacy = ConsentDoc.fromJson({'id': 'p1', 'slug': 'privacy', 'version': '1.0'});

  int daysAgo(int days) => DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;

  test('the owner and save time are stored with the queue and survive a new instance', () async {
    await ConsentQueue(prefs).saveRegistration([privacy, const ConsentDoc.placeholder('terms')], phone: '+998 90 123 45 67');
    // Ilova qayta ochildi: yangi nusxa faqat Prefs'dan o'qiydi.
    final q = ConsentQueue(prefs);
    expect(q.read(), [const PendingConsent('p1', '1.0')]);
    expect(prefs.pendingConsentsOwner, '901234567');
    expect(prefs.pendingConsentsSavedAt, isNotNull);
    expect(q.belongsTo('998901234567'), isTrue);
    expect(q.belongsTo('+998 90 777 77 77'), isFalse);
    expect(q.belongsTo(''), isFalse);
  });

  test('a queue without an owner belongs to nobody; without a save time or after 30 days it reads empty', () async {
    await prefs.setPendingConsents(['p1|1.0']);
    final q = ConsentQueue(prefs);
    expect(q.belongsTo('+998901234567'), isFalse);
    expect(q.read(), isEmpty);
    expect(q.isEmpty, isFalse);

    await prefs.setPendingConsentsSavedAt(daysAgo(31));
    expect(q.read(), isEmpty);
    await prefs.setPendingConsentsSavedAt(daysAgo(29));
    expect(q.read(), [const PendingConsent('p1', '1.0')]);
  });

  test('add never takes over another owner\'s items; replace keeps the owner; clear removes everything', () async {
    final q = ConsentQueue(prefs);
    await q.saveRegistration([privacy], phone: '+998907777777');
    await q.add([const PendingConsent('o1', '2.0')], ownerPhone: '+998901234567');
    expect(q.read(), [const PendingConsent('o1', '2.0')]);
    expect(prefs.pendingConsentsOwner, '901234567');

    await q.add([const PendingConsent('x1', '1.0').asRefused()], ownerPhone: '+998901234567');
    expect(prefs.pendingConsents, ['o1|2.0', 'x1|1.0|refused']);

    await q.replace([const PendingConsent('x1', '1.0', refused: true)]);
    expect(prefs.pendingConsentsOwner, '901234567');
    expect(q.read().single.refused, isTrue);

    await q.clear();
    expect(prefs.pendingConsents, isEmpty);
    expect(prefs.pendingConsentsOwner, isNull);
    expect(prefs.pendingConsentsSavedAt, isNull);
  });
}
