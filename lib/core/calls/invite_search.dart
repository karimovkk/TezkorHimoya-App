import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// Har ochilgan taklif oynasi uchun bitta qidiruvchi: katalog keshi va
/// "xodim qidiruvi yopiq" belgisi oyna umri bo'yi saqlanadi (oyna yopilsa —
/// tashlanadi), hisob almashsa yangisi yasaladi. Odam qidirish hisobga
/// yopiqligi ([peopleSearchClosedProvider]) esa sessiya bo'yi eslab qolinadi:
/// keyingi oynalar `GET /users/search` ni qayta so'ramaydi.
final inviteSearchProvider = Provider.autoDispose<InviteSearch>((ref) {
  final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
  return InviteSearch(
    ref.read(apiClientProvider),
    selfId: me,
    closed: ref.read(peopleSearchClosedProvider),
    onClosed: () {
      if (ref.mounted) ref.read(peopleSearchClosedProvider.notifier).close();
    },
  );
});

/// Odam qidirish shu hisobga yopiq (2026-11-21, MOBILE §6: tashqi advokat
/// va yuristga `GET /users/search` → 403 `external_seller_search_forbidden`).
/// Oynalar shu bilan "Odam qidirish hisobingiz uchun yopiq" ko'rsatadi; hisob
/// almashsa (yoki chiqilsa) tozalanadi.
final peopleSearchClosedProvider = NotifierProvider<PeopleSearchClosed, bool>(PeopleSearchClosed.new);

class PeopleSearchClosed extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    return false;
  }

  /// Backend qidiruvni rad etdi — sessiya oxirigacha yopiq.
  void close() {
    if (!state) state = true;
  }
}

/// Taklif qilinadigan odamning guruhi (web `inviteRole`).
enum InviteRole {
  client,
  advokat,
  yurist,

  /// Platforma xodimi (call-markaz, operator, admin …).
  operator,

  /// Noma'lum yoki ko'rsatilmagan.
  other;

  static const _staffRoles = {'admin', 'superadmin', 'manager', 'call_center', 'callcenter', 'operator', 'sales'};

  /// Backend roli: `advokat_tashkiloti` / `advocate` — advokat, `lawyer` —
  /// yurist, xodim rollari — operator.
  static InviteRole of(String? role) {
    final r = (role ?? '').trim().toLowerCase();
    if (r == 'client') return client;
    if (r == 'advokat' || r == 'advokat_tashkiloti' || r == 'advocate') return advokat;
    if (r == 'yurist' || r == 'lawyer') return yurist;
    return _staffRoles.contains(r) ? operator : other;
  }

  /// `/users/search?role=` qiymati (xodim va noma'lum — filtr faqat ilovada).
  String? get backendName => switch (this) {
    client => 'client',
    advokat => 'advokat',
    yurist => 'yurist',
    _ => null,
  };
}

/// Uchrashuvga taklif qilinadigan odam (qidiruv natijasi).
class InviteCandidate {
  const InviteCandidate({
    required this.id,
    required this.name,
    this.maskedPhone = '',
    this.publicId = '',
    this.region = '',
    this.role = InviteRole.other,
    this.avatarUrl = '',
  });

  /// Backend foydalanuvchi ID si (`POST .../participants {user_id}`,
  /// `participant_user_ids`).
  final String id;

  /// Ism (oxiridagi ID bo'lagisiz — `personName`).
  final String name;

  /// Telefon faqat yashirilgan ko'rinishda (`+998 90 *** ** 67`); to'liq raqam
  /// natijada saqlanmaydi. Backend yashirgan raqam — ''.
  final String maskedPhone;

  /// Tezkor Himoya ID (`lexgo_id` / `public_id`).
  final String publicId;

  /// Viloyat kaliti (advokat va yuristlarda; nomini UI tarjima qiladi).
  final String region;
  final InviteRole role;

  /// Rasm (`https://…` yoki `data:image/…`; '' — bosh harflar).
  final String avatarUrl;

  /// Ko'rsatiladigan nom: ism, bo'lmasa yashirilgan telefon, bo'lmasa '—'
  /// (web `personName(name) || phone || "—"`).
  String get label => name.isNotEmpty ? name : (maskedPhone.isNotEmpty ? maskedPhone : '—');
}

/// Uchrashuvga odam qidirish (web `lib/inviteSearch.ts` → `makeInviteSearch`).
///
/// 1. `GET /users/search?q&limit[&role]` — hamma foydalanuvchi, lekin faqat
///    xodimlarga ochiq: 401/403/404 bo'lsa shu qidiruvchi zaxiraga o'tadi va
///    qayta so'ramaydi.
/// 2. Zaxira — hisob yeta oladigan odamlar katalogi (bir marta yuklanadi):
///    advokat va yuristlar (`GET /lawyers` — tasdiqlanmaganlar ham; u
///    o'qilmasa `GET /marketplace/lawyers`) va sotuvchining o'z mijozlari
///    (`GET /lawyers/me/clients`; mijoz hisobiga 403 — bo'sh). Ism, telefon
///    yoki Tezkor Himoya ID bo'yicha; telefon raqamlari bo'yicha — kamida
///    [minPhoneDigits] ta raqam. Internet yo'q yoki 5xx bo'lsa katalog
///    keshlanmaydi — keyingi qidiruv qayta o'qiydi.
///
/// Natija: [maxResults] tagacha, yopilgan akkauntlarsiz, o'zim ([selfId]) va
/// `exclude` (tanlanganlar, xonadagilar)siz, takrorsiz. Telefon faqat
/// yashirilgan ([maskUzPhone]); backend yashirgan raqam (`phone_visible:
/// false`) bo'yicha qidirilmaydi. Hamma so'rovlar fonda o'qiladi: kutilgan 403
/// sessiyaga hodisa yubormaydi ([ApiClient.withSilentForbidden]).
///
/// Tashqi advokat va yurist (2026-11-21, MOBILE §6): `/users/search` → 403
/// `external_seller_search_forbidden` — qidiruv yopiladi ([InviteSearchClosed.closed]), natija
/// bo'sh va zaxira katalog (`GET /lawyers`, `/lawyers/me/clients`) HECH
/// QACHON so'ralmaydi. Boshqa 401/403/404 — avvalgidek zaxira (xodim,
/// call-markaz va eski backend uchun).
///
/// Ilovaga moslash: lotin, kirill va yangi lotin yozuvlari hamda tutuq
/// belgisining har xil shakllari (ʻ ’ ‘ `) bir xil qidiriladi (iPhone
/// klaviaturasi `'` ni `’` ga almashtiradi).
class InviteSearch {
  /// [closed] (konstruktor) — qidiruv shu sessiyada allaqachon yopilgan (hech narsa
  /// so'ralmaydi); [onClosed] — backend qidiruvni yopganda bir marta.
  InviteSearch(this._api, {String selfId = '', bool closed = false, void Function()? onClosed})
    : selfId = selfId.trim(),
      _searchClosed = closed,
      _whenClosed = onClosed;

  final ApiClient _api;

  /// Joriy foydalanuvchi — natijaga kirmaydi.
  final String selfId;

  /// Tashqi advokatga qidiruvni yopuvchi kod (403).
  static const closedCode = 'external_seller_search_forbidden';

  final void Function()? _whenClosed;
  bool _searchClosed;

  /// Ko'pi bilan shuncha natija.
  static const maxResults = 12;

  /// Telefon raqamlari bo'yicha qidirish uchun kamida shuncha raqam.
  static const minPhoneDigits = 4;

  /// `/users/search` dan so'raladigan son (web standarti — o'zim va
  /// tanlanganlar chiqarilgach ham [maxResults] qolsin).
  static const staffLimit = 20;

  static const _closedAccounts = {
    'deleted',
    'suspended',
    'blocked',
    'disabled',
    'deactivated',
    'banned',
    'rejected',
    'archived',
  };

  bool _staff = true;
  Future<List<_Person>>? _dir;

  /// [query] bo'yicha odamlar. Bo'sh so'rov — bo'sh ro'yxat. [role] berilsa
  /// faqat shu guruh. Tarmoq xatosi ([ApiError]) tashlanadi.
  Future<List<InviteCandidate>> search(String query, {Iterable<String> exclude = const [], InviteRole? role}) async {
    final q = query.trim();
    if (q.isEmpty || _searchClosed) return const [];
    var people = _staff ? await _staffSearch(q, role) : null;
    // Qidiruv shu so'rovda yopildi — katalogga o'tilmaydi.
    if (_searchClosed) return const [];
    if (people == null) {
      final needle = _Needle(q);
      people = [
        for (final p in await _directory())
          if (needle.matches(p)) p,
      ];
    }
    final skip = {selfId, for (final id in exclude) id.trim()}..remove('');
    final seen = <String>{};
    final out = <InviteCandidate>[];
    for (final p in people) {
      if (p.id.isEmpty || skip.contains(p.id) || _closed(p.status) || !seen.add(p.id)) continue;
      if (role != null && p.role != role) continue;
      out.add(p.candidate);
      if (out.length >= maxResults) break;
    }
    return out;
  }

  /// `/users/search`; xodim bo'lmagan hisobga yopiq (401/403/404) — null va
  /// bundan keyin katalog. Tashqi advokatga 403 [closedCode] — qidiruv
  /// butunlay yopiladi ([InviteSearchClosed.closed]).
  Future<List<_Person>?> _staffSearch(String q, InviteRole? role) async {
    try {
      final body = await ApiClient.withSilentForbidden(
        () => _api.get('/users/search', query: {'q': q, 'role': role?.backendName, 'limit': staffLimit}),
      );
      return mapList(listFrom(body, const ['items', 'data', 'users']), _Person.user);
    } on ApiError catch (e) {
      if (e.status != 401 && e.status != 403 && e.status != 404) rethrow;
      _staff = false;
      if (e.status == 403 && _codeOf(e) == closedCode) {
        _searchClosed = true;
        _whenClosed?.call();
        return const [];
      }
      return null;
    }
  }

  /// Xato kodi: `detail.code` (va kod ko'rinishidagi `detail`) yoki tepadagi
  /// `code` — backend ikkala shaklda ham yuborishi mumkin.
  static String _codeOf(ApiError e) {
    final c = e.errorCode.trim();
    return c.isNotEmpty ? c : str(e.data['code']).trim();
  }

  Future<List<_Person>> _directory() => _dir ??= _loadDirectory();

  Future<List<_Person>> _loadDirectory() async {
    var transient = false;
    Future<List<dynamic>> rows(String path, List<String> keys, [Map<String, dynamic>? query]) async =>
        listFrom(await ApiClient.withSilentForbidden(() => _api.get(path, query: query)), keys);
    Future<List<dynamic>> safe(Future<List<dynamic>> Function() read) async {
      try {
        return await read();
      } on ApiError catch (e) {
        if (e.isNetwork || e.isServerError || e.isRateLimited || e.status == 408) transient = true;
        return const [];
      }
    }

    final lists = await Future.wait([
      safe(() async {
        try {
          return await rows('/lawyers', const ['lawyers', 'items', 'data']);
        } on ApiError {
          return rows('/marketplace/lawyers', const ['items', 'data', 'lawyers'], const {'limit': 100});
        }
      }),
      safe(() => rows('/lawyers/me/clients', const ['items', 'data'])),
    ]);
    // Vaqtinchalik xato: keyingi qidiruv katalogni qayta o'qiydi.
    if (transient) _dir = null;
    final seen = <String>{};
    return [
      for (final p in [
        ...lists[0].whereType<Map>().map((m) => _Person.lawyer(dict(m))),
        ...lists[1]
            .whereType<Map>()
            .map((m) => dict(m))
            .where((d) => str(d['type']).trim() != 'manual')
            .map(_Person.client),
      ])
        if (p.id.isNotEmpty && seen.add(p.id)) p,
    ];
  }

  static bool _closed(String status) {
    final s = status.trim().toLowerCase();
    return _closedAccounts.contains(s) || s.endsWith('deleted');
  }
}

/// [InviteSearch] holati. Kengaytma (sinf a'zosi emas): `implements
/// InviteSearch` bilan yozilgan soxta qidiruvchilar buzilmasin.
extension InviteSearchClosed on InviteSearch {
  /// Odam qidirish bu hisobga yopiq ([InviteSearch.closedCode]): `search`
  /// doim bo'sh natija beradi va so'rov yubormaydi. Oynalar sessiya bo'yi
  /// belgini [peopleSearchClosedProvider] dan o'qiydi.
  bool get closed => _searchClosed;
}

/// Qidiruvdagi odam (ichki): to'liq telefon faqat moslash uchun shu yerda,
/// natijaga ([candidate]) yashirilgan holda chiqadi.
class _Person {
  _Person({
    required this.id,
    required this.name,
    required this.phone,
    this.publicId = '',
    this.region = '',
    this.role = InviteRole.other,
    this.status = '',
    this.avatarUrl = '',
  }) : rawHay = '$name $phone $publicId'.toLowerCase(),
       foldedHay = _Needle.fold('$name $phone $publicId'),
       phoneDigits = phone.replaceAll(RegExp(r'\D'), '');

  final String id;
  final String name;
  final String phone;
  final String publicId;
  final String region;
  final InviteRole role;
  final String status;
  final String avatarUrl;

  /// Web'dagi qidiruv maydoni (`name phone lexgoId`, kichik harfda).
  final String rawHay;

  /// Yozuvi va tutuq belgisi bir xillashtirilgan maydon ([_Needle.fold]).
  final String foldedHay;
  final String phoneDigits;

  InviteCandidate get candidate => InviteCandidate(
    id: id,
    name: personName(name),
    maskedPhone: phone.isEmpty ? '' : maskUzPhone(phone),
    publicId: publicId,
    region: region,
    role: role,
    avatarUrl: avatarUrl,
  );

  /// `/users/search` qatori (web `searchUsers`).
  factory _Person.user(Map<String, dynamic> d) {
    final u = dict(d['user']);
    var name = str(pick(d, const ['name', 'full_name']) ?? pick(u, const ['name'])).trim();
    if (name.isEmpty) {
      name = [
        str(pick(d, const ['first_name']) ?? pick(u, const ['first_name'])).trim(),
        str(pick(d, const ['last_name']) ?? pick(u, const ['last_name'])).trim(),
      ].where((s) => s.isNotEmpty).join(' ');
    }
    return _Person(
      id: str(pick(d, const ['id', 'user_id']) ?? pick(u, const ['id'])).trim(),
      name: name,
      phone: str(pick(d, const ['phone']) ?? pick(u, const ['phone'])).trim(),
      publicId: str(pick(d, const ['lexgo_id', 'lexgoId', 'public_id'])).trim(),
      role: InviteRole.of(str(pick(d, const ['role', 'seller_type']))),
      status: str(pick(d, const ['account_status']) ?? pick(u, const ['account_status'])).trim(),
      avatarUrl: _avatar(d, u),
    );
  }

  /// `/lawyers` (yoki `/marketplace/lawyers`) qatori (web `normLawyer`).
  factory _Person.lawyer(Map<String, dynamic> d) {
    final u = dict(d['user']);
    return _Person(
      id: str(pick(d, const ['user_id']) ?? pick(u, const ['id']) ?? pick(d, const ['id'])).trim(),
      name: str(pick(d, const ['lawyer_name', 'name']) ?? pick(u, const ['name']) ?? pick(d, const ['full_name']))
          .trim(),
      phone: str(pick(d, const ['phone']) ?? pick(u, const ['phone'])).trim(),
      publicId: str(pick(d, const ['public_id', 'lexgo_id'])).trim(),
      region: str(d['region']).trim(),
      role: InviteRole.of(str(d['seller_type'])),
      status: str(pick(d, const ['account_status']) ?? pick(u, const ['account_status'])).trim(),
      avatarUrl: _avatar(d, u),
    );
  }

  /// `/lawyers/me/clients` qatori (web `getLawyerClients`): telefon backend
  /// ruxsat bergandagina (`phone_visible` / `client_phone_visible`).
  factory _Person.client(Map<String, dynamic> d) => _Person(
    id: str(d['id']).trim(),
    name: str(d['name']).trim(),
    phone: _phoneHidden(d) ? '' : str(d['phone']).trim(),
    publicId: str(pick(d, const ['lexgo_id', 'public_id'])).trim(),
    role: InviteRole.client,
    status: str(d['account_status']).trim(),
  );

  /// Web `phoneGateOf([d, d.client], [d])`: `phone_visible == false` yoki
  /// `phone_hidden_reason` bo'lsa (shaxsda yoki ichki `client` da), ota
  /// obyektda `client_phone_*` — yashirin.
  static bool _phoneHidden(Map<String, dynamic> d) {
    bool hidden(Map<String, dynamic> m, String flagKey, String reasonKey) {
      final flag = m[flagKey];
      return flag == false || (flag != true && str(m[reasonKey]).trim().isNotEmpty);
    }

    final inner = dict(d['client']);
    return hidden(d, 'phone_visible', 'phone_hidden_reason') ||
        hidden(inner, 'phone_visible', 'phone_hidden_reason') ||
        hidden(d, 'client_phone_visible', 'client_phone_hidden_reason');
  }

  static String _avatar(Map<String, dynamic> d, Map<String, dynamic> u) {
    final s = str(pick(d, const ['avatar_url', 'photo_url']) ?? pick(u, const ['avatar_url', 'photo_url'])).trim();
    if (s.isEmpty) return '';
    final lower = s.toLowerCase();
    if (lower.startsWith('https://') || lower.startsWith('http://') || lower.startsWith('data:image/')) return s;
    if (s.startsWith('//') || RegExp(r'^[a-z][a-z0-9+.-]*:', caseSensitive: false).hasMatch(s)) return '';
    final base = Env.apiBase.replaceAll(RegExp(r'/+$'), '');
    return s.startsWith('/') ? '$base$s' : '$base/$s';
  }
}

/// Qidiruv so'zi: web qoidasi (kichik harfdagi qism yoki kamida 4 ta raqam
/// telefon ichida) va bir xillashtirilgan yozuv bo'yicha.
class _Needle {
  _Needle(String q) : raw = q.toLowerCase(), folded = fold(q), digits = q.replaceAll(RegExp(r'\D'), '');

  final String raw;
  final String folded;
  final String digits;

  bool matches(_Person p) =>
      p.rawHay.contains(raw) ||
      (folded.isNotEmpty && p.foldedHay.contains(folded)) ||
      (digits.length >= InviteSearch.minPhoneDigits && p.phoneDigits.contains(digits));

  static final _apostrophes = RegExp('[ʻʼ‘’`´′]');

  /// Kirill va yangi lotin — amaldagi lotinga, kichik harf, tutuq belgisi — `'`.
  static String fold(String s) =>
      UzTranslit.newToLat(UzTranslit.cyrToLat(s)).toLowerCase().replaceAll(_apostrophes, "'");
}
