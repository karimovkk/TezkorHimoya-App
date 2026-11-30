import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_step.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';

// Advokat/yurist bosh sahifasi (v3 "A", egasi tasdiqlagan prototip,
// 2026-11-21) — ko'rinish modeli: "Bo'limlar" kartalari, "Jarayondagi
// ishlar" ro'yxati va advokat yo'li bosqichi, tasdiqdan o'tish holati.
// Biznes qoidalari o'zgarmagan: yashirin sahifa ko'rsatilmaydi va so'rovi
// yuborilmaydi, tasdiqlanmagan hisobda ish so'rovlari yo'q.

/// "Bo'limlar" to'ridagi karta (mijozdagi "Xizmatlar" kartalari kabi).
enum SellerHomeSection {
  /// Buyurtmalar tabi, "Yangi" filtri (belgida javob kutayotganlar soni).
  newOrders,

  /// Buyurtmalar tabi, "Faol" filtri.
  activeOrders,

  /// Tezkor so'rovlar (page_id: `urgent_jobs`).
  urgent,

  /// Hujjat so'rovlari (page_id: `lawyer_document_requests`).
  documents,

  /// Mening ishlarim (page_id: `lawyer_works`).
  cases,

  /// Xizmatlarim (pastki menyu bo'limi).
  services,

  /// Ish vaqti.
  schedule,

  /// Advokatlik guvohnomasi (faqat advokat).
  license,

  /// Tajriba.
  experience,

  /// Yutuqlar (faqat advokat).
  achievements,

  /// Profilni tahrirlash.
  profile,

  /// Yordam — oxirgi qatorni to'ldirish uchun.
  support,

  /// Uchrashuv yozuvlari (2026-11-21: "Xizmatlarim" o'rnida — u pastki menyuda bor).
  recordings,

  /// Mijozlardan hujjatlar (2026-11-21: "Yangi buyurtmalar" o'rnida — Buyurtmalar pastki menyuda).
  docRequests,

  /// Mijozlar — mijozlar bazasi (2026-11-23).
  clients,

  /// Vazifalar (2026-11-23).
  tasks,

  /// Kalendar — sud majlislari va muddatlar (2026-11-23).
  calendar,

  /// Fayllar — ish fayllari (2026-11-23).
  files,

  /// Hujjat skaneri (2026-11-23): "Skanerlarim" sahifasi (egasi: "skanerlarim degan joyiga olib kirishi
  /// kerak" — skaner u yerdan ochiladi).
  scanner,

  /// Uchrashuvlar (2026-11-23; `meetingsOpenFor` ochiq bo'lsa). Bosh sahifa to'rida yo'q — o'rnida
  /// [calls] (egasi, 2026-11-23: "uchrashuvlar emas, qo'ng'iroqlar bo'lsin").
  meetings,

  /// Qo'ng'iroqlar — qo'ng'iroqlar tarixi (2026-11-23).
  calls,

  /// Hujjat shablonlari (2026-11-23, faqat yurist).
  templates,

  /// Tashkilot (2026-11-23, advokat tashkiloti egasi; rol siyosati ochsa).
  organization,
}

/// Karta ochadigan manzil (ochish — `openRoute`: tab ildizi `go`, qolgani
/// `push`). Hujjat skaneri — "Skanerlarim".
String sellerHomeRouteOf(SellerHomeSection s) => switch (s) {
  SellerHomeSection.newOrders => Routes.sellerRequestsAt(Routes.sectionNew),
  SellerHomeSection.activeOrders => Routes.sellerRequestsAt(Routes.sectionActive),
  SellerHomeSection.urgent => Routes.sellerUrgentList,
  SellerHomeSection.documents => Routes.sellerDocumentsList,
  SellerHomeSection.cases => Routes.cases,
  SellerHomeSection.services => Routes.services,
  SellerHomeSection.schedule => Routes.availability,
  SellerHomeSection.license => Routes.license,
  SellerHomeSection.experience => Routes.experience,
  SellerHomeSection.achievements => Routes.achievements,
  SellerHomeSection.profile => Routes.sellerProfileEdit,
  SellerHomeSection.support => Routes.support,
  SellerHomeSection.recordings => Routes.recordings,
  SellerHomeSection.docRequests => Routes.sellerDocRequests,
  SellerHomeSection.clients => Routes.sellerClients,
  SellerHomeSection.tasks => Routes.sellerTasks,
  SellerHomeSection.calendar => Routes.sellerCalendar,
  SellerHomeSection.files => Routes.sellerFiles,
  SellerHomeSection.scanner => Routes.scans,
  SellerHomeSection.meetings => Routes.meetings,
  SellerHomeSection.calls => Routes.sellerCalls,
  SellerHomeSection.templates => Routes.sellerTemplates,
  SellerHomeSection.organization => Routes.organizations,
};

/// Tasdiqlangan hisobning bo'limlari — kundalik ish uchun muhimlik tartibida
/// (2026-11-23, egasi: "yaxshiroq bo'limlar — tushunarliroq, muhimroqlarini").
/// Ochiqlaridan birinchi [_verifiedCount] tasi chiziladi, qolganlari — chala
/// qatorni to'ldiruvchilar (2 ustunda).
const _verifiedPriority = [
  // Navbatdagi ish (rol siyosati ochsa — yurist; oddiy advokatga yopiq).
  SellerHomeSection.urgent,
  SellerHomeSection.documents,
  SellerHomeSection.cases,
  // Tashkilot egasi (advokat tashkiloti) — o'z jamoasi.
  SellerHomeSection.organization,
  // Odamlar, ish, hujjatlar va aloqa.
  SellerHomeSection.clients,
  SellerHomeSection.tasks,
  SellerHomeSection.files,
  SellerHomeSection.docRequests,
  SellerHomeSection.calls,
  SellerHomeSection.recordings,
  // Kasbiy profil.
  SellerHomeSection.schedule,
  SellerHomeSection.achievements,
  SellerHomeSection.experience,
  SellerHomeSection.templates,
  // Pastki menyudagilar (Buyurtmalar, TH AI, Xizmatlarim), Kalendar (bosh sahifadagi
  // kalendar) va skaner (sarlavhadagi kamera va Fayllarim) to'rda takrorlanmaydi
  // (2026-11-23, egasi: "bitta bo'limni 2-3 xil qilib yubormang").
];

/// Tasdiqlangan hisobda bosh sahifadagi kartalar soni — 2 ta to'liq qator (2026-11-23, egasi: "6 ta bo'lim
/// qolsin").
const _verifiedCount = 6;

/// "Bo'limlar" kartalari rol va holatga qarab:
///
/// - tasdiqlangan hisob (2026-11-23 kechqurun) — [_verifiedPriority] tartibida,
///   ochiq bo'limlardan birinchi [_verifiedCount] tasi (6 ta, 2 × 3):
///   - oddiy advokat: Mijozlarim, Vazifalarim, Fayllarim · Mijozlardan
///     hujjatlar, Qo'ng'iroqlarim, Uchrashuv yozuvlari;
///   - yurist (rol siyosati ochsa): Tezkor so'rovlar, Hujjat so'rovlari,
///     Mening ishlarim · Mijozlarim, Vazifalarim, Fayllarim;
///   - advokat tashkiloti egasi — Tashkilot ham (jamoa ishlaridan keyin);
///   - pastki menyudagilar (Buyurtmalar, TH AI, Xizmatlarim), kalendar va
///     skaner yo'q (sahifaning boshqa joyida bor);
/// - tasdiqlanmagan: buyurtma bo'limlari yo'q, faqat profilni tayyorlash —
///   advokat: Ish vaqti, Guvohnoma, Tajriba, Yutuqlar, Profilim, Yordam (ikki
///   to'la qator); yurist: Ish vaqti, Tajriba, Profilim (bitta to'la qator).
///   Xizmatlarim to'rda yo'q — pastki menyuda (2026-11-28).
///
/// Hisob ocha olmaydigan bo'lim (rol siyosati yopgan, tasdiqlanmagan hisob,
/// yuristga Tashkilot, advokatga Shablonlar — `appRedirect`) ko'rsatilmaydi,
/// o'rnini keyingisi oladi. Qatorlar to'liq bo'lsin: oxirgi qator chala qolsa
/// ([columns] ga karrali bo'lguncha) — tasdiqlangan hisobga ro'yxatning
/// keyingi ochiq bo'limlari, so'ng Profilim va Yordam; tasdiqlanmagan hisobga
/// Yordam qo'shiladi.
List<SellerHomeSection> sellerHomeSections(SessionState s, {int columns = 3}) {
  final advocate = s.user?.appRole == AppRole.advocate;
  bool open(SellerHomeSection x) =>
      appRedirect(session: s, consentRequired: false, path: Uri.parse(sellerHomeRouteOf(x)).path) == null;
  List<SellerHomeSection> filled(List<SellerHomeSection> items, List<SellerHomeSection> fillers) {
    for (final f in fillers) {
      if (columns <= 0 || items.length % columns == 0) break;
      if (open(f) && !items.contains(f)) items.add(f);
    }
    return items;
  }

  if (s.sellerLimited) {
    // Xizmatlarim — pastki menyuda (2026-11-28 UI/UX audit: bo'lim ikki joyda takrorlanmasin).
    return filled(
      [
        SellerHomeSection.schedule,
        if (advocate) SellerHomeSection.license,
        SellerHomeSection.experience,
        if (advocate) SellerHomeSection.achievements,
        SellerHomeSection.profile,
      ].where(open).toList(),
      const [SellerHomeSection.support],
    );
  }
  final ready = _verifiedPriority.where(open).toList();
  return filled(ready.take(_verifiedCount).toList(), [
    ...ready.skip(_verifiedCount),
    SellerHomeSection.profile,
    SellerHomeSection.support,
  ]);
}

/// Bosh sahifadagi kalendar ("Bo'limlar"dan keyin, 2026-11-23): tasdiqlangan hisob va kalendar sahifasi ochiq
/// bo'lsa (rol siyosati yopmagan — `appRedirect`).
bool sellerHomeCalendarOpen(SessionState s) =>
    s.isSeller &&
    !s.sellerLimited &&
    appRedirect(session: s, consentRequired: false, path: Routes.sellerCalendar) == null;

/// Bosh sahifadagi "Jarayondagi ishlar": Buyurtmalar tabining "Faol"
/// filtri bilan BITTA qoida ([activeOrderCases]: ochiq, javob kutmayotgan
/// buyurtmalar; advokatdan amal kutilayotganlari birinchi — ishni boshlash,
/// keyin topshirish muddati bo'yicha). [complete] —
/// ro'yxat to'liq yuklangan (keyingi sahifa yo'q): son faqat shunda
/// ko'rsatiladi. Tasdiqlanmagan hisobda bo'sh va hech narsa so'ralmaydi.
typedef SellerHomeCases = ({List<SellerOrderCase> cases, bool complete});

final sellerHomeCasesProvider = Provider.autoDispose<AsyncValue<SellerHomeCases>>((ref) {
  final gate = ref.watch(
    sessionProvider.select((s) => (open: s.isSeller && !s.sellerLimited, viewer: s.user?.id ?? '')),
  );
  if (!gate.open) return const AsyncData((cases: <SellerOrderCase>[], complete: true));
  return ref
      .watch(sellerOrdersProvider)
      .whenData((s) => (cases: activeOrderCases(s.items, gate.viewer), complete: !s.hasMore));
});

/// Tasdiqdan o'tish kartasining holati.
enum SellerVerifyStage {
  /// Qadamlar qolgan — "Davom etish" (onboarding sahifasi).
  steps,

  /// Hamma qadam bajarilgan — "Tekshiruvga yuborish".
  ready,

  /// Ariza yuborilgan — tekshiruv kutilmoqda (tugma yo'q).
  submitted,

  /// Tekshiruvchi tuzatishni so'ragan (yoki rad etgan) — sababi va "Davom etish".
  changes,
}

/// Tasdiqdan o'tish kartasi: holat, qadamlar (bajarilganlari tepada —
/// tik qadamlar "bajarildi → hozirgi → keyingi" tartibida o'qiladi),
/// bajarilganlar soni.
@immutable
class SellerVerifyView {
  const SellerVerifyView({required this.stage, required this.steps, required this.done, required this.total});

  final SellerVerifyStage stage;

  /// Qadamlar: avval bajarilganlari (asl tartibda), keyin qolganlari.
  final List<OnboardingStep> steps;
  final int done;
  final int total;

  /// Hozirgi qadam (tik qadamlardagi o'rni): birinchi bajarilmagani; hammasi
  /// bajarilgan bo'lsa — qadamlar soni.
  int get current {
    final i = steps.indexWhere((s) => !s.completed);
    return i < 0 ? steps.length : i;
  }

  /// Tuzatish so'ralgan holatlar (onboarding yoki hisob tekshiruvi).
  static const changeStatuses = {'changes_requested', 'rejected', 'needs_changes', 'returned', 'revision_required'};

  /// Ariza yuborilgan holatlar ('pending' — yuborilmagan hisobning ham
  /// standart holati, shuning uchun bu yerda yo'q).
  static const submittedStatuses = {
    'submitted',
    'pending_review',
    'in_review',
    'under_review',
    'review',
    'moderation',
    'on_moderation',
  };

  /// [progress] (`GET /seller-onboarding/progress`), kabinetdagi tekshiruv
  /// holati ([verificationStatus]) va shu seansda yuborilgan ariza
  /// ([submitted] — `POST /seller-onboarding/submit` javobi; bo'sh — yo'q).
  factory SellerVerifyView.of(OnboardingProgress progress, {String verificationStatus = '', String submitted = ''}) {
    final status = progress.status.trim().toLowerCase();
    // Kabinet holati bo'sh bo'lsa — progress'dagi `verification_status` (2026-11-23, BACKEND_FIXES_LIVE).
    final account = verificationStatus.trim().isNotEmpty
        ? verificationStatus.trim().toLowerCase()
        : progress.verificationStatus;
    final stage = changeStatuses.contains(status) || changeStatuses.contains(account)
        ? SellerVerifyStage.changes
        : (submitted.isNotEmpty ||
              progress.submitted ||
              submittedStatuses.contains(status) ||
              submittedStatuses.contains(account))
        ? SellerVerifyStage.submitted
        : progress.done
        ? SellerVerifyStage.ready
        : SellerVerifyStage.steps;
    return SellerVerifyView(
      stage: stage,
      steps: [...progress.steps.where((s) => s.completed), ...progress.steps.where((s) => !s.completed)],
      done: progress.completedCount,
      total: progress.totalCount,
    );
  }
}

/// Shu seansda tekshiruvga yuborilgan ariza holati (`POST
/// /seller-onboarding/submit` javobidagi `status`; '' — yuborilmagan).
/// Hisob almashsa tozalanadi. Onboarding sahifasidan yuborilganda ham
/// [SellerOnboardingSubmit.mark] chaqirilsa — bosh sahifa "Tekshiruvda" deydi.
final sellerOnboardingSubmitProvider = NotifierProvider<SellerOnboardingSubmit, String>(SellerOnboardingSubmit.new);

class SellerOnboardingSubmit extends Notifier<String> {
  @override
  String build() {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    return '';
  }

  /// Ariza yuborildi ([status] — server javobi; bo'sh bo'lsa `submitted`).
  void mark(String status) => state = status.trim().isEmpty ? 'submitted' : status.trim();
}
