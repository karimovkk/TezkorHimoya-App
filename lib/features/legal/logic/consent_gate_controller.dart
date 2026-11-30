import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_ref.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/pending_consent.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_docs.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_queue.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';

/// Majburiy huquqiy roziliklar holati (kirgandan keyin).
///
/// `required` bo'lsa, router foydalanuvchini `/consents` ekraniga olib
/// boradi va u hujjatlarni qabul qilmaguncha (yoki chiqmaguncha) boshqa
/// ekranlar ochilmaydi.
enum ConsentGateStatus { unknown, checking, required, satisfied }

/// API (router shuni ishlatadi): `consentGateProvider` holati.
final consentGateProvider = NotifierProvider<ConsentGateController, ConsentGateStatus>(ConsentGateController.new);

/// Rozilik darvozasi. Sessiyani kuzatadi:
/// 1. Xodim bo'lmagan foydalanuvchi kirganda avval navbatdagi (ro'yxatdan
///    o'tishda belgilangan) roziliklar `POST /legal/consents/{id}/accept`
///    bilan yuboriladi.
/// 2. Keyin rol uchun joriy hujjatlar (`GET /legal/consents?lang=`)
///    foydalanuvchi qabul qilganlari (`GET /legal/consents/me?lang=`,
///    `accepted && !requires_reaccept`) bilan solishtiriladi.
/// 3. API'ga yetib bo'lmasa hech qachon bloklanmaydi. Ilova qayta ochilganda
///    ko'pi bilan 5 daqiqada bir marta qayta tekshiriladi.
///
/// Chiqilganda holat `unknown`, navbat tozalanadi.
///
/// Web manbasi: `law/components/legal/ConsentGate.tsx`, `law/lib/consents.ts`.
class ConsentGateController extends Notifier<ConsentGateStatus> {
  static const recheckGap = Duration(minutes: 5);

  /// Har sessiya almashganda oshadi: eski tekshiruv natijasi yozilmaydi.
  int _run = 0;
  String? _userKey;
  DateTime? _checkedAt;
  int? _checkingRun;
  bool _flushing = false;

  /// Shu foydalanuvchi shu ishga tushirishda qabul qilgan hujjatlar (serverga
  /// yetgan yoki server butunlay rad etgan): `/me` ularni hali ko'rsatmasa ham
  /// qayta so'ralmaydi. Rad etilganlari navbatda ham saqlanadi (keyingi
  /// ishga tushirishlar uchun).
  final _acceptedHere = <PendingConsent>{};

  @override
  ConsentGateStatus build() {
    ref.listen<SessionState>(sessionProvider, (_, next) => _onSession(next));
    final lifecycle = AppLifecycleListener(onResume: _onResume);
    ref.onDispose(lifecycle.dispose);
    Future.microtask(() {
      if (ref.mounted) _onSession(ref.read(sessionProvider));
    });
    return ConsentGateStatus.unknown;
  }

  /// Darvoza ekranidagi "Qabul qilish va davom etish": har hujjat yuboriladi.
  /// Yetib bormaganlari navbatda qoladi, server rad etganlari navbatda
  /// "rad etilgan" bo'lib qoladi — ikkala holatda ham foydalanuvchi qayta
  /// so'ralmaydi.
  Future<void> acceptAll(List<ConsentDoc> docs) async {
    final user = _user;
    if (user == null) return;
    final run = _run;
    final repo = ref.read(legalRepositoryProvider);
    final queue = ref.read(consentQueueProvider);
    final keep = <PendingConsent>[];
    var unreachable = false;
    for (final d in docs) {
      if (d.id.isEmpty) continue;
      final p = PendingConsent(d.id, d.version);
      if (unreachable) {
        keep.add(p);
        continue;
      }
      final res = await repo.accept(d.id, d.version);
      if (!_current(run)) return;
      switch (res.outcome) {
        case ConsentAcceptOutcome.synced:
          _acceptedHere.add(p);
        case ConsentAcceptOutcome.failed:
          _acceptedHere.add(p);
          keep.add(p.asRefused());
        case ConsentAcceptOutcome.retry:
          keep.add(p);
          unreachable = res.unreachable;
      }
    }
    if (keep.isNotEmpty) await queue.add(keep, ownerPhone: user.phone);
    if (!_current(run)) return;
    _checkedAt = DateTime.now();
    ref.read(consentGateDocsProvider.notifier).clear();
    state = ConsentGateStatus.satisfied;
  }

  /// Qayta tekshirish (darvoza ekranidagi "Qayta urinish").
  Future<void> recheck() async {
    final user = _user;
    if (user == null || ConsentAudience.ofUser(user) == null) return;
    await _check(_run);
  }

  AppUser? get _user {
    final s = ref.read(sessionProvider);
    return s.isSignedIn ? s.user : null;
  }

  bool _current(int run) => ref.mounted && run == _run;

  void _onSession(SessionState s) {
    final user = s.isSignedIn ? s.user : null;
    final key = user == null ? null : '${user.id}|${user.role}';
    if (key == _userKey) return;
    final wasSignedIn = _userKey != null;
    _userKey = key;
    _run++;
    _checkedAt = null;
    _acceptedHere.clear();
    ref.read(consentGateDocsProvider.notifier).clear();
    if (user == null) {
      // Chiqildi: yuborilmagan roziliklar boshqa hisob nomidan yuborilmasin.
      if (wasSignedIn) unawaited(ref.read(consentQueueProvider).clear());
      state = ConsentGateStatus.unknown;
      return;
    }
    if (ConsentAudience.ofUser(user) == null) {
      // Xodim: ilova o'rniga veb-sayt (`/use-web`), darvoza kerak emas.
      state = ConsentGateStatus.unknown;
      return;
    }
    state = ConsentGateStatus.checking;
    unawaited(_check(_run));
  }

  void _onResume() {
    final user = _user;
    if (user == null || ConsentAudience.ofUser(user) == null) return;
    final at = _checkedAt;
    if (at != null && DateTime.now().difference(at) < recheckGap) {
      unawaited(_flush(user, _run));
      return;
    }
    unawaited(_check(_run));
  }

  Future<void> _check(int run) async {
    if (_checkingRun == run) return;
    _checkingRun = run;
    try {
      final user = _user;
      if (user == null || !_current(run)) return;
      final audience = ConsentAudience.ofUser(user);
      if (audience == null) return;
      await _flush(user, run);
      if (!_current(run)) return;
      final lang = ref.read(langCodeProvider);
      final repo = ref.read(legalRepositoryProvider);
      final (docs, rows) = await (repo.listDocs(lang), repo.myConsents(lang)).wait;
      if (!_current(run)) return;
      final required = ConsentRules.requiredFor(ConsentRules.currentConsents(docs), audience, role: user.role);
      final queue = ref.read(consentQueueProvider);
      final accepted = <ConsentRef>[
        for (final r in rows)
          if (r.isCurrent) ConsentRef(id: r.id, slug: r.slug, version: r.version),
        ...ConsentRef.listFromUser(user.raw),
        // Navbat faqat egasi uchun hisoblanadi (boshqa hisobniki — yo'q).
        if (queue.belongsTo(user.phone))
          for (final p in queue.read()) ConsentRef(id: p.id, version: p.version),
        for (final p in _acceptedHere) ConsentRef(id: p.id, version: p.version),
      ];
      final missing = ConsentRules.missing(required, accepted);
      // Avval eski versiyasi qabul qilingan hujjat — "yangilandi" sarlavhasi.
      final updated = missing.any((d) => rows.any((r) => r.accepted && (r.slug == d.slug || r.id == d.id)));
      _checkedAt = DateTime.now();
      ref.read(consentGateDocsProvider.notifier).set(ConsentGateDocs(docs: missing, updated: updated));
      state = missing.isEmpty ? ConsentGateStatus.satisfied : ConsentGateStatus.required;
    } catch (_) {
      // API'ga yetib bo'lmadi — bloklamaymiz (oldingi natija o'zgarmaydi).
      if (_current(run) && state == ConsentGateStatus.checking) state = ConsentGateStatus.unknown;
    } finally {
      if (_checkingRun == run) _checkingRun = null;
    }
  }

  /// Navbatdagi roziliklarni yuboradi: 2xx/409/"allaqachon" — tayyor;
  /// 0/401/408/425/429/5xx — navbatda qoladi; boshqa 4xx — "rad etilgan"
  /// bo'lib qoladi va qayta yuborilmaydi.
  Future<void> _flush(AppUser user, int run) async {
    if (_flushing) return;
    final queue = ref.read(consentQueueProvider);
    final items = queue.read();
    if (items.isEmpty) {
      // 30 kundan eski (yoki o'qib bo'lmaydigan) navbat tashlanadi.
      if (!queue.isEmpty) await queue.clear();
      return;
    }
    if (!queue.belongsTo(user.phone)) {
      // Boshqa raqamniki yoki egasi noma'lum: bu hisob nomidan yuborilmaydi.
      await queue.clear();
      return;
    }
    // Faqat rad etilganlari qolgan: yuboriladigan narsa yo'q.
    if (items.every((p) => p.refused)) return;
    _flushing = true;
    try {
      final repo = ref.read(legalRepositoryProvider);
      final keep = <PendingConsent>[];
      loop:
      for (var i = 0; i < items.length; i++) {
        final p = items[i];
        if (p.refused) {
          // Server avval rad etgan: qayta yuborilmaydi, qabul qilingani qoladi.
          keep.add(p);
          continue;
        }
        final res = await repo.accept(p.id, p.version);
        // Sessiya almashdi: navbatga tegilmaydi (chiqishda u tozalanadi).
        if (!_current(run)) return;
        switch (res.outcome) {
          case ConsentAcceptOutcome.synced:
            _acceptedHere.add(p);
          case ConsentAcceptOutcome.failed:
            _acceptedHere.add(p);
            keep.add(p.asRefused());
          case ConsentAcceptOutcome.retry:
            keep.add(p);
            if (res.unreachable) {
              keep.addAll(items.skip(i + 1));
              break loop;
            }
        }
      }
      // Yuborish davomida qo'shilganlari ham saqlanadi.
      final added = queue.read().where((x) => !items.contains(x));
      await queue.replace([...keep, ...added]);
    } finally {
      _flushing = false;
    }
  }
}
