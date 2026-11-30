import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_cards.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_catalog_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_connect_capsule.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_head.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_terms_capsule.dart';

/// Navbatchi advokat xizmati haqida ma'lumot (`/c/urgent/new?kind=`):
/// "Tezkor navbatchi advokat" sahifasidagi va Xizmatlar tabidagi navbatchi
/// advokat kartasidan ochiladi. Sahifa hech narsa yubormaydi.
///
/// Tepadan pastga:
/// 1. katta glif, qalin nom va bitta gap ([UrgentServiceHead]);
/// 2. ochiladigan "Xizmat shartlari" ([UrgentTermsCapsule] — katalogdan:
///    uchrashuv davomiyligi, aloqa turi, guruhda advokatlar soni);
/// 3. "Qanday bog'lanadi" ([UrgentConnectCapsule]).
///
/// Guruh kaliti (`second_opinion`) kelsa — guruhning katalogdagi birinchi
/// turi; noma'lum tur — "topilmadi" va xizmatlarga qaytish.
class UrgentFormScreen extends ConsumerStatefulWidget {
  const UrgentFormScreen({super.key, required this.serviceKind});

  final String serviceKind;

  @override
  ConsumerState<UrgentFormScreen> createState() => _UrgentFormScreenState();
}

class _UrgentFormScreenState extends ConsumerState<UrgentFormScreen> {
  final _headKey = GlobalKey();

  /// Sahifa boshi surilib ketgan — nom AppBar'da. Alohida bildirgich: chegaradan
  /// o'tilganda faqat nom qayta quriladi.
  final _titled = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _titled.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    final box = _headKey.currentContext?.findRenderObject();
    final h = box is RenderBox && box.hasSize ? box.size.height : 0.0;
    final titled = h > 0 && n.metrics.pixels > h;
    if (titled == _titled.value) return false;
    // Joylashuv paytida (surish o'lchami o'zgardi) — keyingi kadrda.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _titled.value = titled;
      });
    } else {
      _titled.value = titled;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final catalog = ref.watch(urgentCatalogProvider);
    final cat = catalog.value;
    final s = cat == null ? null : urgentServiceOf(cat, widget.serviceKind);

    final Widget body;
    if (cat != null && s != null) {
      body = _page(context, cat, s);
    } else if (cat != null) {
      body = EmptyView(
        icon: AppIcons.duoSearch,
        message: widget.serviceKind.isEmpty ? l.urgentMissPick : l.commonNotFound,
        action: OutlinedButton(
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.urgent),
          child: Text(l.urgentServicesTitle),
        ),
      );
    } else if (catalog.hasError) {
      body = ErrorView(error: catalog.error, onRetry: () => ref.invalidate(urgentCatalogProvider));
    } else {
      body = const _PageSkeleton();
    }

    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: ValueListenableBuilder<bool>(
          valueListenable: _titled,
          builder: (context, titled, _) => AnimatedSwitcher(
            duration: motionDurationOf(context, const Duration(milliseconds: 220)),
            // Kalitsiz o'tish: tez surib-qaytarilganda ikkita bo'sh nom bir vaqtda so'nib
            // turadi — standart (bola kaliti bilan) o'tish kalitlari takrorlanardi.
            transitionBuilder: _fade,
            child: titled && s != null
                ? _BarTitle(key: ValueKey('urgent-service-bar-${s.key}'), text: UrgentLabels.kind(l, s.key, s.title))
                : const SizedBox.shrink(),
          ),
        ),
      ),
      body: body,
    );
  }

  Widget _page(BuildContext context, UrgentCatalog cat, UrgentService s) {
    final l = AppLocalizations.of(context);
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + MediaQuery.paddingOf(context).bottom),
        child: FadeSlideIn(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KeyedSubtree(
                key: _headKey,
                child: UrgentServiceHead(
                  glyph: UrgentGlyphs.kind(s.key),
                  title: UrgentLabels.kind(l, s.key, s.title),
                  lead: _leadOf(l, s),
                ),
              ),
              const SizedBox(height: 22),
              UrgentTermsCapsule(key: ValueKey('urgent-terms-${s.key}'), service: s, catalog: cat),
              const SizedBox(height: 10),
              UrgentConnectCapsule(key: ValueKey('urgent-connect-${s.key}'), service: s, catalog: cat),
            ],
          ),
        ),
      ),
    );
  }

  /// Nom ostidagi bitta gap — xizmat nima beradi.
  String _leadOf(AppLocalizations l, UrgentService s) => switch (s.key) {
    UrgentKinds.express => l.urgentServiceLeadExpress,
    UrgentKinds.traffic => l.urgentServiceLeadTraffic,
    UrgentKinds.video => l.urgentServiceLeadVideo,
    UrgentKinds.chat => l.urgentServiceLeadChat,
    UrgentKinds.secondSingle => l.urgentServiceLeadSingle,
    UrgentKinds.secondGroup => l.urgentServiceLeadGroup,
    _ => l.urgentFormLead,
  };
}

/// AppBar'dagi nom (sahifa boshi surilib ketgach): kesilmaydi — sig'guncha
/// shrift kichrayadi (matn ×1,3 gacha). Ekran o'quvchiga takrorlanmaydi.
/// Sarlavha almashinuvi: [AnimatedSwitcher] ning standart so'nishi, lekin
/// kalitsiz — har yozuv o'z tartib raqami bilan kalitlanadi (bo'sh nomlar
/// bir vaqtda ikkita bo'lsa ham kalitlar takrorlanmaydi).
Widget _fade(Widget child, Animation<double> animation) => FadeTransition(opacity: animation, child: child);

class _BarTitle extends StatelessWidget {
  const _BarTitle({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: kToolbarHeight - 8),
        // AppBar nomni bir qatorda "…" bilan kesadi — bu yerda o'raladi.
        child: DefaultTextStyle.merge(
          softWrap: true,
          overflow: TextOverflow.clip,
          child: FitText(
            text,
            minScale: 0.5,
            fitHeight: true,
            style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700, height: 1.2),
          ),
        ),
      ),
    ),
  );
}

/// Yuklanish: sahifa shaklidagi skelet (bosh va ikki kapsula).
class _PageSkeleton extends StatelessWidget {
  const _PageSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
    children: const [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: 60, height: 48, radius: 12),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 200, height: 22),
                SizedBox(height: 10),
                Skeleton(height: 14),
                SizedBox(height: 6),
                Skeleton(width: 150, height: 14),
              ],
            ),
          ),
        ],
      ),
      SizedBox(height: 22),
      Skeleton(height: 64, radius: 20),
      SizedBox(height: 10),
      Skeleton(height: 64, radius: 20),
    ],
  );
}
