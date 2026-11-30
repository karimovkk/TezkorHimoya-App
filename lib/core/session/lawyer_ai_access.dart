import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../network/api_error.dart';
import '../network/json_read.dart';
import '../providers.dart';
import '../router/routes.dart';
import 'session_controller.dart';

/// TH AI (advokat va yurist yordamchisi, backend `lawyer_copilot`) bu hisobga
/// ochiqmi — bosh sahifadagi AI maydoni va TH AI sahifasi uchun.
enum LawyerAiStatus {
  /// Kirish nuqtasi yo'q: advokat/yurist emas yoki hisob hali tasdiqlanmagan
  /// (web `PENDING_ALLOWED` da AI yo'q). So'rov ham yuborilmaydi.
  hidden,

  /// Tekshiruv ketmoqda yoki o'tmadi (internet, 404, 5xx): maydon ko'rinadi
  /// (web kabi — launcher faqat aniq rad etilganda yashiriladi).
  unknown,

  /// Backend tasdiqladi (`GET /api/ai/capabilities` 200).
  available,

  /// Backend rad etdi (403 `*_copilot_role_required` yoki boshqa rol):
  /// maydon yashiriladi, sahifa "ochiq emas" holatini ko'rsatadi.
  denied,
}

/// TH AI holati va backend aytgan vositalar (tayyor savollar shu bo'yicha).
class LawyerAiAccess {
  const LawyerAiAccess(this.status, {this.tools = const []});

  static const hidden = LawyerAiAccess(LawyerAiStatus.hidden);
  static const unknown = LawyerAiAccess(LawyerAiStatus.unknown);
  static const denied = LawyerAiAccess(LawyerAiStatus.denied);

  final LawyerAiStatus status;

  /// Vositalar nomlari (`get_my_works`, `get_deadlines`, …); bo'sh — noma'lum.
  final List<String> tools;

  /// Kirish nuqtasi (bosh sahifadagi maydon) ko'rsatiladimi.
  bool get visible => status == LawyerAiStatus.unknown || status == LawyerAiStatus.available;

  bool get isDenied => status == LawyerAiStatus.denied;
}

/// Backend rollari (`law/lib/services/copilotPanel.ts` — `LAWYER_ROLES`).
const _lawyerRoles = {'advokat', 'yurist', 'advokat_tashkiloti'};

/// `GET /api/ai/capabilities` javobi → holat: rol bo'sh yoki advokat/yurist —
/// ochiq (vositalar bilan), boshqa rol — rad etilgan.
LawyerAiAccess lawyerAiAccessFromJson(Object? raw) {
  final j = dict(raw);
  final role = str(j['role']).trim().toLowerCase();
  if (role.isNotEmpty && !_lawyerRoles.contains(role)) return LawyerAiAccess.denied;
  final tools = <String>[
    for (final t in listOf(j['tools']))
      if (str(dict(t)['name']).trim().isNotEmpty) str(dict(t)['name']).trim(),
  ];
  return LawyerAiAccess(LawyerAiStatus.available, tools: List.unmodifiable(tools));
}

/// Tekshiruv natijalari — foydalanuvchi bo'yicha, ilova ishlab turguncha.
/// Faqat aniq natija (ochiq / rad etilgan) saqlanadi; o'tmagan tekshiruv
/// keyingi safar (ilova qayta ochilganda yoki [LawyerAiAccessController.retry]) qaytariladi.
class _ProbeCache {
  final results = <String, LawyerAiAccess>{};
  final inflight = <String, Future<LawyerAiAccess>>{};
}

final _probeCacheProvider = Provider<_ProbeCache>((ref) => _ProbeCache());

/// TH AI holati. Tekshiruv — tasdiqlangan advokat/yurist uchun bir marta
/// (har foydalanuvchiga ilova ishlab turguncha): `GET /api/ai/capabilities`.
/// 403 sessiyaga "ruxsat o'zgardi" hodisasini yubormaydi
/// ([ApiClient.withSilentForbidden]) — `/auth/me` qayta o'qilmaydi va "bo'lim
/// yopilgan" xabari chiqmaydi.
///
/// Web manbasi: `law/lib/services/copilotPanel.ts` (`loadCopilotAccess`),
/// `law/components/copilot/CopilotHost.tsx`.
final lawyerAiAccessProvider = NotifierProvider<LawyerAiAccessController, LawyerAiAccess>(LawyerAiAccessController.new);

class LawyerAiAccessController extends Notifier<LawyerAiAccess> {
  String? _key;

  @override
  LawyerAiAccess build() {
    final key = ref.watch(sessionProvider.select(_keyOf));
    _key = key;
    if (key == null) return LawyerAiAccess.hidden;
    final cache = ref.read(_probeCacheProvider);
    final hit = cache.results[key];
    if (hit != null) return hit;
    final api = ref.read(apiClientProvider);
    final pending = cache.inflight[key] ??= _probe(api)
        .then((r) {
          if (r.status != LawyerAiStatus.unknown) cache.results[key] = r;
          return r;
        })
        // Blok tanasi: `remove` shu kelajakni qaytaradi — `whenComplete` uni
        // kutib, o'zini o'zi kutib qolmasin.
        .whenComplete(() {
          cache.inflight.remove(key);
        });
    unawaited(
      pending.then((r) {
        // Notifier qayta qurilishda o'sha nusxa qoladi: javob hali shu
        // foydalanuvchi uchun bo'lsagina qo'llanadi.
        if (ref.mounted && _key == key) state = r;
      }),
    );
    return LawyerAiAccess.unknown;
  }

  /// Tekshiruv kalitidagi foydalanuvchi: tasdiqlangan advokat/yurist; boshqasi — null.
  static String? _keyOf(SessionState s) {
    final u = s.user;
    if (!s.isSignedIn || u == null || !u.isSeller || s.sellerLimited || u.id.isEmpty) return null;
    return u.id;
  }

  static Future<LawyerAiAccess> _probe(ApiClient api) async {
    try {
      final raw = await ApiClient.withSilentForbidden(() => api.get('/api/ai/capabilities'));
      return lawyerAiAccessFromJson(raw);
    } on ApiError catch (e) {
      return e.status == 403 ? LawyerAiAccess.denied : LawyerAiAccess.unknown;
    } catch (_) {
      return LawyerAiAccess.unknown;
    }
  }

  /// Savolga backend 403 `*_copilot_role_required` qaytardi: bu foydalanuvchi
  /// uchun yopiq deb eslab qolinadi (maydon yashiriladi).
  void markDenied() {
    final key = _key;
    if (key == null) return;
    ref.read(_probeCacheProvider).results[key] = LawyerAiAccess.denied;
    state = LawyerAiAccess.denied;
  }

  /// Tekshiruv o'tmagan bo'lsa (internet) — qayta tekshiradi (tortib yangilash).
  void retry() {
    final key = _key;
    if (key == null || state.status != LawyerAiStatus.unknown) return;
    if (ref.read(_probeCacheProvider).inflight.containsKey(key)) return;
    ref.invalidateSelf();
  }
}

/// TH AI havolasidagi parametrlar (`/s/ai?page=…&entity=…&id=…&room=…&title=…`):
/// ish sahifalaridan TH AI kontekst bilan ochiladi ([lawyerAiAboutRoute]);
/// TH AI sahifasi ularni `GoRouterState` dan o'qiydi.
abstract final class LawyerAiLink {
  /// Sahifa (`page_id`, web `copilot` surface): `lawyer_work_detail`,
  /// `lawyer_case_detail`, `lawyer_document_request`, `lawyer_chat` …
  static const page = 'page';

  /// Ish turi: `service_order`, `legal_case`, `secure_chat`.
  static const entity = 'entity';

  /// Ish id si.
  static const id = 'id';

  /// Chat xonasi (`secure_chat` uchun `room_id`).
  static const room = 'room';

  /// Sarlavhadagi kontekst nomi ("ISH-… · Xizmat") va `current_page.title`.
  static const title = 'title';

  /// Sahifa konteksti: `c_<kalit>=<qiymat>` (masalan, `c_work_id`, `c_status`).
  static const contextPrefix = 'c_';
}

/// TH AI sahifasi ish konteksti bilan (2026-11-23, egasi: "webdagi hamma
/// funksiya"): buyurtma, ish, hujjat so'rovi, chat, ishlar navbati. Savol shu
/// ish haqida bo'ladi — mijoz ma'lumotini backend o'zi yuklaydi (ilova faqat
/// tur va id ni beradi).
///
/// [pageId] — sahifa (`lawyer_work_detail` …), [entityType]/[entityId] — ish
/// (ikkalasi bo'lsagina), [roomId] — chat xonasi, [title] — sarlavhadagi nom,
/// [context] — sahifa holati (faqat matn, son va mantiqiy qiymat; bo'shlari
/// tashlanadi). Web: `openCopilot({surface, entity, title, context})`.
String lawyerAiAboutRoute({
  required String pageId,
  String entityType = '',
  String entityId = '',
  String roomId = '',
  String title = '',
  Map<String, Object?> context = const {},
}) {
  final type = entityType.trim();
  final id = entityId.trim();
  final q = <String, String>{
    LawyerAiLink.page: pageId.trim(),
    if (type.isNotEmpty && id.isNotEmpty) LawyerAiLink.entity: type,
    if (type.isNotEmpty && id.isNotEmpty) LawyerAiLink.id: id,
    if (roomId.trim().isNotEmpty) LawyerAiLink.room: roomId.trim(),
    if (title.trim().isNotEmpty) LawyerAiLink.title: title.trim(),
    for (final e in context.entries) '${LawyerAiLink.contextPrefix}${e.key}': ?_linkValue(e.value),
  };
  // Sahifa ustida ochiladi ("orqaga" — o'sha sahifa); `/s/ai` — pastki menyudagi tab.
  return Uri(path: Routes.sellerAiAbout, queryParameters: q).toString();
}

/// TH AI mijoz bilan chat bo'yicha (chat sarlavhasidagi "⋮" → "TH AI'dan
/// so'rash", faqat advokat/yuristda — [lawyerAiEntryOpen]; web `SecureChat` —
/// `lawyer_chat`, `secure_chat` va `room_id`). [title] — "ISH-… · xizmat".
String lawyerAiChatRoute(String roomId, {String title = ''}) => lawyerAiAboutRoute(
  pageId: 'lawyer_chat',
  entityType: 'secure_chat',
  entityId: roomId,
  roomId: roomId,
  title: title,
);

String? _linkValue(Object? v) => switch (v) {
  final String s when s.trim().isNotEmpty => s.trim(),
  final num n when n.isFinite => '$n',
  final bool b => '$b',
  _ => null,
};

/// Ish sahifalaridagi TH AI kirish nuqtasi ("TH AI" tugmasi, chat menyusidagi
/// qator) ko'rinadimi: tasdiqlangan advokat/yurist va backend rad etmagan
/// (bosh sahifadagi AI maydoni va yon menyu bilan bitta qoida). Tekshiruvni
/// o'zi boshlamaydi: hali tekshirilmagan bo'lsa — ko'rinadi (sahifa ochilganda
/// tekshiriladi).
bool lawyerAiEntryOpen(WidgetRef ref) {
  final seller = ref.watch(sessionProvider.select((s) => LawyerAiAccessController._keyOf(s) != null));
  if (!seller) return false;
  return !ref.watch(lawyerAiAccessProvider.exists) || ref.watch(lawyerAiAccessProvider).visible;
}
