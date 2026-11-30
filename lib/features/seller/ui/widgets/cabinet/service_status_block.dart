import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_status_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_link_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_glyph.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_selector.dart';

/// Xizmat oynasidagi blok (2026-11-23, egasi: "card ustiga bosganda xizmat
/// holatini cardning tagini o'zida chiqarsin"; 2026-11-24: "holatlarni
/// cardning o'ziga ham chiqarish kerak edi"):
///
/// 1. Holat tanlagichi — Faol · Pauzada · Nofaol ([ServiceStatusSelector]):
///    bosilgan holat darhol tanlanadi (tabletka sirpanadi, so'rov ketayotganda
///    unda aylana); server rad etsa — oldingi holatga qaytadi, sababi qisqa
///    xabarda (chaqiruvchi aytadi). "Faol" yopiq bo'lishi mumkin
///    ([ServiceStatusRules.lockOf]): qoidalar, sozlamalar yoki katalog — qulf
///    belgisi; bosilsa yo'li ochiladi ([onUnlock]) yoki tanlagich chayqaladi.
/// 2. Ostida bitta qator: tanlangan holat nimani anglatadi yoki xizmat nega
///    ko'rinmaydi / nega yoqib bo'lmaydi (holat belgisi bilan); kerak bo'lsa
///    bitta tuzatish ("Qoidalarni ko'rish va qabul qilish", "Yordamga yozish").
/// 3. Tajriba izohi (bo'lsa).
/// 4. "Qoidalarni ko'rish" va pastda qizil "O'chirish".
class ServiceStatusBlock extends StatefulWidget {
  const ServiceStatusBlock({
    super.key,
    required this.row,
    required this.onStatus,
    this.onUnlock,
    this.busy = false,
    this.self = true,
    this.owner = false,
    this.quietRules = false,
    this.gateClosed = false,
    this.onFix,
    this.onRules,
    this.onRemove,
    this.showStatus = true,
    this.showDetails = true,
  });

  /// Holat qismi (tanlagich, uning qatori, tuzatish) — 2026-11-24 dan kartaning pastida doim ko'rinadi.
  final bool showStatus;

  /// Tafsilotlar (izoh, qoidalar, o'chirish) — karta bosilganda ochiladi.
  final bool showDetails;

  final ServiceRow row;

  /// Holatni saqlaydi; tugagach (muvaffaqiyatli yoki yo'q) kartadagi holat
  /// serverdagisini ko'rsatadi.
  final Future<void> Function(String status) onStatus;

  /// Yopiq "Faol" yo'li (qoidalar oynasi).
  final ValueChanged<StatusLock>? onUnlock;
  final bool busy;

  /// Sotuvchining o'z xizmati.
  final bool self;

  /// Tashkilot egasi rejimi (qoidalarni a'zo o'zi qabul qiladi).
  final bool owner;

  /// Tepada umumiy qoidalar qatori turibdi — qoida tugmasi och.
  final bool quietRules;

  /// Umumiy qoidalar darvozasi yopiq ("Faol" — qulf).
  final bool gateClosed;

  /// Tuzatish tugmasi bosildi.
  final ValueChanged<ServiceFix>? onFix;
  final VoidCallback? onRules;
  final VoidCallback? onRemove;

  /// Tuzatish tugmasining nomi.
  static String fixLabel(AppLocalizations l, ServiceFix fix) => switch (fix) {
    ServiceFix.rules => l.sellerServicesV3RulesFix,
    ServiceFix.activate => l.sellerServicesV3Activate,
    ServiceFix.support => l.sellerServicesV3Support,
  };

  /// Holat qatorining matni.
  static String noteText(AppLocalizations l, StatusNote note, {bool owner = false}) => switch (note) {
    StatusNote.active => l.sellerServicesV3StatusActiveHint,
    StatusNote.paused => l.sellerServicesV3StatusPausedHint,
    StatusNote.inactive => l.sellerServicesV3StatusInactiveHint,
    StatusNote.lockRules => l.sellerServicesV3LockRules,
    StatusNote.lockOwnerRules => l.sellerServicesCfgOwnerRulesNote,
    StatusNote.lockSetup || StatusNote.setupPending => l.sellerServicesV3SetupText,
    StatusNote.catalogOff => l.sellerServicesV3CatalogOffText,
    StatusNote.rulesPending => owner ? l.sellerServicesCfgOwnerRulesNote : l.sellerServicesV3RulesText,
    StatusNote.unverified => l.sellerServicesV3UnverifiedText,
    StatusNote.other => l.sellerServicesV3OtherText,
  };

  /// Diqqat qatorining belgisi.
  static ServiceStatusMark? noteMark(StatusNote note) => switch (note) {
    StatusNote.lockRules || StatusNote.lockOwnerRules || StatusNote.rulesPending => ServiceStatusMark.rules,
    StatusNote.catalogOff => ServiceStatusMark.stopped,
    StatusNote.unverified || StatusNote.lockSetup || StatusNote.setupPending => ServiceStatusMark.review,
    StatusNote.other => ServiceStatusMark.unknown,
    StatusNote.active || StatusNote.paused || StatusNote.inactive => null,
  };

  @override
  State<ServiceStatusBlock> createState() => _ServiceStatusBlockState();
}

class _ServiceStatusBlockState extends State<ServiceStatusBlock> {
  /// Saqlanayotgan tanlov (javob kelguncha tanlagichda shu ko'rinadi).
  String? _pending;

  Future<void> _pick(String status) async {
    if (_pending != null) return;
    setState(() => _pending = status);
    try {
      await widget.onStatus(status);
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final row = widget.row;
    final item = row.item;
    final busy = widget.busy || _pending != null;
    final note = item.experienceNote.trim();
    final shown = _pending ?? item.status;
    final lock = ServiceStatusRules.lockOf(row, status: shown, self: widget.self, gateClosed: widget.gateClosed);
    final statusNote = ServiceStatusRules.noteOf(row, status: shown, lock: lock);
    // Bitta tuzatish: yopiq "Faol" yo'li yoki ko'rinmaslik sababi ("Faollashtirish" —
    // tanlagichning o'zi, alohida tugma yo'q).
    final fix = lock == StatusLock.rules
        ? ServiceFix.rules
        : (row.group == ServiceGroup.hidden && row.fix != ServiceFix.activate ? row.fix : null);
    final canFix =
        fix != null &&
        widget.onFix != null &&
        switch (fix) {
          ServiceFix.rules => !widget.owner,
          ServiceFix.support => true,
          ServiceFix.activate => false,
        };
    final unlock = widget.onUnlock;
    final canUnlock = unlock != null && lock == StatusLock.rules && !widget.owner;
    // Ko'rinadigan xizmat, lekin yangi qoidalar chiqqan — ogohlantirish.
    final rulesSoon = row.group != ServiceGroup.hidden && row.fix == ServiceFix.rules && lock == null;

    final children = <Widget>[
      if (widget.showStatus)
        _StatusPanel(
          selector: ServiceStatusSelector(
            value: shown,
            // Aylana — faqat so'rov ketayotganda (qoidalar oynasi yoki forma ochiq turganda — yo'q).
            saving: _pending != null && widget.busy,
            enabled: !widget.busy,
            keyPrefix: 'svc-status-${item.id}',
            locked: lock == null ? const {} : const {ServiceStatuses.active},
            lockReason: lock == null ? '' : ServiceStatusBlock.noteText(l, statusNote, owner: widget.owner),
            onLocked: canUnlock ? (_) => unlock(lock!) : null,
            onChanged: _pick,
          ),
          // 2026-11-27 (egasi: "soddaroq"): sabab va uning tuzatishi — bitta yengil qator (belgi, matn va ostida
          // ko'k havola); avval och quti va to'liq enli katta ko'k tugma edi — har kartada takrorlanib og'ir edi.
          note: _StatusNoteLine(
            key: ValueKey('$statusNote#${canFix ? fix.name : ''}'),
            note: statusNote,
            text: ServiceStatusBlock.noteText(l, statusNote, owner: widget.owner),
            action: canFix ? ServiceStatusBlock.fixLabel(l, fix) : null,
            busy: widget.busy && canFix,
            onAction: canFix && !busy ? () => widget.onFix!(fix) : null,
          ),
        ),
      if (widget.showDetails) ...[
        if (rulesSoon) ...[
          StateBar(
            icon: AppIcons.policy,
            title: l.sellerServicesV3RulesTitle,
            text: widget.owner ? l.sellerServicesCfgOwnerRulesNote : l.sellerServicesV3RulesSoonText,
          ),
          if (widget.onFix != null && !widget.owner)
            _FixButton(
              label: ServiceStatusBlock.fixLabel(l, ServiceFix.rules),
              busy: widget.busy,
              tonal: widget.quietRules,
              onPressed: busy ? null : () => widget.onFix!(ServiceFix.rules),
            ),
        ],
        if (note.isNotEmpty) QuoteBlock(note, maxLines: 3),
        if (widget.onRules != null && fix != ServiceFix.rules && !rulesSoon)
          ServiceLinkRow(
            label: l.sellerServicesV3RulesView,
            icon: AppIcons.policy,
            onPressed: busy ? null : widget.onRules,
          ),
        if (widget.onRemove != null)
          WideButton(
            label: l.commonDelete,
            icon: AppIcons.delete,
            kind: WideButtonKind.dangerOutline,
            height: 48,
            onPressed: busy ? null : widget.onRemove,
          ),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, w) in children.indexed) ...[if (i > 0) SizedBox(height: i == 1 ? 16 : 12), w],
      ],
    );
  }
}

/// Tanlagich va uning ostidagi qator (sabab bo'lsa — tuzatish havolasi bilan) — bitta guruh; qator almashganda
/// balandlik silliq o'zgaradi.
class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.selector, required this.note});

  final Widget selector;
  final Widget note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      selector,
      const SizedBox(height: 10),
      // Qator almashganda: eskisi so'nadi, yangisi biroz pastdan ko'tariladi.
      MotionSize(
        child: FilterSwitcher(filterKey: note.key, rise: 6, duration: const Duration(milliseconds: 240), child: note),
      ),
    ],
  );
}

/// Holat qatori (2026-11-27, "soddaroq"): oddiy ma'no — kulrang matn; sabab yoki yopiq "Faol" — holat belgisi
/// va matn (qutisiz), tuzatsa bo'ladigan sababda ostida ko'k havola ([action], masalan "Qoidalarni ko'rish ›",
/// ≥ 48 pt). Hech narsa "…" bilan kesilmaydi.
class _StatusNoteLine extends StatelessWidget {
  const _StatusNoteLine({
    super.key,
    required this.note,
    required this.text,
    this.action,
    this.onAction,
    this.busy = false,
  });

  final StatusNote note;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final mark = ServiceStatusBlock.noteMark(note);
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final label = action;
    Widget? link;
    if (label != null) {
      link = Semantics(
        button: true,
        enabled: onAction != null,
        child: InkWell(
          key: const ValueKey('svc-fix'),
          onTap: onAction,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Flexible(
                  child: FitText(
                    label,
                    minScale: 0.7,
                    style: theme.textTheme.labelLarge!.copyWith(color: blue, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 4),
                busy
                    ? SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: blue))
                    : Icon(AppIcons.chevronRight, size: 16, color: blue),
              ],
            ),
          ),
        ),
      );
    }
    if (mark == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              // Eng uzun so'z sig'masa (tor ekran, katta matn) — shrift biroz kichrayadi, so'z bo'linmaydi.
              child: FitText(
                text,
                minScale: 0.7,
                style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
              ),
            ),
            ?link,
          ],
        ),
      );
    }
    final fixable = switch (note) {
      StatusNote.lockRules || StatusNote.rulesPending || StatusNote.unverified => true,
      _ => false,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ServiceStatusGlyph(mark, size: 20, color: fixable ? blue : cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: MergeSemantics(
                    child: FitText(
                      text,
                      minScale: 0.7,
                      style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurface, height: 1.35),
                    ),
                  ),
                ),
                ?link,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tuzatish tugmasi — to'liq enli ko'k tugma, nomi kesilmaydi va so'z
/// o'rtasidan bo'linmaydi (bitta uzun so'z sig'masa — shrift biroz
/// kichrayadi). [tonal] — och (tepada umumiy qoidalar qatori turganda).
class _FixButton extends StatelessWidget {
  const _FixButton({required this.label, required this.busy, required this.onPressed, this.tonal = false});

  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const padding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: tonal
            ? AppButton.tonalStyle(context, minimumSize: const Size(0, 48), padding: padding)
            : FilledButton.styleFrom(padding: padding, minimumSize: const Size(0, 48)),
        onPressed: onPressed,
        child: busy
            ? SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: theme.colorScheme.onSurfaceVariant),
              )
            : FitText(label, textAlign: TextAlign.center, minScale: 0.6, style: const TextStyle()),
      ),
    );
  }
}
