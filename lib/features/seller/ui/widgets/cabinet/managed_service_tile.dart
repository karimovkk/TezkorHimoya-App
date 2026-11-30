import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_status_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/category_names.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_chats_section.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_glyph.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_block.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_glyph.dart';

/// Holat yozuvining ohangi: ko'rinadi (ko'k), e'tibor kerak (to'q, ko'k
/// halqa), sokin (kulrang). Sariq/yashil yo'q.
enum ServiceTone { visible, attention, quiet }

/// "Xizmatlarim" kartasi (2026-11-23, egasi: "card dizaynini o'zgartir, card
/// ustiga bosganda xizmat holatini cardning tagini o'zida chiqarsin";
/// 2026-11-24: "holatlarni cardning o'ziga ham chiqarish kerak"):
///
/// - Yopiq: oq karta — chapda kategoriya belgisi (fonsiz, bir rangli), nom
///   (kesilmaydi), ostida holat — holat belgisi ([ServiceStatusGlyph]:
///   ko'rinadi — brend gradienti, e'tibor kerak — to'q, sokin — kulrang) va
///   nomi; o'ngda "›".
/// - Bosilsa — pastki oyna ([ServiceDetailsSheet]: holat tanlagichi Faol ·
///   Pauzada · Nofaol, bitta qator ma'no yoki sabab va bitta tuzatish,
///   qoidalar va o'chirish). Bir vaqtda bitta karta ochiq ([expanded] —
///   ro'yxat boshqaradi).
/// - Ochilish silliq (260 ms), "Harakatni kamaytirish"da — darhol; tinch
///   turganda kadr so'ralmaydi. Ochilgach karta ko'rinmay qolsa, ro'yxat
///   uni ko'rsatadigan qadar suriladi (boshi ekrandan chiqmaydi). Yopilish
///   tugagach — [onClosed] (ro'yxat kartani yangi guruhiga shundan keyin o'tkazadi).
/// - Ichki blok birinchi ochilganda quriladi va keyin daraxtda qoladi
///   (yopiq — joy olmaydi, chizilmaydi, ekran o'quvchiga yo'q).
class ManagedServiceTile extends StatefulWidget {
  const ManagedServiceTile({
    super.key,
    required this.row,
    required this.onStatus,
    this.expanded = false,
    this.onToggle,
    this.onClosed,
    this.onFix,
    this.onUnlock,
    this.onRules,
    this.onRemove,
    this.busy = false,
    this.owner = false,
    this.quietRules = false,
    this.gateClosed = false,
    this.first = true,
    this.last = true,
  });

  final ServiceRow row;

  /// Guruh kartasidagi o'rni (2026-11-28): burchaklar faqat chetlarda, qatorlar orasida ingichka chiziq.
  final bool first;
  final bool last;

  /// Holatni saqlaydi (tanlagichdan): `active` / `paused` / `inactive`.
  final Future<void> Function(String status) onStatus;

  /// Ichki holat bloki ochiq.
  final bool expanded;

  /// Karta bosildi (ochish yoki yopish).
  final VoidCallback? onToggle;

  /// Yopilish harakati tugadi.
  final VoidCallback? onClosed;

  /// Ko'rinmaslik sababining (yoki yopiq "Faol" ning) bitta tuzatishi.
  final ValueChanged<ServiceFix>? onFix;

  /// Yopiq "Faol" bosildi — yo'lini ochish (qoidalar oynasi).
  final ValueChanged<StatusLock>? onUnlock;

  /// Xizmat qoidalari oynasi (egasi rejimida — null).
  final VoidCallback? onRules;

  /// O'chirish (qizil oynada so'raladi).
  final VoidCallback? onRemove;

  /// Amal bajarilmoqda (tugmalar nofaol).
  final bool busy;

  /// Tashkilot egasi rejimi (qoidalarni a'zo o'zi qabul qiladi).
  final bool owner;

  /// Tepada umumiy qoidalar qatori turibdi — kartadagi qoida tugmasi och.
  final bool quietRules;

  /// Umumiy qoidalar darvozasi yopiq ("Faol" — qulf).
  final bool gateClosed;

  static const duration = Duration(milliseconds: 260);

  /// Tuzatish tugmasining nomi.
  static String fixLabel(AppLocalizations l, ServiceFix fix) => ServiceStatusBlock.fixLabel(l, fix);

  /// Kartaning boshidagi holat yozuvi va ohangi. Faqat profil tasdiqlanmagani
  /// sababli yashirin xizmatda — "Mijozlarga ko'rinmaydi" (sababini tepadagi
  /// bitta eslatma aytadi).
  static (String, ServiceTone) statusOf(AppLocalizations l, ServiceRow row) => switch (row.group) {
    ServiceGroup.visible => (l.sellerServicesV3GroupVisible, ServiceTone.visible),
    ServiceGroup.paused => (l.sellerServicesV3GroupPaused, ServiceTone.quiet),
    ServiceGroup.hidden => switch (row.reason) {
      HiddenReason.rulesPending => (l.sellerServicesV3StateRules, ServiceTone.attention),
      HiddenReason.setupPending => (l.sellerServicesV3SetupTitle, ServiceTone.quiet),
      HiddenReason.inactive || HiddenReason.paused => (l.sellerServicesV3InactiveTitle, ServiceTone.quiet),
      HiddenReason.catalogOff => (l.sellerServicesV3CatalogOffTitle, ServiceTone.quiet),
      HiddenReason.unverified => (l.sellerServicesV3GroupHidden, ServiceTone.quiet),
      HiddenReason.other || null => (l.sellerServicesV3OtherTitle, ServiceTone.attention),
    },
  };

  /// Ixcham qatordagi holat (2026-11-28): saqlangan holat nomi — "Faol" / "Pauzada" / "Nofaol" ("Mijozlarga
  /// ko'rinadi" yozilmaydi — egasi 2026-11-24 da olib tashlatgan); xizmat sababli yashirin bo'lsa — sababi
  /// ("Sozlamalar yakunlanmagan", "Qoidalar qabul qilinmagan", katalogda to'xtatilgan). Profil tasdiqlanmagani —
  /// tepadagi bitta eslatmada, qatorda takrorlanmaydi.
  static (String, ServiceTone) rowStateOf(AppLocalizations l, ServiceRow row) {
    final saved = serviceStatusLabel(l, row.item.status);
    return switch (row.group) {
      ServiceGroup.visible => (saved, ServiceTone.visible),
      ServiceGroup.paused => (saved, ServiceTone.quiet),
      ServiceGroup.hidden => switch (row.reason) {
        HiddenReason.rulesPending => (l.sellerServicesV3StateRules, ServiceTone.attention),
        HiddenReason.setupPending => (l.sellerServicesV3SetupTitle, ServiceTone.quiet),
        HiddenReason.catalogOff => (l.sellerServicesV3CatalogOffTitle, ServiceTone.quiet),
        HiddenReason.other => (l.sellerServicesV3OtherTitle, ServiceTone.attention),
        HiddenReason.inactive || HiddenReason.paused || HiddenReason.unverified || null => (saved, ServiceTone.quiet),
      },
    };
  }

  @override
  State<ManagedServiceTile> createState() => _ManagedServiceTileState();
}

class _ManagedServiceTileState extends State<ManagedServiceTile> {
  /// Oyna ochiq bo'lsa — undagi ma'lumot kartadagi bilan birga yangilanadi.
  late final _live = ValueNotifier<(ServiceRow, bool)>((widget.row, widget.busy));

  bool _sheetOpen = false;

  @override
  void didUpdateWidget(ManagedServiceTile old) {
    super.didUpdateWidget(old);
    // Qurish paytida emas — kadrdan keyin (oyna boshqa yo'lda, yopilayotganda ham tinglaydi).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _live.value = (widget.row, widget.busy);
    });
  }

  @override
  void dispose() {
    _live.dispose();
    super.dispose();
  }

  /// 2026-11-24 (egasi: "card ustiga bosganda pastdan modalka ochilsin"): tafsilotlar — pastki oynada.
  /// Oynadagi amal (qoidalar, o'chirish, tuzatish) avval oynani yopadi.
  Future<void> _openSheet() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    if (!widget.expanded) widget.onToggle?.call();
    VoidCallback? closeThen(BuildContext sheet, VoidCallback? f) => f == null
        ? null
        : () {
            Navigator.of(sheet).pop();
            f();
          };
    ValueChanged<T>? closeWith<T>(BuildContext sheet, ValueChanged<T>? f) => f == null
        ? null
        : (v) {
            Navigator.of(sheet).pop();
            f(v);
          };
    await showActionSheet<void>(
      context,
      builder: (sheet) => ValueListenableBuilder<(ServiceRow, bool)>(
        valueListenable: _live,
        builder: (sheet, v, _) => ServiceDetailsSheet(
          row: v.$1,
          busy: v.$2,
          owner: widget.owner,
          quietRules: widget.quietRules,
          gateClosed: widget.gateClosed,
          onStatus: widget.onStatus,
          onUnlock: closeWith(sheet, widget.onUnlock),
          onFix: closeWith(sheet, widget.onFix),
          onRules: closeThen(sheet, widget.onRules),
          onRemove: closeThen(sheet, widget.onRemove),
        ),
      ),
    );
    _sheetOpen = false;
    if (!mounted) return;
    if (widget.expanded) widget.onToggle?.call();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onClosed?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final row = widget.row;
    final item = row.item;
    final name = catalogServiceName(l, item.service);
    final (statusText, tone) = ManagedServiceTile.rowStateOf(l, row);
    final toneColor = switch (tone) {
      ServiceTone.visible => cs.primary,
      ServiceTone.attention => cs.onSurface,
      ServiceTone.quiet => cs.onSurfaceVariant,
    };
    // "Faollashtirish" tugmasi yo'q (egasi 2026-11-24: holat tanlagichning o'zi yoqadi) — qatorda faqat
    // qoidalar va yordam havolasi.
    // Tashkilot egasi a'zoning qoidalarini qabul qila olmaydi — unga qoidalar havolasi yo'q.
    final fix = row.fix == ServiceFix.activate || (widget.owner && row.fix == ServiceFix.rules) ? null : row.fix;
    final onFix = widget.onFix;
    final radius = BorderRadius.vertical(
      top: Radius.circular(widget.first ? 18 : 0),
      bottom: Radius.circular(widget.last ? 18 : 0),
    );

    // 2026-11-28 (egasi: "tushunarli, oddiy, kichik, standart emas"): ixcham qator — belgi, nom, holat, "›";
    // bosilsa — pastki oyna (holat tanlagichi, sabab, qoidalar, o'chirish). Tuzatish kerak bo'lsa — ostida bitta
    // ko'k havola ("Qoidalarni ko'rish ›").
    final main = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(14, 12, 10, fix != null && onFix != null ? 2 : 12),
      child: Row(
        children: [
          ServiceGlyph(service: item.service, width: 40, muted: row.reason == HiddenReason.catalogOff),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LineFitText(
                  name,
                  maxLines: 3,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.25),
                ),
                const SizedBox(height: 3),
                Row(
                  key: ValueKey('svc-state-${item.id}'),
                  children: [
                    ServiceStatusGlyph(ServiceStatusMark.ofRow(row), size: 14, color: toneColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: LineFitText(
                        statusText,
                        maxLines: 2,
                        style: theme.textTheme.bodySmall!.copyWith(color: toneColor, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          widget.busy
              ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary))
              : Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
        ],
      ),
    );
    final fixLink = fix == null || onFix == null
        ? null
        : Padding(
            padding: const EdgeInsetsDirectional.only(start: 60, bottom: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: ValueKey('svc-fix-${item.id}'),
                // Ko'rinishda ixcham, bosish joyi ≥ 48 pt (padded).
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 30),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: widget.busy ? null : () => onFix(fix),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: LineFitText(
                        ServiceStatusBlock.fixLabel(l, fix),
                        maxLines: 2,
                        style: theme.textTheme.labelLarge!.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Icon(AppIcons.chevronRight, size: 16, color: cs.primary),
                  ],
                ),
              ),
            ),
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        borderRadius: radius,
        border: dark ? Border.all(color: cs.outlineVariant) : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.first) Divider(height: 1, thickness: 0.6, indent: 66, color: cs.outlineVariant),
            MergeSemantics(
              child: Semantics(
                button: true,
                child: InkWell(
                  key: ValueKey('svc-open-${item.id}'),
                  onTap: () => unawaited(_openSheet()),
                  child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 56), child: main),
                ),
              ),
            ),
            ?fixLink,
          ],
        ),
      ),
    );
  }
}

/// Xizmat tafsilotlari — pastki oyna: tepada belgi va nom; ostida holat tanlagichi, sabab va tuzatish,
/// qoidalar va "O'chirish".
class ServiceDetailsSheet extends StatelessWidget {
  const ServiceDetailsSheet({
    super.key,
    required this.row,
    required this.busy,
    required this.owner,
    required this.quietRules,
    required this.gateClosed,
    required this.onStatus,
    this.onUnlock,
    this.onFix,
    this.onRules,
    this.onRemove,
  });

  final ServiceRow row;
  final bool busy;
  final bool owner;
  final bool quietRules;
  final bool gateClosed;
  final Future<void> Function(String status) onStatus;
  final ValueChanged<StatusLock>? onUnlock;
  final ValueChanged<ServiceFix>? onFix;
  final VoidCallback? onRules;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final item = row.item;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        key: ValueKey('svc-sheet-${item.id}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ServiceGlyph(service: item.service, width: 64, muted: row.reason == HiddenReason.catalogOff),
          ),
          const SizedBox(height: 12),
          LineFitText(
            catalogServiceName(l, item.service),
            maxLines: 4,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700, height: 1.25),
          ),
          const SizedBox(height: 18),
          ServiceStatusBlock(
            row: row,
            busy: busy,
            self: !owner,
            owner: owner,
            quietRules: quietRules,
            gateClosed: gateClosed,
            // 2026-11-28: holat tanlagichi — shu oynada (ro'yxatda ixcham qator).
            onStatus: onStatus,
            onUnlock: onUnlock,
            onFix: onFix,
            onRules: onRules,
            onRemove: onRemove,
          ),
          if (!owner) ServiceChatsSection(serviceId: item.id),
        ],
      ),
    );
  }
}
