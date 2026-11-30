import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';

/// "Faol" tanlovi nega yopiq (web `StatusSwitch.lockActive`,
/// `ServiceManager.changeStatus`): faqat xizmat hozir faol bo'lmaganda.
enum StatusLock {
  /// Yangi xizmat qoidalari qabul qilinmagan (sotuvchining o'zi qabul qiladi).
  rules,

  /// Tashkilot egasi rejimi: qoidalarni a'zo o'zi qabul qilishi kerak.
  ownerRules,

  /// Xizmat sozlamalari veb-kabinetda hali yakunlanmagan.
  setup,

  /// Tezkor Himoya xizmatni katalogda to'xtatgan.
  catalog,
}

/// Holat tanlagichi ostidagi bitta qator: tanlangan holat nimani anglatadi
/// yoki xizmat nega mijozlarga ko'rinmaydi (yoki nega yoqib bo'lmaydi).
enum StatusNote {
  active,
  paused,
  inactive,
  lockRules,
  lockOwnerRules,
  lockSetup,
  catalogOff,
  setupPending,
  rulesPending,
  unverified,
  other,
}

/// "Xizmatlarim" kartasidagi holat tanlagichi qoidalari (2026-11-24, egasi:
/// "holatlarni cardning o'ziga ham chiqarish kerak"). Faqat hisoblaydi —
/// so'rov yubormaydi.
///
/// - Pauza va nofaol doim tanlanadi (web ham shunday).
/// - "Faol" yopiladi: katalogda to'xtatilgan, qoidalar qabul qilinmagan
///   (yoki umumiy darvoza yopiq) yoki sozlamalar yakunlanmagan bo'lsa —
///   xizmat allaqachon faol bo'lmasa. Yopiq "Faol" bosilsa, yo'li ochiladi
///   (qoidalar oynasi), yo'li yo'q bo'lsa — faqat sababi.
/// - Profil tasdiqlanmagani yoqishni to'smaydi (web): xizmat tasdiqdan keyin
///   ko'rinadi — qatorda shu aytiladi.
abstract final class ServiceStatusRules {
  /// "Faol" ni nima yopadi ([status] — ko'rsatilayotgan holat; faol bo'lsa —
  /// hech narsa). [self] — sotuvchining o'z xizmati, [gateClosed] — umumiy
  /// qoidalar darvozasi yopiq (qabul qilinmagan qoida bor).
  static StatusLock? lockOf(ServiceRow row, {required String status, bool self = true, bool gateClosed = false}) {
    if (status == ServiceStatuses.active) return null;
    final item = row.item;
    if (!item.service.isActive) return StatusLock.catalog;
    if (item.rulesPending) return self ? StatusLock.rules : StatusLock.ownerRules;
    if (self && gateClosed) return StatusLock.rules;
    if (!item.setupDone) return StatusLock.setup;
    return null;
  }

  /// Tanlagich ostidagi qator. [status] — ko'rsatilayotgan holat (saqlanayotgan
  /// tanlov ham), [lock] — [lockOf] natijasi.
  static StatusNote noteOf(ServiceRow row, {required String status, StatusLock? lock}) {
    if (lock != null) {
      return switch (lock) {
        StatusLock.rules => StatusNote.lockRules,
        StatusLock.ownerRules => StatusNote.lockOwnerRules,
        StatusLock.setup => StatusNote.lockSetup,
        StatusLock.catalog => StatusNote.catalogOff,
      };
    }
    // Server holati bilan bir xil bo'lsa — ko'rinmaslik sababi (holatdan boshqa).
    if (row.group == ServiceGroup.hidden && status == row.item.status) {
      switch (row.reason) {
        case HiddenReason.catalogOff:
          return StatusNote.catalogOff;
        case HiddenReason.rulesPending:
          return StatusNote.rulesPending;
        case HiddenReason.setupPending:
          return StatusNote.setupPending;
        case HiddenReason.unverified:
          return StatusNote.unverified;
        case HiddenReason.other || null:
          return StatusNote.other;
        case HiddenReason.inactive || HiddenReason.paused:
          break;
      }
    }
    return switch (status) {
      ServiceStatuses.active => StatusNote.active,
      ServiceStatuses.paused => StatusNote.paused,
      _ => StatusNote.inactive,
    };
  }

  /// Qator diqqat talab qiladimi (sabab yoki yopiq "Faol") — aks holda oddiy
  /// ma'no (kulrang).
  static bool attention(StatusNote note) =>
      note != StatusNote.active && note != StatusNote.paused && note != StatusNote.inactive;
}
