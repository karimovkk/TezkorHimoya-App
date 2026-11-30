import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_attention_card.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/keep_alive_section.dart';

import 'package:tezkor_himoya_app/features/home/logic/home_providers.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_tour.dart';
import 'package:tezkor_himoya_app/features/home/ui/tour/home_tour.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/active_orders_section.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_ai_input.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_banner_carousel.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_services_grid.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/legal_areas_row.dart';

/// Mijozning bosh sahifasi (2026-11-14 mobil dizayn): sarlavha, bannerlar
/// (2026-11-15, "Tezkor advokat" kartasi o'rnida — u yon menyuda), AI'ga
/// savol (toza, ixcham maydon), "Xizmatlar" (3 ustunli kartalar), huquqiy
/// yo'nalishlar (gorizontal) va jarayondagi ishlar. Bo'limlar ketma-ket
/// yumshoq paydo bo'ladi.
///
/// Rol siyosati: bu sahifadagi bo'limlar mijozning yopilishi mumkin bo'lgan
/// sahifalariga (`client_works`, `problem_analysis`, `academy`) tegishli
/// emas — ishlar `/clients/me/works` dan emas, `/marketplace/me/orders` dan.
///
/// Sahifa tabda doim tirik turadi: u yana ko'ringanda (tab qaytdi yoki
/// ustidagi ekran yopildi) jarayondagi ishlar qayta o'qiladi (web har
/// ochilishda o'qiydi).
///
/// Ilovaning har ochilishida bir marta (2026-11-17) — tanishtiruv: robotli oyna,
/// keyin AI maydoni, "Xizmatlar", "Avtoavariya (YTH)", "Tezkor navbatchi
/// advokat" va "Shoshilinch yordam" kartalariga ko'rsatkichlar (2026-11-21
/// tartibi; `runHomeTour`; `Prefs.homeTourDone` — xotiraga yozilmaydi, mijoz
/// oynaga javob berganda belgilanadi); ustida boshqa oyna,
/// klaviatura yoki yozilayotgan maydon bo'lsa — keyinroq; ekran o'quvchida — yo'q.

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Sahifa ekranda ko'rinadimi (tab faol va ustida boshqa ekran yo'q):
  /// tab almashganda va ustiga ekran ochilganda `TickerMode` o'zgaradi.
  ValueListenable<TickerModeData>? _shown;
  bool _wasShown = true;

  /// Tanishtiruv nishonlari: AI maydoni va "Xizmatlar" bo'limining to'rt
  /// kartasi — "Xizmatlar", "Avtoavariya (YTH)", "Tezkor navbatchi advokat",
  /// "Shoshilinch yordam" (har biri kartaning o'zi, 2026-11-21).
  final _aiKey = GlobalKey(debugLabel: 'home-tour-ai');
  final _servicesKey = GlobalKey(debugLabel: 'home-tour-services');
  final _trafficKey = GlobalKey(debugLabel: 'home-tour-traffic');
  final _urgentKey = GlobalKey(debugLabel: 'home-tour-urgent');
  final _sosKey = GlobalKey(debugLabel: 'home-tour-sos');
  Timer? _tourTimer;
  bool _touring = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _planTour());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listenShown();
  }

  @override
  void activate() {
    super.activate();
    _listenShown();
  }

  @override
  void dispose() {
    _tourTimer?.cancel();
    _shown?.removeListener(_onShownChanged);
    super.dispose();
  }

  /// Tanishtiruv — sahifa ko'ringach (bo'limlar paydo bo'lib bo'lgach).
  void _planTour({Duration delay = const Duration(milliseconds: 1200)}) {
    if (_touring || !mounted) return;
    if (!ref.read(homeTourEnabledProvider) || ref.read(prefsProvider).homeTourDone) return;
    _tourTimer?.cancel();
    _tourTimer = Timer(delay, _startTour);
  }

  Future<void> _startTour() async {
    if (!mounted || _touring) return;
    final prefs = ref.read(prefsProvider);
    if (prefs.homeTourDone) return;
    // Sahifa boshqa tab ortida — u yana ko'ringanda (`_onShownChanged`).
    if (!(_shown?.value.enabled ?? true)) return;
    // Ekran o'quvchida tanishtiruv (xira qatlam, strelkalar) foyda bermaydi:
    // ko'rsatilmaydi, lekin qayta taklif ham qilinmaydi.
    if (context.getInheritedWidgetOfExactType<MediaQuery>()?.data.accessibleNavigation ?? false) {
      await prefs.setHomeTourDone();
      return;
    }
    // Ustida oyna/sahifa, klaviatura yoki matn maydonida yozilmoqda — biroz keyin yana urinish.
    if (Navigator.of(context, rootNavigator: true).canPop() || _typing) {
      _planTour(delay: const Duration(seconds: 3));
      return;
    }
    // Tanishtiruv davomida sahifa bosilmaydi va surilmaydi (`build` — IgnorePointer): ko'rsatkichlar orasidagi
    // lahzada (eskisi so'nib, sahifa keyingi nishonga surilayotganda) tez bosish yoki surish kartani ochib yoki
    // sahifani siljitib yubormasin — teshik kartadan chetga chiqardi.
    setState(() => _touring = true);
    // Bir marta: mijoz oynaga javob berishi bilan belgilanadi (ilova o'chib
    // qolsa ham qaytmaydi). Oyna javobsiz olib tashlansa (rozilik darvozasi,
    // chiqish) — ko'rilmagan: keyinroq yana taklif qilinadi.
    var seen = true;
    try {
      seen = await runHomeTour(
        context,
        ai: _aiKey,
        services: _servicesKey,
        traffic: _trafficKey,
        urgent: _urgentKey,
        sos: _sosKey,
        onAnswer: prefs.setHomeTourDone,
      );
    } finally {
      if (mounted) {
        setState(() => _touring = false);
      } else {
        _touring = false;
      }
    }
    if (!seen && mounted) _planTour(delay: const Duration(seconds: 3));
  }

  /// Klaviatura ochiq yoki matn maydoni fokusda. Qobiq `Scaffold` i klaviaturani
  /// sahifaning `MediaQuery` sidan olib tashlaydi (u yerda doim 0) — shuning
  /// uchun ekranning o'zidan (`View`) o'qiladi.
  bool get _typing {
    if (View.of(context).viewInsets.bottom > 0) return true;
    final focus = FocusManager.instance.primaryFocus?.context;
    return focus != null &&
        (focus.widget is EditableText || focus.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  void _listenShown() {
    final next = TickerMode.getValuesNotifier(context);
    if (identical(next, _shown)) return;
    _shown?.removeListener(_onShownChanged);
    _shown = next..addListener(_onShownChanged);
    _wasShown = next.value.enabled;
  }

  void _onShownChanged() {
    final shown = _shown?.value.enabled ?? true;
    final back = shown && !_wasShown;
    _wasShown = shown;
    if (!back) return;
    _planTour();
    // Bildirish qurish paytida keladi: yangilash kadrdan keyin.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(homeActiveOrdersProvider);
    });
  }

  Future<void> _refresh() async {
    await Future.wait<Object?>([
      ref.refresh(homeActiveOrdersProvider.future).then<Object?>((v) => v, onError: (_) => null),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    // Bo'limlar ketma-ket yumshoq paydo bo'ladi (har biri 40 ms keyin).
    Widget item(int i, Widget child, {bool bleed = false}) => FadeSlideIn(
      delay: Duration(milliseconds: 40 * i),
      child: bleed ? child : Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child),
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator.adaptive(
          onRefresh: _refresh,
          // Tanishtiruv paytida bosilmaydi (dasturiy surish ishlaydi): ko'rsatkichlar orasida ham sahifa harakatsiz.
          child: IgnorePointer(
            ignoring: _touring,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // iOS'da kontent shisha menyu ostidan o'tadi: oxiri uning ustida tugaydi.
              padding: EdgeInsets.only(top: 8, bottom: 28 + MediaQuery.paddingOf(context).bottom),
              children: [
                // Hamma rol uchun bir xil sarlavha: burger, ism va ID, yordam, bildirishnomalar.
                item(0, const HomeTopBar()),
                // Advokat hujjat so'rasa — sarlavha ostida bitta karta (2026-11-21); bo'lmasa joy olmaydi.
                item(0, const DocRequestsAttentionCard(padding: EdgeInsets.only(top: 14))),
                const SizedBox(height: 18),
                // Bannerlar ekran chetigacha: qo'shnilari ikki yondan ko'rinib turadi.
                item(1, const HomeBannerCarousel(), bleed: true),
                const SizedBox(height: 14),
                // AI'ga savol: toza, ixcham maydon (foydalanuvchi namunasi, 2026-11-15).
                item(2, KeyedSubtree(key: _aiKey, child: const HomeAiInput())),
                const SizedBox(height: 18),
                // "Xizmatlar" to'ri va yo'nalishlar qatori — og'ir, lekin tinch: bir marta quriladi,
                // surib qaytilganda qayta qurilmaydi (2026-11-21, iPhone 11 Pro'dagi qotish).
                KeepAliveSection(
                  child: item(
                    3,
                    HomeServicesGrid(
                      servicesKey: _servicesKey,
                      trafficKey: _trafficKey,
                      urgentKey: _urgentKey,
                      sosKey: _sosKey,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                KeepAliveSection(child: item(4, const LegalAreasRow(), bleed: true)),
                const SizedBox(height: 22),
                item(5, const ActiveOrdersSection()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
