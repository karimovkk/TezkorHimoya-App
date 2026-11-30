import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../calls/active_call.dart';
import '../network/api_client.dart';
import '../network/api_error.dart';
import '../network/json_read.dart';
import '../providers.dart';
import '../storage/secure_storage.dart';
import 'app_user.dart';
import 'guest_claim.dart';
import 'role_policy.dart';
import 'seller_access.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Bir martalik xabarlar (ekranda SnackBar sifatida ko'rsatiladi).
enum SessionNotice {
  /// Sessiya faolsizlik sababli tugadi.
  expired,

  /// Ruxsatlar o'zgardi — endi mumkin bo'lmagan amallar yashirildi.
  accessChanged,

  /// Bu sahifa rolingiz uchun yopilgan.
  pageClosed,
}

class SessionState {
  const SessionState({
    this.status = AuthStatus.unknown,
    this.user,
    this.policy = const RolePolicyState.off(),
    this.seller,
    this.notice,
    this.bootError,
  });

  final AuthStatus status;
  final AppUser? user;
  final RolePolicyState policy;

  /// Faqat advokat/yurist uchun: kabinet holati (cheklangan rejim, amallar).
  final SellerAccess? seller;
  final SessionNotice? notice;

  /// Ilova ochilganda `/auth/me` olib bo'lmadi (internet yo'q) — splash qayta urinadi.
  final ApiError? bootError;

  AppRole? get role => user?.appRole;
  bool get isSignedIn => status == AuthStatus.signedIn && user != null;
  bool get isClient => user?.isClient ?? false;
  bool get isSeller => user?.isSeller ?? false;

  /// Advokat/yurist cheklangan rejimda (tasdiqlanmagan): kabinet yuklanguncha
  /// `account_status == pending` bo'yicha, keyin `limited_access` bo'yicha.
  bool get sellerLimited {
    final u = user;
    if (u == null || !u.isSeller) return false;
    return seller?.limitedAccess ?? u.isPending;
  }

  SessionState copyWith({
    AuthStatus? status,
    AppUser? user,
    RolePolicyState? policy,
    SellerAccess? seller,
    SessionNotice? notice,
    bool clearNotice = false,
    ApiError? bootError,
    bool clearBootError = false,
  }) => SessionState(
    status: status ?? this.status,
    user: user ?? this.user,
    policy: policy ?? this.policy,
    seller: seller ?? this.seller,
    notice: clearNotice ? null : (notice ?? this.notice),
    bootError: clearBootError ? null : (bootError ?? this.bootError),
  );
}

/// Sessiya: kirish, chiqish, `/auth/me`, rol siyosati va kabinet holati.
/// Hamma bo'limlar joriy foydalanuvchini shu yerdan o'qiydi:
/// `ref.watch(sessionProvider).user`.
final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

class SessionController extends Notifier<SessionState> {
  StreamSubscription<ApiEvent>? _events;
  DateTime? _policyFetchedAt;
  DateTime? _meFetchedAt;

  ApiClient get _api => ref.read(apiClientProvider);
  SecureStore get _store => ref.read(secureStoreProvider);

  @override
  SessionState build() {
    _events = _api.events.listen(_onApiEvent);
    ref.onDispose(() => _events?.cancel());
    Future.microtask(bootstrap);
    return const SessionState();
  }

  /// Ilova ochilganda: tokenlar va keshlangan foydalanuvchi bo'yicha holatni tiklaydi.
  Future<void> bootstrap() async {
    final access = await _store.readAccess();
    final refresh = await _store.readRefresh();
    if (access == null && refresh == null) {
      state = const SessionState(status: AuthStatus.signedOut);
      return;
    }
    final cached = await _store.readUser();
    if (cached != null) {
      state = SessionState(
        status: AuthStatus.signedIn,
        user: AppUser.fromJson(cached),
        policy: const RolePolicyState.loading(),
      );
      unawaited(refreshAll());
      return;
    }
    await retryBootstrap();
  }

  /// Splash'dagi "Qayta urinish": `/auth/me` ni qayta so'raydi.
  Future<void> retryBootstrap() async {
    state = state.copyWith(clearBootError: true);
    try {
      final user = await _fetchMe();
      state = SessionState(status: AuthStatus.signedIn, user: user, policy: const RolePolicyState.loading());
      await _afterSignIn();
    } on ApiError catch (e) {
      if (e.isUnauthorized || e.isForbidden) {
        await _store.clear();
        state = const SessionState(status: AuthStatus.signedOut);
      } else {
        state = SessionState(bootError: e);
      }
    }
  }

  /// Login / 2FA / ro'yxatdan o'tish muvaffaqiyatli bo'lganda chaqiriladi.
  /// [user] — javobdagi `user` (bo'lsa); har holda `/auth/me` qayta o'qiladi.
  Future<void> signIn({required String accessToken, String? refreshToken, Map<String, dynamic>? user}) async {
    _api.bumpEpoch();
    await _store.saveTokens(accessToken, refreshToken ?? '');
    AppUser? u = (user != null && user.isNotEmpty) ? AppUser.fromJson(user) : null;
    try {
      u = await _fetchMe();
    } on ApiError {
      if (u == null) rethrow;
      await _store.saveUser(u.raw);
    }
    state = SessionState(status: AuthStatus.signedIn, user: u, policy: const RolePolicyState.loading());
    // Rol siyosati (`GET /me/navigation`) har kirishda qayta o'qiladi
    // (2026-11-23: advokatga qo'shimcha rol berilgan bo'lsa — o'sha profil).
    await _afterSignIn();
    unawaited(_claimGuest());
  }

  /// Mehmon AI suhbatlari hisobga (2026-11-23; faqat mijoz, jim, bir marta).
  Future<void> _claimGuest() async {
    if (state.user?.isClient != true) return;
    try {
      await claimGuestChats(api: _api, prefs: ref.read(prefsProvider), store: _store);
    } catch (_) {
      // Prefs yo'q (ba'zi testlar) yoki xotira ishlamadi — keyingi kirishda yana.
    }
  }

  /// Chiqish: avval lokal holat tozalanadi, keyin serverda sessiya bekor qilinadi.
  ///
  /// Davom etayotgan qo'ng'iroq ENG AVVAL tugatiladi ([hangUpActive]: signal
  /// va `leave`/`end` hali token bilan ketadi, ko'pi bilan 2 s) — keyin
  /// tokenlar o'chiriladi. Aks holda backend qo'ng'iroqni "faol" deb saqlab
  /// qolardi (PIN 10 marta xato va sessiya tugashida ham shu yo'l).
  Future<void> signOut({bool expired = false}) async {
    final wasOut = state.status == AuthStatus.signedOut;
    await hangUpActive(ref);
    // Ilova o'ldirilgan qo'ng'iroq yozuvi (ism bilan) keyingi hisobga qolmasin.
    _clearCallRecord();
    // Kutish paytida boshqa chiqish (masalan, sessiya tugadi) yakunlangan.
    if (!wasOut && state.status == AuthStatus.signedOut) return;
    final access = await _store.readAccess();
    final refresh = await _store.readRefresh();
    _api.bumpEpoch();
    await _store.clear();
    state = SessionState(status: AuthStatus.signedOut, notice: expired ? SessionNotice.expired : null);
    if (!expired && (access != null || refresh != null)) {
      unawaited(_api.revokeSession(access: access, refresh: refresh));
    }
  }

  /// Davom etayotgan qo'ng'iroq yozuvi ([Prefs.activeCall]) o'chiriladi.
  /// `Prefs` yuklanmagan bo'lsa (ba'zi testlar) — hech narsa.
  void _clearCallRecord() {
    try {
      unawaited(ref.read(prefsProvider).clearActiveCall());
    } catch (_) {
      // Prefs yo'q.
    }
  }

  /// `/auth/me`, rol siyosati va (advokat uchun) kabinetni yangilaydi.
  Future<void> refreshAll() async {
    try {
      await refreshUser();
    } on ApiError {
      // Oflayn: keshlangan foydalanuvchi bilan davom etamiz.
    }
    await _afterSignIn();
  }

  /// Faqat `/auth/me` (masalan, 2FA yoki profil o'zgargandan keyin).
  Future<void> refreshUser() async {
    if (!state.isSignedIn) return;
    final user = await _fetchMe();
    if (state.isSignedIn) state = state.copyWith(user: user);
  }

  /// Rol siyosatini qayta yuklaydi (403 `role_page_access_denied` dan keyin).
  Future<void> reloadPolicy() async {
    final user = state.user;
    if (user == null) return;
    try {
      final j = dict(await _api.get('/me/navigation'));
      if (state.user?.id != user.id) return;
      _policyFetchedAt = DateTime.now();
      state = state.copyWith(policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(j)));
    } on ApiError catch (e) {
      if (state.user?.id != user.id) return;
      if (e.isRouteMissing) {
        state = state.copyWith(policy: const RolePolicyState.off());
      } else if (state.policy.policy != null) {
        state = state.copyWith(policy: RolePolicyState(PolicyStatus.cached, state.policy.policy));
      } else {
        state = state.copyWith(policy: const RolePolicyState(PolicyStatus.unavailable));
      }
    }
  }

  /// Kabinet holatini qayta yuklaydi (advokat/yurist). Natija — to'liq kabinet.
  /// [throwOnError] — xatoni chaqiruvchiga qaytaradi (kabinet ekrani xato holatini ko'rsatishi uchun).
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async {
    final user = state.user;
    if (user == null || !user.isSeller) return null;
    try {
      final access = SellerAccess.fromJson(dict(await _api.get('/lawyers/me/cabinet')));
      if (state.user?.id == user.id) state = state.copyWith(seller: access);
      return access;
    } on ApiError {
      if (throwOnError) rethrow;
      return state.seller;
    }
  }

  /// Server amalni bajardi, lekin `/auth/me` hali qayta o'qilmagan bo'lsa
  /// (masalan 2FA yoqildi): foydalanuvchi maydonlarini lokal yangilaydi va
  /// keshga yozadi. Web ham sessiyani shunday yangilaydi
  /// (`update({twoFactorEnabled, twoFactorMethod})`).
  Future<void> patchUser(Map<String, dynamic> patch) async {
    final user = state.user;
    if (user == null || !state.isSignedIn || patch.isEmpty) return;
    final merged = {...user.raw, ...patch};
    state = state.copyWith(user: AppUser.fromJson(merged));
    try {
      await _store.saveUser(merged);
    } catch (_) {
      // Keshga yozilmasa ham joriy sessiya yangilandi; keyingi /auth/me tuzatadi.
    }
  }

  void consumeNotice() {
    if (state.notice != null) state = state.copyWith(clearNotice: true);
  }

  Future<void> _afterSignIn() async {
    final user = state.user;
    if (user == null) return;
    await Future.wait([reloadPolicy(), if (user.isSeller) reloadSellerAccess()]);
  }

  Future<AppUser> _fetchMe() async {
    final body = dict(await _api.get('/auth/me'));
    final j = body['user'] is Map && !body.containsKey('role') ? dict(body['user']) : body;
    final user = AppUser.fromJson(j);
    await _store.saveUser(j);
    _meFetchedAt = DateTime.now();
    return user;
  }

  bool _recent(DateTime? at) => at != null && DateTime.now().difference(at) < const Duration(seconds: 5);

  void _onApiEvent(ApiEvent e) {
    switch (e) {
      case SessionExpiredEvent():
        if (state.status == AuthStatus.signedIn) unawaited(signOut(expired: true));
      case RoleDeniedEvent():
        if (!state.isSignedIn) return;
        state = state.copyWith(notice: SessionNotice.pageClosed);
        if (!_recent(_policyFetchedAt)) unawaited(reloadPolicy());
      case ForbiddenEvent():
        if (!state.isSignedIn || _recent(_meFetchedAt)) return;
        unawaited(_recheckAccess());
    }
  }

  Future<void> _recheckAccess() async {
    final before = state.user;
    try {
      await refreshUser();
    } on ApiError {
      return;
    }
    final after = state.user;
    if (before != null &&
        after != null &&
        (before.role != after.role ||
            before.permissions.join(',') != after.permissions.join(',') ||
            before.roles.join(',') != after.roles.join(','))) {
      state = state.copyWith(notice: SessionNotice.accessChanged);
      await _afterSignIn();
    }
  }
}
