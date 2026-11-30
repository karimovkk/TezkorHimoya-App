import '../network/api_client.dart';
import '../network/api_error.dart';
import '../storage/prefs.dart';
import '../storage/secure_storage.dart';

/// Mehmon AI suhbatlarini hisobga o'tkazish (2026-11-23): kirish yoki
/// ro'yxatdan o'tishdan keyin bir marta `POST /clients/me/claim-guest
/// {guest_client_id, guest_token}` — qurilmada mehmon sessiyasi bo'lsa
/// (`Prefs.guestAiClientId` va `X-Guest-Token`). Suhbatlar (va ularning
/// shartnomalari) hisobga o'tadi; so'rov idempotent.
///
/// Natija:
/// - muvaffaqiyat yoki 403 `guest_token_invalid` — mehmon sessiyasi jim
///   tashlanadi (keyingi mehmon suhbati yangi UUID bilan boshlanadi);
/// - tarmoq yoki server xatosi — sessiya qoladi, keyingi kirishda yana.
///
/// true — sessiya tashlandi. Token hech qachon log qilinmaydi.
Future<bool> claimGuestChats({required ApiClient api, required Prefs prefs, required SecureStore store}) async {
  final id = prefs.guestAiClientId?.trim() ?? '';
  final token = (await store.readGuestAiToken())?.trim() ?? '';
  if (id.isEmpty || token.isEmpty) return false;
  try {
    // 403 `guest_token_invalid` — sessiyaga hodisa emas (keraksiz `/auth/me` qayta o'qilmasin).
    await ApiClient.withSilentForbidden(
      () => api.post('/clients/me/claim-guest', body: {'guest_client_id': id, 'guest_token': token}),
    );
  } on ApiError catch (e) {
    if (!(e.isForbidden && e.errorCode == 'guest_token_invalid')) return false;
  }
  await store.saveGuestAiToken(null);
  // Bo'sh — "yo'q" (keyingi mehmon suhbati yangi UUID oladi).
  await prefs.setGuestAiClientId('');
  return true;
}
