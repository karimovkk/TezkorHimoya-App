import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/config_sync.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/managed_services_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/rules_gate_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_status_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/accepting_orders_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_style.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/category_names.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/managed_service_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/rules_gate_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/rules_review_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_error_text.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_rules_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_search_field.dart';

/// Tasdiqlangan sotuvchining xizmatlari — "Xizmatlarim" tabi (2026-11-21,
/// mijoz uslubida; statistik plitkalar yo'q). Faqat ro'yxat va holat:
///
/// - tepada butun hisob uchun "Buyurtma qabul qilish" kaliti
///   ([AcceptingOrdersCard], faqat o'zimnikida), umumiy qoidalar qatori
///   ([RulesGateRow]: "N ta qoida qabul qilinmagan · Ko'rib chiqish") va profil
///   tasdiqlanmagan bo'lsa — bitta eslatma va "Tasdiqdan o'tish";
/// - qidiruv va holat filtri (Hammasi · Faol · Pauzada · Nofaol, kirishda
///   «Hammasi»);
/// - guruhlar: "Mijozlarga ko'rinmaydi" (aniq sabab va bitta tuzatish:
///   "Qoidalarni ko'rish va qabul qilish", "Yordamga yozish"; sozlamalari
///   yakunlanmagan xizmatda — faqat izoh) → "Mijozlarga ko'rinadi" → "Pauzada";
/// - qator bosilsa — pastki oyna ([ManagedServiceTile]): holat tanlagichi
///   Faol · Pauzada · Nofaol, sabab, qoidalar va qizil "O'chirish".
///
/// Xizmatni yoqish qoidalar sababli rad etilsa — qoidalar oynasi ochiladi;
/// hammasi qabul qilinsa, yoqish o'zi qayta urinadi (bir marta). Darvoza yopiq
/// bo'lsa xizmatni yoqishdan OLDIN shu xizmat qoidalari ochiladi (to'sqinlik
/// qilayotganlari birinchi). Qoida qabul qilinsa, ro'yxat qayta o'qiladi.
/// Server 403 + `account_status` (hisob hali tasdiqlanmagan) qaytarsa —
/// [fallback].
///
/// [scope] — tashkilot egasi rejimi (a'zoning xizmatlari): darvoza yo'q;
/// qoidalarni a'zo o'zi qabul qiladi (izoh chiqadi).
///
/// Ochiq karta holati o'zgarsa ham o'z joyida qoladi (barmoq ostidan
/// qochmaydi); hamma karta yopilgach ro'yxat guruhlarga qayta taqsimlanadi —
/// mazmun silliq almashadi ([FilterSwitcher]).
class ManagedServicesView extends ConsumerStatefulWidget {
  const ManagedServicesView({super.key, required this.fallback, this.scope = ServiceScope.me});

  final Widget fallback;
  final ServiceScope scope;

  @override
  ConsumerState<ManagedServicesView> createState() => _ManagedServicesViewState();
}

class _ManagedServicesViewState extends ConsumerState<ManagedServicesView> {
  /// Amal bajarilayotgan xizmatlar.
  final _busy = <String>{};

  /// Ochiq karta (bir vaqtda bitta; null — hammasi yopiq).
  String? _openId;

  /// Ochilgan kartalar ochilgan paytdagi guruhida turadi (holati o'zgarsa
  /// ham): hamma karta yopilgach bo'shatiladi — ro'yxat qayta taqsimlanadi.
  final _pins = <String, ServiceGroup>{};

  /// Sahifa birinchi marta chizildi: kartalar navbat bilan faqat shunda chiqadi.
  bool _entered = false;

  void _toggle(String id, ServiceGroup shown) => setState(() {
    if (_openId == id) {
      _openId = null;
    } else {
      _openId = id;
      _pins.putIfAbsent(id, () => shown);
    }
  });

  /// Karta yopilib bo'ldi: boshqa karta ochiq bo'lmasa — joylar bo'shatiladi.
  void _closed() {
    if (!mounted || _openId != null || _pins.isEmpty) return;
    setState(_pins.clear);
  }

  /// Qidiruv (2026-11-25, egasi: "filter va search input qo'shish kerak" — doim).
  final _search = TextEditingController();

  /// Holat filtri: null — «Hammasi» (kirishda doim shu).
  String? _status;

  bool get _owner => !widget.scope.isMe;

  AsyncNotifierProvider<ManagedServicesController, ManagedServices> get _provider => servicesProviderFor(widget.scope);

  ManagedServicesController get _notifier => ref.read(_provider.notifier);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _nameOf(ManagedService item) => catalogServiceName(AppLocalizations.of(context), item.service);

  void _setBusy(String id, bool on) {
    if (!mounted) return;
    setState(() => on ? _busy.add(id) : _busy.remove(id));
  }

  Future<void> _refresh() async {
    if (!_owner) unawaited(ref.read(rulesGateProvider.notifier).refresh());
    try {
      ref.invalidate(_provider);
      await ref.read(_provider.future);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  // ── Holat ───────────────────────────────────────────────────────────────

  /// Holatni o'zgartiradi (zanjir — `ManagedServicesController.setStatus`).
  /// Yoqish qoidalar sababli rad etilsa — qoidalar oynasi ([afterRules] —
  /// qoidalardan keyingi qayta urinish: oyna ikkinchi marta ochilmaydi).
  /// Butun zanjir (oyna, forma) tugagach yakunlanadi — kartadagi tanlagich
  /// shungacha tanlangan holatni ko'rsatadi, keyin serverdagisini.
  Future<void> _setStatus(String id, String name, String status, {bool afterRules = false}) async {
    final l = AppLocalizations.of(context);
    final notifier = _notifier;
    // Darvoza yopiq (qabul qilinmagan qoida bor) — yoqishdan oldin shu xizmat
    // qoidalari ochiladi, to'sqinlik qilayotganlari birinchi (web
    // `changeStatus`: `gate.closed` → `openRulesDrawer`).
    if (!_owner && !afterRules && status == ServiceStatuses.active) {
      final gate = ref.read(rulesGateProvider).value;
      if (gate != null && gate.closed) {
        final item = ref.read(_provider).value?.items.where((x) => x.id == id).firstOrNull;
        await _openRules(
          id,
          name,
          focus: gate.focusFor(serviceId: id, categoryId: item?.service.categoryId ?? ''),
          activate: true,
        );
        return;
      }
    }
    _setBusy(id, true);
    ConfigSync? sync;
    Object? error;
    try {
      sync = await notifier.setStatus(id, status);
    } catch (e) {
      error = e;
    }
    _setBusy(id, false);
    if (!mounted) return;
    final activating = status == ServiceStatuses.active;
    if (error != null) {
      final se = ServiceError.of(error);
      if (se.kind == ServiceErrorKind.rulesRequired && _owner) {
        // Egasi a'zo nomidan qoidalarni qabul qila olmaydi.
        showSnack(context, l.sellerServicesCfgOwnerRulesNote);
        return;
      }
      if (se.kind == ServiceErrorKind.rulesRequired && activating && !afterRules) {
        await _openRules(id, name, focus: se.missingRuleIds, activate: true);
        return;
      }
      showSnack(context, serviceErrorText(context, se));
      if (se.kind == ServiceErrorKind.notFound) ref.invalidate(_provider);
      return;
    }
    switch (sync!.status) {
      case ConfigSyncStatus.ok:
        showSnack(context, switch (status) {
          ServiceStatuses.active => l.sellerCabinetStatusSavedActive,
          ServiceStatuses.paused => l.sellerCabinetStatusSavedPaused,
          _ => l.sellerCabinetStatusSavedInactive,
        });
      case ConfigSyncStatus.rulesRequired:
        if (afterRules) {
          showSnack(context, l.sellerServicesV3ErrRules);
        } else {
          await _openRules(id, name, activate: true);
        }
      case ConfigSyncStatus.failed:
        // Holat saqlandi, lekin xizmat hali mijozlarga ko'rinib turishi mumkin.
        showSnack(context, l.sellerServicesV3ConfigOffFailed);
    }
  }

  // ── Qoidalar ────────────────────────────────────────────────────────────

  /// Qoidalar oynasi. [activate] — yoqish uchun ochilgan: hammasi qabul
  /// qilinsa yoqish qayta urinadi, hech narsa qabul qilinmasa — [notActivated]
  /// (yoki "Avval qoidalarni qabul qiling"). Qabuldan keyin ro'yxat qayta o'qiladi.
  Future<void> _openRules(
    String id,
    String name, {
    List<String> focus = const [],
    bool activate = false,
    String? notActivated,
  }) async {
    final notifier = _notifier;
    final outcome = await showServiceRulesSheet(context, serviceId: id, serviceName: name, focusIds: focus);
    if (!mounted) return;
    if (activate && outcome == RulesOutcome.done) {
      await _setStatus(id, name, ServiceStatuses.active, afterRules: true);
    } else if (activate) {
      showSnack(context, notActivated ?? AppLocalizations.of(context).sellerServicesV3ErrRules);
    } else if (outcome == RulesOutcome.done) {
      showSnack(context, AppLocalizations.of(context).sellerServicesV3RulesDone);
    }
    if (outcome != RulesOutcome.none) {
      unawaited(notifier.rulesAccepted());
      unawaited(ref.read(rulesGateProvider.notifier).refresh());
    }
  }

  /// Umumiy darvoza oynasi (tepadagi qatordan): qabul qilingan bo'lsa —
  /// ro'yxat qayta o'qiladi (backend avval faol bo'lgan xizmatlarni tiklaydi).
  Future<void> _reviewRules() async {
    final notifier = _notifier;
    final accepted = await showRulesReviewSheet(context);
    if (!mounted || !accepted) return;
    unawaited(notifier.rulesAccepted());
  }

  // ── Tuzatish, yopiq "Faol" va o'chirish ─────────────────────────────────

  void _fix(ServiceRow row, ServiceFix fix) {
    final item = row.item;
    switch (fix) {
      // Qoidalarni ko'rish: qabuldan keyin backend avval faol bo'lgan xizmatni
      // o'zi tiklaydi — sotuvchi pauzaga qo'ygan xizmat o'zicha yoqilmaydi.
      case ServiceFix.rules:
        if (_owner) {
          showSnack(context, AppLocalizations.of(context).sellerServicesCfgOwnerRulesNote);
        } else {
          unawaited(_openRules(item.id, _nameOf(item)));
        }
      case ServiceFix.activate:
        unawaited(_setStatus(item.id, _nameOf(item), ServiceStatuses.active));
      case ServiceFix.support:
        openRoute(context, Routes.support);
    }
  }

  /// Yopiq "Faol" bosildi: yo'li ochiladi — qoidalar (hammasi qabul qilinsa,
  /// yoqish o'zi qayta urinadi).
  Future<void> _unlock(ServiceRow row, StatusLock lock) async {
    final item = row.item;
    switch (lock) {
      case StatusLock.rules:
        final gate = ref.read(rulesGateProvider).value;
        await _openRules(
          item.id,
          _nameOf(item),
          focus: gate == null ? const [] : gate.focusFor(serviceId: item.id, categoryId: item.service.categoryId),
          activate: true,
        );
      case StatusLock.ownerRules || StatusLock.setup || StatusLock.catalog:
        break;
    }
  }

  /// O'chirish — avval pastki oynada so'raladi (qizil, ilova uslubi).
  Future<void> _remove(ManagedService item) async {
    final l = AppLocalizations.of(context);
    final name = _nameOf(item);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.delete,
            title: l.sellerCabinetRemoveTitle,
            lead: l.sellerCabinetRemoveText(name),
            danger: true,
            confirmLabel: l.commonDelete,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    final notifier = _notifier;
    _setBusy(item.id, true);
    try {
      await notifier.remove(item.id);
      if (mounted) {
        setState(() {
          if (_openId == item.id) _openId = null;
          _pins.remove(item.id);
        });
      }
      if (mounted) showSnack(context, l.sellerCabinetServiceRemoved);
    } catch (e) {
      if (!mounted) return;
      final se = ServiceError.of(e);
      showSnack(context, serviceErrorText(context, se));
      if (se.kind == ServiceErrorKind.notFound) ref.invalidate(_provider);
    } finally {
      _setBusy(item.id, false);
    }
  }

  // ── Ko'rinish ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_provider);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return async.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      // Yangilash xatosi — ro'yxat joyida qoladi, xato qisqa xabarda.
      skipError: true,
      loading: () => const ServicesListSkeleton(),
      error: (e, _) => ServiceError.of(e).kind == ServiceErrorKind.pendingAccount
          ? widget.fallback
          : Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: ErrorView(error: e, onRetry: () => ref.invalidate(_provider)),
            ),
      data: (data) => data.items.isEmpty ? _empty(context, data) : _list(context, data),
    );
  }

  Widget _empty(BuildContext context, ManagedServices data) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (c.maxHeight - bottom).clamp(0, double.infinity)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!data.profile.verified)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _VerifyNote(onVerify: _owner ? null : _verify),
                  ),
                EmptyView(
                  icon: AppIcons.store,
                  title: l.sellerServicesV3EmptyTitle,
                  message: _owner ? null : l.sellerServicesV3EmptyText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _verify() => openRoute(context, Routes.onboarding);

  Widget _list(BuildContext context, ManagedServices data) {
    final l = AppLocalizations.of(context);
    final o = ServicesOverview.of(data);
    var order = 0;
    final stagger = !_entered;
    if (stagger) WidgetsBinding.instance.addPostFrameCallback((_) => _entered = true);
    final query = _search.text;
    // Holat filtri — xizmatning o'z holati (Faol · Pauzada · Nofaol); sonlar qidiruvsiz, hamma xizmatdan.
    final counts = {for (final st in ServiceStatuses.all) st: data.items.where((x) => x.status == st).length};
    final status = _status;
    // Ko'rsatiladigan guruhlar (backend tartibi saqlanadi): ochilgan karta
    // ochilgan paytdagi guruhida turadi.
    final shown = {for (final g in ServiceGroup.values) g: <ServiceRow>[]};
    for (final item in data.items) {
      final row = ServicesOverview.rowOf(data, item);
      shown[_pins[item.id] ?? row.group]!.add(row);
    }
    List<ServiceRow> filtered(ServiceGroup g) =>
        filterRows(shown[g]!, query, _nameOf).where((r) => status == null || r.item.status == status).toList();
    final hidden = filtered(ServiceGroup.hidden);
    final visible = filtered(ServiceGroup.visible);
    final paused = filtered(ServiceGroup.paused);
    final nothing = hidden.isEmpty && visible.isEmpty && paused.isEmpty;
    // Umumiy qoidalar qatori ko'rinadimi (RulesGateRow bilan bir shart);
    // egasi rejimida darvoza yo'q — o'qilmaydi ham.
    final gateClosed = !_owner && ref.watch(rulesGateProvider.select((g) => g.value?.closed ?? false));
    // Guruhlar tarkibi o'zgarsa (qidiruv, karta yangi guruhga o'tdi) — mazmun silliq almashadi.
    final layout = [
      for (final rows in [hidden, visible, paused]) rows.map((r) => r.item.id).join(','),
    ].join('|');
    // Hech narsa topilmadi: qidiruvda — "topilmadi", filtrda — shu holatdagi xizmat yo'q.
    final emptyText = query.trim().isNotEmpty ? l.sellerServicesV3SearchEmpty : l.sellerServicesV3FilterEmpty;
    List<Widget> group(ServiceGroup kind, String title, List<ServiceRow> rows) => [
      if (rows.isNotEmpty) ...[
        // Guruh sarlavhasi yo'q (2026-11-24, egasi: "toza, tushunarli, sodda") — guruhlar orasida bo'sh joy;
        // 2026-11-28: guruh — bitta karta, xizmatlar ixcham qatorlar.
        const SizedBox(height: 12),
        for (final (i, row) in rows.indexed) ...[
          FadeSlideIn(
            key: ValueKey('svc-${row.item.id}'),
            delay: stagger ? staggerOf(order++) : Duration.zero,
            child: ManagedServiceTile(
              row: row,
              first: i == 0,
              last: i == rows.length - 1,
              expanded: _openId == row.item.id,
              onToggle: () => _toggle(row.item.id, kind),
              onClosed: _closed,
              busy: _busy.contains(row.item.id),
              owner: _owner,
              // Tepadagi qoidalar qatori ko'rinsa — kartadagi qoida tugmasi och.
              quietRules: gateClosed,
              gateClosed: gateClosed,
              onRules: _owner ? null : () => _openRules(row.item.id, _nameOf(row.item)),
              onRemove: () => _remove(row.item),
              onStatus: (status) => _setStatus(row.item.id, _nameOf(row.item), status),
              onFix: (fix) => _fix(row, fix),
              onUnlock: (lock) => _unlock(row, lock),
            ),
          ),
        ],
      ],
    ];
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // iOS'da kontent shisha menyu ostidan o'tadi: oxiri uning ustida tugaydi.
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          // 2026-11-27 (egasi: "soddaroq, tushunarliroq"): avval butun hisobga tegishli kartalar — buyurtma
          // qabul qilish, qoidalar, tasdiq; keyin qidiruv va filtr — to'g'ridan-to'g'ri o'zi filtrlaydigan
          // ro'yxat ustida (avval filtr bilan ro'yxat orasida ikki karta turardi).
          if (!_owner) const AcceptingOrdersCard(padding: EdgeInsets.only(bottom: 12)),
          if (!_owner) RulesGateRow(onReview: _reviewRules, padding: const EdgeInsets.only(bottom: 12)),
          if (!o.profileVerified) ...[_VerifyNote(onVerify: _owner ? null : _verify), const SizedBox(height: 12)],
          FadeSlideIn(
            child: _SearchField(controller: _search, onChanged: () => setState(() {})),
          ),
          const SizedBox(height: 10),
          FadeSlideIn(
            child: CapsuleFilterBar<String?>(
              key: const ValueKey('svc-filter'),
              value: status,
              semanticLabel: l.sellerServicesV3Title,
              onChanged: (v) => setState(() => _status = v),
              items: [
                CapsuleFilter<String?>(value: null, label: l.commonAll, count: o.total),
                for (final st in ServiceStatuses.all)
                  CapsuleFilter<String?>(value: st, label: serviceStatusLabel(l, st), count: counts[st]),
              ],
            ),
          ),
          FilterSwitcher(
            filterKey: '$layout#$status',
            child: nothing
                ? Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: EmptyView(icon: AppIcons.duoSearch, message: emptyText),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...group(ServiceGroup.hidden, l.sellerServicesV3GroupHidden, hidden),
                      ...group(ServiceGroup.visible, l.sellerServicesV3GroupVisible, visible),
                      ...group(ServiceGroup.paused, l.sellerServicesV3GroupPaused, paused),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Xizmatlar ichidan qidiruv (8 tadan ko'p xizmatda): yo'riqnoma maydonga
/// to'liq sig'adigan eng uzuni ("Xizmatlarim ichidan qidirish" → "Qidirish"),
/// "…" bilan kesilmaydi; yozilganda — tozalash tugmasi (48 pt).
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Buyurtmalar tabidagi qidiruv bilan bir xil maydon (2026-11-27, A7: avval biri soyali, biri chegarali edi).
    return KeyedSubtree(
      key: const ValueKey('svc-search'),
      child: WorkSearchBar(
        controller: controller,
        hints: '${l.sellerServicesCfgSearchHint}\n${l.commonSearch}',
        onChanged: (_) => onChanged(),
      ),
    );
  }
}

/// Profil tasdiqlanmagan: bitta eslatma (ko'k holat qatori) va "Tasdiqdan
/// o'tish" ([onVerify] null — egasi rejimi: faqat eslatma).
class _VerifyNote extends StatelessWidget {
  const _VerifyNote({required this.onVerify});

  final VoidCallback? onVerify;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StateBar(icon: AppIcons.hourglass, title: l.sellerServicesV3VerifyTitle, text: l.sellerServicesV3VerifyText),
          if (onVerify != null) ...[
            const SizedBox(height: 10),
            InlineAction(
              label: l.sellerServicesV3VerifyAction,
              icon: AppIcons.shieldCheck,
              expand: true,
              onPressed: onVerify,
            ),
          ],
        ],
      ),
    );
  }
}

/// Yuklanish: holat qatori, guruh sarlavhasi va uchta xizmat kartasi shaklida.
class ServicesListSkeleton extends StatelessWidget {
  const ServicesListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      const Skeleton(width: 240),
      const SizedBox(height: 26),
      const Skeleton(width: 170, height: 18),
      for (var i = 0; i < 3; i++) ...[
        const SizedBox(height: 12),
        const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 44, height: 36, radius: 10),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Skeleton(width: 190, height: 16), SizedBox(height: 10), Skeleton(width: 110)],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Skeleton(height: 56, radius: 14),
            ],
          ),
        ),
      ],
    ],
  );
}
