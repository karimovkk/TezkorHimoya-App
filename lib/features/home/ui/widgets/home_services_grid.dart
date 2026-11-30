import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';

/// Bitta xizmat kartasi: belgi, nom va ochiladigan sahifa.
class _Service {
  const _Service(
    this.label,
    this.route, {
    this.image,
    this.icon,
    this.tab = false,
    this.badge,
    this.key,
    this.urgent = false,
  });

  final String label;
  final String route;

  /// Foydalanuvchi bergan belgi (`assets/images/services/`, bir rangli PNG —
  /// tema rangiga bo'yaladi). Bo'lmasa [icon].
  final String? image;
  final IconData? icon;

  /// Pastki menyu tabi (`go`), aks holda ustiga ochiladi (`push`).
  final bool tab;

  /// Burchakdagi lenta yozuvi ("yangi"); null — yo'q.
  final String? badge;

  /// Shoshilinch (SOS): belgi qizil — e'tibor tortadi (2026-11-21, egasi talabi).
  final bool urgent;

  /// Tanishtiruv nishoni (kartaning o'zi); null — nishon emas.
  final GlobalKey? key;
}

/// Bosh sahifadagi "Xizmatlar" bo'limi (foydalanuvchi namunasi, 2026-11-15;
/// avvalgi to'rtta belgili "tezkor amallar" qatori o'rnida).
///
/// - Sarlavha "Xizmatlar" ("Barchasi" tugmasi 2026-11-18 foydalanuvchi qarori
///   bilan olib tashlangan — birinchi karta "Xizmatlar" o'zi Xizmatlar tabini ochadi).
/// - Ostida 3 ustunli (tor ekran va juda katta matnda — [narrowColumns]) oq
///   kartalar ([ServiceGrid]): tepada belgi (foydalanuvchi
///   bergan, `design/xizmatlar/` → `assets/images/services/`, tema rangida),
///   ostida nomi — karta ichida, o'rtada. Nom joyi hamma kartada bir xil — eng
///   uzun nomga qarab 2 yoki 3 qator ("Tezkor navbatchi advokat"); uzun so'z
///   sig'masa shrifti biroz kichrayadi.
/// - Kartalar (3 × 3): Xizmatlar, Avtoavariya (YTH), Tezkor navbatchi advokat,
///   Uchrashuv yozuvlari, Sun'iy intellekt, Mutaxassislar, Yuridik hujjatlarim,
///   Shoshilinch yordam, Hujjat tayyorlash.
/// - Faqat shu hisob ocha oladigan bo'limlar (rol siyosati); birorta ham
///   bo'lmasa — bo'lim ko'rsatilmaydi.
class HomeServicesGrid extends ConsumerWidget {
  const HomeServicesGrid({super.key, this.servicesKey, this.trafficKey, this.urgentKey, this.sosKey});

  /// Kartalar — [ServiceGrid.proportional] (2026-11-28, egasi namunasi: kvadratga yaqin karta, belgi va nom karta
  /// eniga mutanosib — har telefonda bir xil ko'rinish; nomlar ikki qatorli joyning o'rtasida, uzunlari uchinchi
  /// qatorga o'tadi, hamma kartada shrift bir xil, so'z bo'linmaydi). Avvalgi "katta belgi" (1,3 baravar) va
  /// qatorga qarab kichrayish 2026-11-28 da almashtirilgan.

  /// Tanishtiruv nishonlari — kartalarning o'zi (2026-11-21, egasi: "faqat
  /// xizmatlar cardini o'zini fokus qilsin"): "Xizmatlar", "Avtoavariya (YTH)",
  /// "Tezkor navbatchi advokat" va "Shoshilinch yordam" (SOS).
  final GlobalKey? servicesKey;
  final GlobalKey? trafficKey;
  final GlobalKey? urgentKey;
  final GlobalKey? sosKey;

  /// "YTH bo'yicha konsultatsiya" — Tezkor navbatchi advokat katalogi kaliti
  /// (`service_kind`; urgent bo'limidagi `UrgentKinds.traffic` bilan bir xil —
  /// bo'limlar bir-birini import qilmaydi). Xizmatlar sahifasidagi YTH kartasi
  /// ham shu sahifani ochadi.
  static const trafficKind = 'traffic_accident_consultation';

  static const columns = 3;

  /// Juda tor joyda (2026-11-21: 320–430 pt va tizim matni ×2): 3 ustunli kartada
  /// nomning eng uzun so'zi eng kichik shriftda ham sig'masa ("Avtoavariya",
  /// "Shoshilinch") yoki nom 3 qatorga sig'masa — 2 ustun (tartib o'sha): so'z
  /// o'rtasidan bo'linmaydi, "…" yo'q. Oddiy va ×1,3 matnda — doim 3 ustun.
  static const narrowColumns = 2;
  static const gap = 12.0;

  static String _img(String name) => 'assets/images/services/$name.png';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    bool allowed(String route) =>
        appRedirect(session: session, consentRequired: false, path: Uri.parse(route).path) == null;
    final items = [
      // Birinchi — Xizmatlar: tabdagi yo'nalish va xizmatlar (filtrsiz, kartalar).
      _Service(
        l.homeServiceAll,
        Routes.lawyersFiltered(view: 'areas'),
        image: _img('all_services'),
        tab: true,
        key: servicesKey,
      ),
      // Avtoavariya (YTH) — ikkinchi, "Mutaxassislar" o'rnida (2026-11-21, egasi qarori): bosilsa
      // darhol "YTH bo'yicha konsultatsiya" xizmati sahifasi (avval butun Tezkor katalogi ochilardi).
      _Service(l.homeLegalTraffic, Routes.urgentNew(trafficKind), image: _img('traffic'), key: trafficKey),
      // Tezkor navbatchi advokat — uchinchi (2026-11-19, foydalanuvchi talabi). Burchakda "24/7"
      // lentasi — "Hujjat tayyorlash"dagi "yangi" bilan bir xil.
      _Service(l.homeServiceUrgent, Routes.urgent, image: _img('urgent'), badge: l.homeBadge247, key: urgentKey),
      // "Buyurtmalar" pastki menyuda bor — o'rnida menyuda yo'q bo'lim (2026-11-21, egasi talabi):
      // "Uchrashuv yozuvlari" (qo'ng'iroqlarni yozib olish, 8-band). Rasm belgisi yo'q — Phosphor.
      _Service(l.recordingsMenu, Routes.recordings, icon: AppIcons.waveformFill),
      // Sun'iy intellekt rasmi berilmagan — to'ldirilgan Phosphor belgisi.
      _Service(l.homeSvcAiTitle, Routes.ai, icon: AppIcons.aiFill, tab: true),
      // Mutaxassislar — oltinchi (2026-11-21, YTH bilan joy almashgan). "Xizmatlar"dan farqli:
      // darhol barcha mutaxassislar ro'yxati.
      _Service(l.homeQuickLawyers, Routes.lawyersFiltered(view: 'all'), image: _img('specialists'), tab: true),
      // Yuridik hujjatlarim — mijozning hujjat so'rovlari (pastki menyuda yo'q bo'lim).
      _Service(l.homeServiceMyDocs, Routes.documentRequests, image: _img('my_documents')),
      // Shoshilinch yuridik yordam (SOS) — ma'lumot va ishonch telefoni.
      _Service(l.homeServiceSos, Routes.sos, image: _img('sos'), key: sosKey, urgent: true),
      // Hujjat tayyorlash — eng oxirida (2026-11-19, foydalanuvchi talabi). Burchakda "yangi"
      // lentasi (foydalanuvchi namunasi, 2026-11-16).
      _Service(l.homeServiceDocs, Routes.documents, image: _img('documents'), badge: l.homeBadgeNew),
    ].where((s) => allowed(s.route)).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // "Barchasi"siz sarlavha: boshqa bo'limlar sarlavhasi (tugmali, 32 pt) bilan
        // bir xil bo'yda — sahifa ritmi buzilmasin.
        SectionHeader(title: l.homeServicesTitle, padding: const EdgeInsets.only(top: 4, bottom: 14)),
        ServiceGrid(
          columns: columns,
          narrowColumns: narrowColumns,
          gap: gap,
          proportional: true,
          items: [
            for (final s in items)
              ServiceItem(
                key: s.key,
                label: s.label,
                image: s.image,
                icon: s.icon,
                badge: s.badge,
                iconColor: s.urgent ? Theme.of(context).colorScheme.error : null,
                onTap: () => s.tab ? context.go(s.route) : context.push(s.route),
              ),
          ],
        ),
      ],
    );
  }
}
