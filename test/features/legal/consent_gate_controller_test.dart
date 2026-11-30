import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_docs.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_queue.dart';

class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;

  void set(SessionState s) => state = s;
}

class _Repo implements LegalRepository {
  List<ConsentDoc> docs = const [];
  List<MyConsentRow> rows = const [];
  Object? listError;
  final results = <String, ConsentAcceptResult>{};
  final calls = <String>[];

  @override
  Future<List<ConsentDoc>> listDocs(String lang) async {
    calls.add('list $lang');
    final e = listError;
    if (e != null) throw e;
    return docs;
  }

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async {
    calls.add('me $lang');
    return rows;
  }

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async {
    calls.add('accept $id $version');
    return results[id] ?? const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);
  }

  @override
  Future<ConsentDoc> getDoc(String id, String lang) => throw UnimplementedError();

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) => throw UnimplementedError();
}

SessionState _signedIn(String role, {String phone = '+998901234567'}) => SessionState(
      status: AuthStatus.signedIn,
      user: AppUser.fromJson({'id': 'u1', 'role': role, 'phone': phone}),
    );

Future<void> _settle() async {
  for (var i = 0; i < 30; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

final _privacy = ConsentDoc.fromJson({'id': 'p1', 'slug': 'privacy', 'version': '1.0', 'title': 'Maxfiylik'});
final _offer = ConsentDoc.fromJson({'id': 'o1', 'slug': 'user_offer', 'version': '2.0', 'title': 'Oferta'});
final _org = ConsentDoc.fromJson({'id': 'g1', 'slug': 'organization_agreement', 'version': '1.0'});

MyConsentRow _row(String id, String slug, String version, {bool reaccept = false}) => MyConsentRow.fromJson({
      'consent_id': id,
      'slug': slug,
      'version': version,
      'accepted': true,
      'requires_reaccept': reaccept,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Repo repo;
  late _Session session;
  late Prefs prefs;
  late ProviderContainer container;

  ConsentGateStatus status() => container.read(consentGateProvider);

  /// Qurilmadagi navbat: yozuvlar, egasi (telefon) va saqlangan vaqti.
  Future<void> queued(List<String> items, {String phone = '+998901234567', DateTime? savedAt}) async {
    await prefs.setPendingConsents(items);
    await prefs.setPendingConsentsOwner(ConsentQueue.phoneKey(phone));
    await prefs.setPendingConsentsSavedAt((savedAt ?? DateTime.now()).millisecondsSinceEpoch);
  }

  Future<void> boot(SessionState s) async {
    session = _Session(s);
    container = ProviderContainer(
      overrides: [
        legalRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(() => session),
        prefsProvider.overrideWithValue(prefs),
        langCodeProvider.overrideWithValue('ru'),
      ],
    );
    addTearDown(container.dispose);
    container.listen(consentGateProvider, (_, _) {});
    await _settle();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
    repo = _Repo()..docs = [_privacy, _offer, _org];
  });

  test('signed out and staff are never gated and call nothing', () async {
    await boot(const SessionState(status: AuthStatus.signedOut));
    expect(status(), ConsentGateStatus.unknown);
    session.set(_signedIn('admin'));
    await _settle();
    expect(status(), ConsentGateStatus.unknown);
    expect(repo.calls, isEmpty);
  });

  test('client who accepted the current versions is satisfied (advocate-only docs ignored)', () async {
    repo.rows = [_row('p1', 'privacy', '1.0'), _row('o1', 'user_offer', '2.0')];
    await boot(_signedIn('client'));
    expect(repo.calls, ['list ru', 'me ru']);
    expect(status(), ConsentGateStatus.satisfied);
  });

  test('a new version is required; accepting all posts each and satisfies the gate', () async {
    repo.rows = [_row('p1', 'privacy', '1.0'), _row('o0', 'user_offer', '1.0', reaccept: true)];
    await boot(_signedIn('client'));
    expect(status(), ConsentGateStatus.required);
    final gate = container.read(consentGateDocsProvider);
    expect(gate.docs.map((d) => d.id), ['o1']);
    expect(gate.updated, isTrue);

    await container.read(consentGateProvider.notifier).acceptAll(gate.docs);
    expect(repo.calls.last, 'accept o1 2.0');
    expect(status(), ConsentGateStatus.satisfied);
    expect(container.read(consentGateDocsProvider).docs, isEmpty);
  });

  test('advocates also need the organization agreement', () async {
    repo.rows = [_row('p1', 'privacy', '1.0'), _row('o1', 'user_offer', '2.0')];
    await boot(_signedIn('advokat'));
    expect(status(), ConsentGateStatus.required);
    expect(container.read(consentGateDocsProvider).docs.single.slug, 'organization_agreement');
    expect(container.read(consentGateDocsProvider).updated, isFalse);
  });

  test('queued registration consents are sent first: retry stays queued, refused is kept as refused', () async {
    await queued(['p1|1.0', 'o1|2.0', 'x1|1.0']);
    repo.results['o1'] = const ConsentAcceptResult(ConsentAcceptOutcome.retry, 500);
    repo.results['x1'] = const ConsentAcceptResult(ConsentAcceptOutcome.failed, 404);
    await boot(_signedIn('client'));
    expect(repo.calls, ['accept p1 1.0', 'accept o1 2.0', 'accept x1 1.0', 'list ru', 'me ru']);
    expect(prefs.pendingConsents, ['o1|2.0', 'x1|1.0|refused']);
    // Yuborilgani va navbatdagisi qabul qilingan hisoblanadi.
    expect(status(), ConsentGateStatus.satisfied);
  });

  test('an unreachable server stops the queue and keeps everything for later', () async {
    await queued(['p1|1.0', 'o1|2.0']);
    repo.results['p1'] = const ConsentAcceptResult(ConsentAcceptOutcome.retry, 0);
    await boot(_signedIn('client'));
    expect(repo.calls.where((c) => c.startsWith('accept')), ['accept p1 1.0']);
    expect(prefs.pendingConsents, ['p1|1.0', 'o1|2.0']);
  });

  test('a refused acceptance is never posted again and does not reopen the gate after a restart', () async {
    await boot(_signedIn('client'));
    expect(status(), ConsentGateStatus.required);
    repo.results['o1'] = const ConsentAcceptResult(ConsentAcceptOutcome.failed, 422);
    await container.read(consentGateProvider.notifier).acceptAll(container.read(consentGateDocsProvider).docs);
    expect(status(), ConsentGateStatus.satisfied);
    expect(prefs.pendingConsents, ['o1|2.0|refused']);

    // Ilova qayta ochildi: privacy serverda bor, oferta /me da yo'q (rad etilgan).
    container.dispose();
    repo
      ..rows = [_row('p1', 'privacy', '1.0')]
      ..calls.clear();
    await boot(_signedIn('client'));
    expect(repo.calls, ['list ru', 'me ru']);
    expect(status(), ConsentGateStatus.satisfied);
    expect(prefs.pendingConsents, ['o1|2.0|refused']);
  });

  test('a refused record does not cover a newer version of the document', () async {
    await queued(['o1|1.0|refused']);
    repo.rows = [_row('p1', 'privacy', '1.0')];
    await boot(_signedIn('client'));
    expect(repo.calls.where((c) => c.startsWith('accept')), isEmpty);
    expect(status(), ConsentGateStatus.required);
    expect(container.read(consentGateDocsProvider).docs.single.id, 'o1');
  });

  test('a queue older than 30 days is dropped without posting', () async {
    await queued(['p1|1.0', 'o1|2.0'], savedAt: DateTime.now().subtract(const Duration(days: 31)));
    await boot(_signedIn('client'));
    expect(repo.calls.where((c) => c.startsWith('accept')), isEmpty);
    expect(prefs.pendingConsents, isEmpty);
    expect(prefs.pendingConsentsSavedAt, isNull);
    expect(status(), ConsentGateStatus.required);
  });

  test('a queue whose owner is unknown is never posted', () async {
    await prefs.setPendingConsents(['p1|1.0', 'o1|2.0']);
    await prefs.setPendingConsentsSavedAt(DateTime.now().millisecondsSinceEpoch);
    await boot(_signedIn('client'));
    expect(repo.calls.where((c) => c.startsWith('accept')), isEmpty);
    expect(prefs.pendingConsents, isEmpty);
    expect(status(), ConsentGateStatus.required);
  });

  test('API failure never blocks', () async {
    repo.listError = ApiError.network();
    await boot(_signedIn('client'));
    expect(status(), ConsentGateStatus.unknown);
  });

  test('signing out clears the queue with its owner', () async {
    await queued(['p1|1.0']);
    repo.results['p1'] = const ConsentAcceptResult(ConsentAcceptOutcome.retry, 0);
    await boot(_signedIn('client'));
    expect(prefs.pendingConsents, ['p1|1.0']);
    session.set(const SessionState(status: AuthStatus.signedOut));
    await _settle();
    expect(status(), ConsentGateStatus.unknown);
    expect(prefs.pendingConsents, isEmpty);
    expect(prefs.pendingConsentsOwner, isNull);
  });

  test('a registration queue for another phone is not sent for this account', () async {
    await boot(const SessionState(status: AuthStatus.signedOut));
    await container.read(consentQueueProvider).saveRegistration([_privacy], phone: '+998 90 777 77 77');
    expect(prefs.pendingConsents, ['p1|1.0']);
    session.set(_signedIn('client', phone: '+998901234567'));
    await _settle();
    expect(repo.calls.where((c) => c.startsWith('accept')), isEmpty);
    expect(prefs.pendingConsents, isEmpty);
    expect(status(), ConsentGateStatus.required);
  });

  test('after a restart the registration queue still belongs to its phone only', () async {
    await boot(const SessionState(status: AuthStatus.signedOut));
    await container.read(consentQueueProvider).saveRegistration([_privacy], phone: '+998 90 777 77 77');
    expect(prefs.pendingConsentsOwner, '907777777');

    // Ilova qayta ochildi (xotira bo'sh) va boshqa hisob kirdi.
    container.dispose();
    await boot(_signedIn('client', phone: '+998901234567'));
    expect(repo.calls.where((c) => c.startsWith('accept')), isEmpty);
    expect(prefs.pendingConsents, isEmpty);
    expect(prefs.pendingConsentsOwner, isNull);
    expect(status(), ConsentGateStatus.required);
  });

  test('after a restart the owner of the registration queue still gets it posted', () async {
    await boot(const SessionState(status: AuthStatus.signedOut));
    await container.read(consentQueueProvider).saveRegistration([_privacy, _offer], phone: '+998 90 123 45 67');

    container.dispose();
    await boot(_signedIn('client', phone: '998901234567'));
    expect(repo.calls.where((c) => c.startsWith('accept')), ['accept p1 1.0', 'accept o1 2.0']);
    expect(prefs.pendingConsents, isEmpty);
    expect(status(), ConsentGateStatus.satisfied);
  });
}
