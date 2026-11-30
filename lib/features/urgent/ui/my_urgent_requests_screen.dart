import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_request_detail_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_active_footer.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_compact_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_filter_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_skeleton.dart';

/// "Mening so'rovlarim" (`GET /urgent-advokat/requests/me`; sahifalanmaydi,
/// `urgent_advokat.*` hodisalarida ro'yxat o'zi yangilanadi).
///
/// 2026-11-21, v3 (egasi tasdiqlagan `build/previews/urgent_v3/list*.png` —
/// mijoz Buyurtmalarining o'zi):
/// - tepada uchta kapsula: hammasi / faol / yakunlangan (bekor qilingan va
///   muddati o'tganlar bilan), sonlari bilan; standart — "Hammasi";
/// - faol so'rov — ish kartasi ([UrgentCaseCard]: ISH raqami, navbatchi
///   advokat, xizmat nomi, 4 qadam) va BITTA pastki joy ([UrgentActiveFooter] —
///   Tezkor advokat bosh sahifasidagi faol so'rov bilan bir xil): "Uchrashuvga
///   kirish" (shu yerdan qo'ng'iroqqa), egasi tasdiqlagan jonli lupa va kutish
///   vaqti ("Advokat qidirilmoqda 03:06"), belgilangan uchrashuv vaqti va
///   qancha qolgani ("22 soat") yoki "Chatni ochish";
/// - yakunlangan, bekor qilingan va muddati o'tgan — ixcham karta
///   ([UrgentCompactCard]); baholash oynasi ochiq bo'lsa — "Baholash · 11:23
///   qoldi" (so'rov sahifasini baholash paneliga surilgan holda ochadi);
/// - tartib ([ordered]): jonli qo'ng'iroq → baholash oynasi → faol → yopilgan;
///   har guruh ichida backend tartibi;
/// - yuklanayotganda — skelet, xato — "Qayta urinish", pastga tortib yangilash.
class MyUrgentRequestsScreen extends ConsumerStatefulWidget {
  const MyUrgentRequestsScreen({super.key});

  /// Ro'yxat tartibi: jonli qo'ng'iroq (kirish mumkin) → baholash oynasi
  /// ochiq ([me] — joriy foydalanuvchi; yozuvning mijozi bo'lsa) → boshqa
  /// faol so'rovlar → yopilganlar. Har guruh ichida kelgan tartib saqlanadi.
  static List<UrgentRequest> ordered(Iterable<UrgentRequest> items, {required DateTime now, String me = ''}) {
    int rank(UrgentRequest r) {
      if (r.canJoinMeeting) return 0;
      if (UrgentCompactCard.rateOpenAt(r, now, canRate: canRateFor(r, me))) return 1;
      return r.stage == UrgentStage.active ? 2 : 3;
    }

    final ranked = [for (final (i, r) in items.indexed) (i, rank(r), r)]
      ..sort((a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
    return [for (final (_, _, r) in ranked) r];
  }

  /// Baholash shu foydalanuvchiniki: yozuvning mijozi ([me]) yoki mijoz
  /// noma'lum (baholash kartasidagi qoida).
  static bool canRateFor(UrgentRequest r, String me) => r.clientUserId.isEmpty || r.clientUserId == me;

  @override
  ConsumerState<MyUrgentRequestsScreen> createState() => _MyUrgentRequestsScreenState();
}

class _MyUrgentRequestsScreenState extends ConsumerState<MyUrgentRequestsScreen> {
  UrgentFilter _filter = UrgentFilter.all;

  Future<void> _refresh() async {
    try {
      await ref.read(myUrgentRequestsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(myUrgentRequestsProvider);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        // Katta matnda "…" bilan kesilmaydi — bir qatorga sig'guncha kichrayadi.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.urgentMine, maxLines: 1)),
        actions: const [HelpAction(), SizedBox(width: 4)],
      ),
      body: AsyncView<List<UrgentRequest>>(
        value: value,
        onRetry: () => ref.invalidate(myUrgentRequestsProvider),
        loading: const UrgentSkeleton(kind: UrgentSkeletonKind.list),
        isEmpty: (all) => all.isEmpty,
        empty: _NoRequests(onRefresh: _refresh),
        data: (all) => _list(context, all),
      ),
    );
  }

  Widget _list(BuildContext context, List<UrgentRequest> all) {
    final l = AppLocalizations.of(context);
    final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final shown = MyUrgentRequestsScreen.ordered(all.where(_filter.matches), now: UrgentCaseCard.now(), me: me);
    final counts = {for (final f in UrgentFilter.values) f: all.where(f.matches).length};
    final bottom = MediaQuery.paddingOf(context).bottom;
    final Widget body = shown.isEmpty
        ? ListView(
            key: ValueKey(_filter),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 24, 16, 24 + bottom),
            children: [EmptyView(icon: AppIcons.duoEmpty, message: l.urgentListEmptyTab)],
          )
        : ListView.builder(
            key: ValueKey(_filter),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final r = shown[i];
              final open = r.id.isEmpty ? null : () => context.push(Routes.urgentRequest(r.id));
              final tile = Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: r.stage == UrgentStage.active
                    // Bosh sahifadagi faol so'rov bilan bir xil pastki joy.
                    ? UrgentCaseCard(key: ValueKey(r.id), request: r, onTap: open, footer: UrgentActiveFooter.of(r))
                    : UrgentCompactCard(
                        key: ValueKey(r.id),
                        request: r,
                        canRate: MyUrgentRequestsScreen.canRateFor(r, me),
                        onTap: open,
                        // To'g'ridan-to'g'ri baholash paneliga (Buyurtmalardagi `orderRate` kabi).
                        onRate: r.id.isEmpty ? null : () => context.push(UrgentRequestDetailScreen.rateRoute(r.id)),
                      ),
              );
              // Faqat birinchi ekrandagilar ketma-ket chiqadi.
              return i < 6
                  ? FadeSlideIn(
                      delay: Duration(milliseconds: 40 * i),
                      child: tile,
                    )
                  : tile;
            },
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: UrgentFilterBar(value: _filter, counts: counts, onChanged: (f) => setState(() => _filter = f)),
        ),
        Expanded(
          child: RefreshIndicator.adaptive(
            onRefresh: _refresh,
            child: AnimatedSwitcher(
              duration: motionDurationOf(context, const Duration(milliseconds: 220)),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: body,
            ),
          ),
        ),
      ],
    );
  }
}

/// Hali birorta so'rov yo'q: jonli "bo'sh" belgi va izoh. Pastga tortib
/// yangilash shu holatda ham ishlaydi.
class _NoRequests extends StatelessWidget {
  const _NoRequests({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0.0, c.maxHeight - bottom)),
            child: EmptyView(icon: AppIcons.duoEmpty, title: l.urgentMineEmpty, message: l.urgentMineEmptyText),
          ),
        ),
      ),
    );
  }
}
