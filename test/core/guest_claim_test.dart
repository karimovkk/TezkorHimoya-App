import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/guest_claim.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

import '../features/profile/fake_api.dart';

// Mehmon AI suhbatlarini hisobga o'tkazish (2026-11-23): `POST
// /clients/me/claim-guest {guest_client_id, guest_token}` — kirgandan keyin bir
// marta. Tarmoq yo'q — so'rov FakeApi da.

/// Xotiradagi himoyalangan xotira (faqat mehmon tokeni).
class _Store extends SecureStore {
  String? token;

  @override
  Future<String?> readGuestAiToken() async => token;

  @override
  Future<void> saveGuestAiToken(String? value) async => token = value;
}

Future<Prefs> _prefs([String? id]) async {
  SharedPreferences.setMockInitialValues({'guest_ai_client_id': ?id});
  return Prefs(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no guest session (no id or no token) — nothing is sent', () async {
    final api = FakeApi((_, _, _) => const {'ok': true});
    expect(await claimGuestChats(api: api, prefs: await _prefs(), store: _Store()..token = 'gt'), isFalse);
    expect(await claimGuestChats(api: api, prefs: await _prefs('g-1'), store: _Store()), isFalse);
    expect(api.calls, isEmpty);
  });

  test('success: the chats move and the guest session is dropped', () async {
    final api = FakeApi((_, _, _) => const {'claimed': 2});
    final prefs = await _prefs('g-1');
    final store = _Store()..token = 'gt-secret';
    expect(await claimGuestChats(api: api, prefs: prefs, store: store), isTrue);
    expect(api.calls.single.method, 'POST');
    expect(api.calls.single.path, '/clients/me/claim-guest');
    expect(api.calls.single.body, {'guest_client_id': 'g-1', 'guest_token': 'gt-secret'});
    expect(store.token, isNull);
    expect(prefs.guestAiClientId, isEmpty);
  });

  test('403 guest_token_invalid drops the session silently; a network error keeps it for the next sign-in', () async {
    final invalid = FakeApi(
      (_, _, _) => throw ApiError.fromResponse(403, {
        'detail': {'code': 'guest_token_invalid'},
      }),
    );
    final prefs = await _prefs('g-1');
    final store = _Store()..token = 'gt';
    expect(await claimGuestChats(api: invalid, prefs: prefs, store: store), isTrue);
    expect(store.token, isNull);
    expect(prefs.guestAiClientId, isEmpty);

    final offline = FakeApi((_, _, _) => throw ApiError.network());
    final kept = await _prefs('g-2');
    final keptStore = _Store()..token = 'gt-2';
    expect(await claimGuestChats(api: offline, prefs: kept, store: keptStore), isFalse);
    expect(keptStore.token, 'gt-2');
    expect(kept.guestAiClientId, 'g-2');

    // Boshqa 403 (masalan, mijoz emas) — sessiya tashlanmaydi.
    final other = FakeApi((_, _, _) => throw ApiError.fromResponse(403, {'detail': 'Ruxsat yo\'q'}));
    final otherStore = _Store()..token = 'gt-3';
    expect(await claimGuestChats(api: other, prefs: await _prefs('g-3'), store: otherStore), isFalse);
    expect(otherStore.token, 'gt-3');
  });
}
