import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';

/// "Xizmatlarim" guruhlari (2026-11-21, egasi tasdiqlagan tartib): avval
/// mijozlarga ko'rinmaydiganlar (har biri aniq sabab va bitta tuzatish
/// bilan), keyin ko'rinadiganlar, oxirida sotuvchi o'zi pauzaga qo'yganlar.
enum ServiceGroup { hidden, visible, paused }

/// Ko'rinmaydigan xizmatning bitta tuzatishi.
enum ServiceFix {
  /// Yangi qoidalarni ko'rish va qabul qilish.
  rules,

  /// Faollashtirish (nofaol xizmat).
  activate,

  /// Sababi noma'lum — yordamga yozish.
  support,
}

/// Bitta xizmat: guruhi, asosiy sababi va tuzatishi.
class ServiceRow {
  const ServiceRow({required this.item, required this.group, this.reason, this.fix});

  final ManagedService item;
  final ServiceGroup group;

  /// Ko'rinmaslikning asosiy sababi (ko'rinadigan va pauzadagida — null).
  final HiddenReason? reason;

  /// Bitta tuzatish (yo'q bo'lsa — null: katalogda to'xtatilgan, profil
  /// tasdiqlanmagan, sozlamalar veb-kabinetda yakunlanmagan). Ko'rinadigan xizmatda — faqat
  /// yangi qoidalar chiqqanda [ServiceFix.rules].
  final ServiceFix? fix;
}

/// Sahifa uchun guruhlangan ro'yxat (backend tartibi saqlanadi).
class ServicesOverview {
  const ServicesOverview({
    required this.hidden,
    required this.visible,
    required this.paused,
    required this.profileVerified,
  });

  final List<ServiceRow> hidden;
  final List<ServiceRow> visible;
  final List<ServiceRow> paused;

  /// Profil tasdiqlangan (aks holda tepada bitta eslatma va "Tasdiqdan o'tish").
  final bool profileVerified;

  int get total => hidden.length + visible.length + paused.length;
  int get shown => visible.length;

  /// Sabablarning muhimlik tartibi: tuzatib bo'lmaydigani birinchi
  /// (katalogda to'xtatilgan — boshqa tuzatish befoyda), keyin qoidalar,
  /// sozlamalar, holat; profil tasdig'i — oxirida (u butun profilga tegishli).
  static const _priority = [
    HiddenReason.catalogOff,
    HiddenReason.rulesPending,
    HiddenReason.setupPending,
    HiddenReason.inactive,
    HiddenReason.paused,
    HiddenReason.other,
    HiddenReason.unverified,
  ];

  static ServiceRow rowOf(ManagedServices data, ManagedService item) {
    final reasons = data.hiddenReasons(item);
    if (reasons.isEmpty) {
      return ServiceRow(item: item, group: ServiceGroup.visible, fix: item.rulesPending ? ServiceFix.rules : null);
    }
    final own = reasons.where((r) => r != HiddenReason.unverified).toList();
    if (own.length == 1 && own.single == HiddenReason.paused) {
      return ServiceRow(item: item, group: ServiceGroup.paused);
    }
    final reason = _priority.firstWhere(reasons.contains);
    return ServiceRow(item: item, group: ServiceGroup.hidden, reason: reason, fix: _fixOf(reason));
  }

  static ServiceFix? _fixOf(HiddenReason reason) => switch (reason) {
    HiddenReason.rulesPending => ServiceFix.rules,
    HiddenReason.inactive || HiddenReason.paused => ServiceFix.activate,
    HiddenReason.other => ServiceFix.support,
    // Sozlamalar veb-kabinetda yakunlanadi — ilovada tuzatish yo'q.
    HiddenReason.catalogOff || HiddenReason.unverified || HiddenReason.setupPending => null,
  };

  factory ServicesOverview.of(ManagedServices data) {
    final hidden = <ServiceRow>[];
    final visible = <ServiceRow>[];
    final paused = <ServiceRow>[];
    for (final item in data.items) {
      final row = rowOf(data, item);
      switch (row.group) {
        case ServiceGroup.hidden:
          hidden.add(row);
        case ServiceGroup.visible:
          visible.add(row);
        case ServiceGroup.paused:
          paused.add(row);
      }
    }
    return ServicesOverview(hidden: hidden, visible: visible, paused: paused, profileVerified: data.profile.verified);
  }
}

/// Ro'yxatda qidiruv shu sondan ko'p xizmat bo'lganda chiqadi.
const servicesSearchFrom = 8;

final _spaces = RegExp(r'\s+');

/// Qidiruv uchun matn: kichik harf, `ʻ ' ‘ ’ `` bir xil, ortiqcha bo'shliqsiz.
String searchKey(String s) => s.toLowerCase().replaceAll(RegExp('[ʻʼ‘’`´]'), "'").replaceAll(_spaces, ' ').trim();

/// [query] dagi har so'z [haystack] da bor (web `matchesSearch`). Bo'sh
/// so'rov — hammasi mos.
bool matchesQuery(String haystack, String query) {
  final q = searchKey(query);
  if (q.isEmpty) return true;
  final h = searchKey(haystack);
  return q.split(' ').every(h.contains);
}

/// Qidiruvga mos qatorlar (nom, toifa va tajriba izohi bo'yicha). [nameOf] —
/// ilova tilidagi xizmat nomi.
List<ServiceRow> filterRows(List<ServiceRow> rows, String query, String Function(ManagedService item) nameOf) {
  if (searchKey(query).isEmpty) return rows;
  return rows
      .where(
        (r) => matchesQuery(
          '${nameOf(r.item)} ${r.item.service.categoryTitle} ${r.item.service.title} ${r.item.experienceNote}',
          query,
        ),
      )
      .toList();
}
