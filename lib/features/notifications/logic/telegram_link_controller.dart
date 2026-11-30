import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/notifications_repository.dart';

/// Telegram ulanganmi — `/auth/me` dan: true / false, null — backend bu
/// maydonni umuman bermaydi (holat noma'lum; web `telegramLinkedOf`).
bool? telegramLinkedOf(AppUser? u) {
  if (u == null) return null;
  if (u.telegramLinked) return true;
  final raw = u.raw;
  final known =
      const ['telegram_linked', 'is_telegram_linked', 'telegram_connected', 'telegram_chat_id'].any(raw.containsKey) ||
      raw['telegram'] is Map;
  return known ? false : null;
}

/// Soat (testlarda soxta): havola muddati va sanoq shundan.
final telegramLinkClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Berilgan bir martalik havola.
class TelegramActiveLink {
  const TelegramActiveLink({required this.url, required this.expiresAt, this.opened = false, this.relink = false});

  final String url;
  final DateTime expiresAt;

  /// Havola ochildi yoki nusxalandi — shundan keyin `/auth/me` tekshiriladi.
  final bool opened;

  /// Hisob allaqachon ulangan paytda berilgan (boshqa Telegram hisobiga
  /// o'tkazish): `/auth/me` oldin ham, keyin ham "ulangan" — natijani bilib
  /// bo'lmaydi, "Tayyor" yoki muddat tugashi bilan yopiladi.
  final bool relink;

  bool expiredAt(DateTime now) => !now.isBefore(expiresAt);

  TelegramActiveLink withOpened() => TelegramActiveLink(url: url, expiresAt: expiresAt, opened: true, relink: relink);
}

class TelegramLinkState {
  const TelegramLinkState({
    this.link,
    this.busy = false,
    this.waitUntil,
    this.error,
    this.canPoll = true,
    this.finalChecked = false,
    this.linkedSeq = 0,
  });

  final TelegramActiveLink? link;

  /// Havola so'ralmoqda.
  final bool busy;

  /// 429: shu paytgacha yangi havola so'ralmaydi (server aytgan vaqt).
  final DateTime? waitUntil;

  /// Oxirgi havola so'rovi xatosi (ekran matnga aylantiradi).
  final Object? error;

  /// `/auth/me` tekshiruvi ishlaydi (401 yoki maydon yo'q — to'xtaydi).
  final bool canPoll;

  /// Muddat tugagach oxirgi tekshiruv qaytdi — endi "muddati tugadi" deyiladi.
  final bool finalChecked;

  /// Har muvaffaqiyatli ulanishda o'sadi (ekran "Telegram ulandi" xabarini chiqaradi).
  final int linkedSeq;

  /// Ochilgan havola "muddati tugadi" deyiladi faqat oxirgi tekshiruv qaytgach
  /// (oxirgi soniyalarda ishlatilgan havola noto'g'ri "tugadi" demasin).
  bool showExpired(DateTime now) {
    final l = link;
    if (l == null || !l.expiredAt(now)) return false;
    return !l.opened || !canPoll || finalChecked || l.relink;
  }

  /// Ulangani kutilmoqda (havola ochilgan, natija hali yo'q).
  bool get waiting {
    final l = link;
    return l != null && l.opened && !l.relink && canPoll;
  }

  TelegramLinkState copyWith({
    TelegramActiveLink? link,
    bool clearLink = false,
    bool? busy,
    DateTime? waitUntil,
    Object? error,
    bool clearError = false,
    bool? canPoll,
    bool? finalChecked,
    int? linkedSeq,
  }) => TelegramLinkState(
    link: clearLink ? null : (link ?? this.link),
    busy: busy ?? this.busy,
    waitUntil: waitUntil ?? this.waitUntil,
    error: clearError ? null : (error ?? this.error),
    canPoll: canPoll ?? this.canPoll,
    finalChecked: finalChecked ?? this.finalChecked,
    linkedSeq: linkedSeq ?? this.linkedSeq,
  );
}

/// Telegram'ni ulash (web `TelegramLinkCard`): `POST /telegram/link/start` →
/// bir martalik havola (10 daqiqa). Havola ochilgach `/auth/me` har
/// [pollEvery] da (ilova ekranda bo'lsa) va ilovaga qaytganda qayta o'qiladi;
/// muddat tugaganda bir oxirgi tekshiruv. Ulangani bilinsa havola yopiladi.
///
/// Havola faqat xotirada (Prefs/logga yozilmaydi); sahifa yopilsa — bekor.
/// Hech narsa o'zi yuborilmaydi: faqat foydalanuvchi «Ulash»ni bosganda.
final telegramLinkProvider = NotifierProvider.autoDispose<TelegramLinkController, TelegramLinkState>(
  TelegramLinkController.new,
);

class TelegramLinkController extends Notifier<TelegramLinkState> {
  static const pollEvery = Duration(seconds: 5);

  Timer? _poll;
  Timer? _last;
  bool _inFlight = false;
  bool _again = false;

  /// Bekor qilinganda o'sadi — kechikkan javob e'tiborsiz qoldiriladi.
  int _req = 0;

  DateTime get _now => ref.read(telegramLinkClockProvider)();

  @override
  TelegramLinkState build() {
    ref.onDispose(_stopWatch);
    // Ulangani boshqa yo'l bilan bilinsa (masalan, profil yangilandi) — oddiy havola yopiladi.
    ref.listen<bool?>(sessionProvider.select((s) => telegramLinkedOf(s.user)), (prev, next) {
      final l = state.link;
      if (next == true && prev != true && l != null && !l.relink) _finish();
    });
    return const TelegramLinkState();
  }

  /// Yangi havola so'raladi (birinchi ulash, qayta ulash yoki muddati tugagach).
  Future<void> start() async {
    final now = _now;
    final wait = state.waitUntil;
    if (state.busy || (wait != null && now.isBefore(wait))) return;
    final req = ++_req;
    _stopWatch();
    state = state.copyWith(busy: true, canPoll: true, finalChecked: false, clearError: true);
    try {
      final r = await ref.read(notificationsRepositoryProvider).startTelegramLink(now: now);
      if (!ref.mounted || req != _req) return;
      final session = ref.read(sessionProvider.notifier);
      final linkedNow = telegramLinkedOf(ref.read(sessionProvider).user) == true;
      if (r.url.isNotEmpty) {
        // Ishlatsa bo'ladigan havola "ulangan" bayrog'idan ustun: bu — qayta ulash.
        if (r.linked) unawaited(session.patchUser(const {'telegram_linked': true}));
        state = state.copyWith(
          busy: false,
          link: TelegramActiveLink(url: r.url, expiresAt: r.expiresAt, relink: linkedNow || r.linked),
        );
        _startWatch();
      } else if (r.linked) {
        unawaited(session.patchUser(const {'telegram_linked': true}));
        state = state.copyWith(busy: false, clearLink: true, linkedSeq: state.linkedSeq + 1);
      } else {
        state = state.copyWith(busy: false, error: const TelegramLinkFailure());
      }
    } catch (e) {
      if (!ref.mounted) return;
      // Faqat server aytgancha kutiladi; vaqt aytilmasa — mahalliy qulf yo'q.
      final sec = e is ApiError && e.isRateLimited ? e.retryAfterSec(0) : 0;
      state = state.copyWith(
        busy: false,
        waitUntil: sec > 0 ? _now.add(Duration(seconds: sec)) : null,
        error: req == _req ? e : null,
      );
    }
  }

  /// Havola ochildi yoki nusxalandi — tekshiruv boshlanadi.
  void markOpened() {
    final l = state.link;
    if (l == null || l.opened) return;
    state = state.copyWith(link: l.withOpened());
  }

  /// "Bekor qilish" / "Tayyor".
  void cancel() {
    _req++;
    _stopWatch();
    state = state.copyWith(clearLink: true, busy: false, finalChecked: false);
  }

  void clearError() {
    if (state.error != null) state = state.copyWith(clearError: true);
  }

  /// Ilovaga qaytildi (Telegram'dan): havola ochilgan hisoblanadi (qanday
  /// ochilganidan qat'i nazar) va darhol tekshiriladi. Ochilmay tugagan havola
  /// "tugagan"ligicha qoladi, lekin boshqa qurilmada ishlatilgan bo'lishi
  /// mumkin — tekshiruv baribir. Havola yo'q va hisob ulanmagan bo'lsa ham
  /// `/auth/me` bir marta qayta o'qiladi (holat ilovaga qaytganda yangilanadi).
  void resumed() {
    final l = state.link;
    if (l == null) {
      // Havola yo'q, lekin hisob ulanmagan: boshqa qurilmada ulangan bo'lishi mumkin — `/auth/me` bir marta.
      if (telegramLinkedOf(ref.read(sessionProvider).user) == false) {
        unawaited(ref.read(sessionProvider.notifier).refreshUser().catchError((Object _) {}));
      }
      return;
    }
    if (l.relink) return;
    if (!l.opened && !l.expiredAt(_now)) state = state.copyWith(link: l.withOpened());
    unawaited(check());
  }

  /// `/auth/me` ni qayta o'qiydi. Ulangan — havola yopiladi; maydon yo'q yoki
  /// 401 — tekshiruv to'xtaydi. Tekshiruv ketayotganda kelgan majburiy
  /// so'rov ([force]) tugagach yana bir marta bajariladi.
  Future<void> check({bool force = false}) async {
    final l = state.link;
    if (l == null || l.relink || !state.canPoll) return;
    if (_inFlight) {
      if (force) _again = true;
      return;
    }
    _inFlight = true;
    try {
      await ref.read(sessionProvider.notifier).refreshUser();
      // Sessiya kuzatuvchisi havolani allaqachon yopgan bo'lishi mumkin (ulandi).
      if (!ref.mounted || state.link?.url != l.url) return;
      final linked = telegramLinkedOf(ref.read(sessionProvider).user);
      if (linked == null) {
        state = state.copyWith(canPoll: false);
      } else if (linked) {
        _finish();
      }
    } on ApiError catch (e) {
      if (ref.mounted && e.isUnauthorized) state = state.copyWith(canPoll: false);
    } catch (_) {
      // Tarmoq xatosi — keyingi urinishda.
    } finally {
      _inFlight = false;
      if (ref.mounted) {
        if (_again) {
          _again = false;
          unawaited(check(force: true));
        } else {
          final cur = state.link;
          if (cur != null && cur.url == l.url && cur.expiredAt(_now)) state = state.copyWith(finalChecked: true);
        }
      }
    }
  }

  void _finish() {
    _req++;
    _stopWatch();
    state = state.copyWith(clearLink: true, busy: false, finalChecked: false, linkedSeq: state.linkedSeq + 1);
  }

  /// Har [pollEvery] da (faqat havola ochilgan va ilova ekranda bo'lsa) va
  /// muddat tugaganda bir marta (majburiy).
  void _startWatch() {
    _stopWatch();
    final l = state.link;
    if (l == null || l.relink) return;
    _poll = Timer.periodic(pollEvery, (t) {
      final cur = state.link;
      if (cur == null || cur.expiredAt(_now)) {
        t.cancel();
        return;
      }
      if (cur.opened && _foreground) unawaited(check());
    });
    final left = l.expiresAt.difference(_now);
    _last = Timer(left.isNegative ? Duration.zero : left, () {
      final cur = state.link;
      if (cur == null) return;
      if (cur.opened) {
        unawaited(check(force: true));
      } else {
        // Ochilmagan havola — tekshiruvsiz "tugadi".
        state = state.copyWith(finalChecked: true);
      }
    });
  }

  void _stopWatch() {
    _poll?.cancel();
    _poll = null;
    _last?.cancel();
    _last = null;
  }

  /// Ilova ekranda (fonda emas). Holat noma'lum bo'lsa (testlar) — ha.
  static bool get _foreground {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }
}

/// Havola berilmadi (javobda ishlatsa bo'ladigan havola ham, "ulangan" ham yo'q).
class TelegramLinkFailure implements Exception {
  const TelegramLinkFailure();
}
