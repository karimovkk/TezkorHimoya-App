import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_home.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';

/// "Bo'limlar" — mijozning bosh sahifasidagi "Xizmatlar" to'ri bilan bir xil
/// oq kartalar ([ServiceGrid.proportional], 2026-11-28: kvadratga yaqin, belgi va nom karta eniga mutanosib — har
/// telefonda bir xil ko'rinish; nom ikki qatorli joyning o'rtasida; so'z bo'linmaydi, "…" yo'q). "Yangi buyurtmalar" kartasining belgisida — javob
/// kutayotganlar soni ("Buyurtmalar" nishoni bilan bitta manba). Qaysi
/// kartalar — [sellerHomeSections] (rol, rol siyosati va tasdiq holati).
///
/// "Hujjat skaneri" — "Skanerlarim" sahifasi (2026-11-23, egasi: "skanerlarim degan joyiga olib kirishi
/// kerak"; skaner o'sha sahifadan va sarlavhadagi kameradan ochiladi). "Qo'ng'iroqlar" — qo'ng'iroqlar tarixi
/// ("Uchrashuvlar" o'rnida, telefon belgisi).
///
/// Juda tor joyda (320 pt va katta tizim matni) eng uzun so'z 3 ustunli kartaga eng kichik shriftda ham
/// sig'masa ("Удостоверение", "Xizmatlarim") — to'r 2 ustunli bo'ladi ([columnsFor]): so'z o'rtasidan bo'linmaydi.
class SellerHomeSectionsGrid extends ConsumerWidget {
  const SellerHomeSectionsGrid({super.key});

  static const columns = 3;
  static const gap = 12.0;

  /// Ustunlar soni: [labels] 3 ustunli mutanosib kartaga ([ServiceGrid.tilePlan]) eng kichik shriftda ham
  /// so'z bo'linmasdan va uch qatorgacha sig'sa — 3, aks holda 2.
  static int columnsFor(BuildContext context, Iterable<String> labels, double width) {
    final plan = ServiceGrid.tilePlan(
      labels.toList(),
      width,
      columns,
      gap: gap,
      base: ServiceGrid.tileLabelStyle(Theme.of(context)),
      scaler: MediaQuery.textScalerOf(context),
      direction: Directionality.of(context),
    );
    return plan.whole ? columns : 2;
  }

  static String _glyph(String name) => 'assets/images/glyphs/$name.png';
  static String _service(String name) => 'assets/images/services/$name.png';

  /// Karta belgisi (bir rangli PNG — tema ko'kiga bo'yaladi). Bitta to'rda
  /// belgilar takrorlanmaydi: "Fayllar" — papka, "Mening ishlarim" — portfel,
  /// "Kalendar" — kalendar, "Ish vaqti" — soat, "Vazifalar" — planshet,
  /// "Hujjat skaneri" — burchak qavslari ichida varaq.
  static String imageOf(SellerHomeSection s) => switch (s) {
    SellerHomeSection.newOrders => _glyph('inbox'),
    SellerHomeSection.activeOrders => _service('orders'),
    SellerHomeSection.urgent => _service('urgent'),
    SellerHomeSection.documents => _service('documents'),
    SellerHomeSection.cases => _glyph('briefcase'),
    SellerHomeSection.services => _glyph('store'),
    SellerHomeSection.schedule => _glyph('clock'),
    SellerHomeSection.license => _glyph('certificate'),
    SellerHomeSection.experience => _glyph('briefcase'),
    SellerHomeSection.achievements => _glyph('trophy'),
    SellerHomeSection.profile => _glyph('person'),
    SellerHomeSection.support => _glyph('support'),
    SellerHomeSection.recordings => _glyph('history'),
    SellerHomeSection.docRequests => _glyph('inbox'),
    SellerHomeSection.clients => _glyph('group'),
    SellerHomeSection.tasks => _glyph('checklist'),
    SellerHomeSection.calendar => _glyph('calendar'),
    SellerHomeSection.files => _service('my_documents'),
    SellerHomeSection.scanner => _glyph('scanner'),
    SellerHomeSection.meetings => _glyph('video'),
    SellerHomeSection.calls => _glyph('phone_call'),
    SellerHomeSection.templates => _glyph('copy'),
    SellerHomeSection.organization => _glyph('organization'),
  };

  /// Karta nomi.
  static String labelOf(AppLocalizations l, SellerHomeSection s) => switch (s) {
    SellerHomeSection.newOrders => l.sellerCabinetNewOrders,
    SellerHomeSection.activeOrders => l.sellerHomeActiveOrders,
    SellerHomeSection.urgent => l.sellerKitMenuUrgent,
    SellerHomeSection.documents => l.sellerKitMenuDocuments,
    SellerHomeSection.cases => l.sellerWorkMyCases,
    SellerHomeSection.services => l.sellerV3KitTabServices,
    SellerHomeSection.schedule => l.sellerCabinetQuickSchedule,
    SellerHomeSection.license => l.sellerCabinetQuickLicense,
    SellerHomeSection.experience => l.sellerCabinetQuickExperience,
    SellerHomeSection.achievements => l.sellerCabinetQuickAchievements,
    SellerHomeSection.profile => l.sellerHomeMyProfile,
    SellerHomeSection.support => l.commonSupport,
    SellerHomeSection.recordings => l.recordingsMenu,
    SellerHomeSection.docRequests => l.docRequestsSellerMenu,
    SellerHomeSection.clients => l.sellerClientsTitle,
    SellerHomeSection.tasks => l.tasksTitle,
    SellerHomeSection.calendar => l.calendarTitle,
    SellerHomeSection.files => l.workspaceTitle,
    SellerHomeSection.scanner => l.navWorkspaceScanner,
    SellerHomeSection.meetings => l.meetingsTitle,
    SellerHomeSection.calls => l.sellerHomeCalls,
    SellerHomeSection.templates => l.lawyerTemplatesTitle,
    SellerHomeSection.organization => l.organizationTitle,
  };

  /// Karta bosilganda — o'z sahifasi.
  static void _open(BuildContext context, SellerHomeSection s) => openRoute(context, sellerHomeRouteOf(s));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    if (sellerHomeSections(session, columns: columns).isEmpty) return const SizedBox.shrink();
    // Buyurtmalar nishoni va "Yangi · N" bilan bitta son.
    final waiting = ref.watch(pendingAnswerCountProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SellerHomeHeader(title: l.sellerHomeSections),
        LayoutBuilder(
          builder: (context, c) {
            // Ikkala joylashuvdagi hamma nom (to'ldiruvchi kartalar ham) o'lchanadi.
            final all = {...sellerHomeSections(session, columns: columns), ...sellerHomeSections(session, columns: 2)};
            final n = columnsFor(context, [for (final s in all) labelOf(l, s)], c.maxWidth);
            // Mijoz bosh sahifasidagi «Xizmatlar» bilan bir xil mutanosib kartalar (2026-11-28, egasi namunasi).
            return ServiceGrid(
              columns: n,
              gap: gap,
              proportional: true,
              items: [
                for (final s in sellerHomeSections(session, columns: n))
                  ServiceItem(
                    key: ValueKey('seller-home-${s.name}'),
                    label: labelOf(l, s),
                    image: imageOf(s),
                    count: s == SellerHomeSection.newOrders ? waiting : 0,
                    onTap: () => _open(context, s),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
