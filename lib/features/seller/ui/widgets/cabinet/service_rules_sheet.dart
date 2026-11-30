import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_rule.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/rule_text.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_rules_controller.dart';

/// Qoidalar oynasi natijasi.
enum RulesOutcome {
  /// Hech narsa qabul qilinmadi (yopildi).
  none,

  /// Ba'zilari qabul qilindi, hammasi emas.
  partial,

  /// Qabul qilinadigan qoida qolmadi va "Tayyor" bosildi.
  done,
}

/// Xizmat qoidalari oynasi (2026-11-21 — avval faqat veb-saytda edi):
/// `GET /marketplace/service-rules?service_id=` va har qoida uchun
/// `POST /marketplace/service-rules/{id}/accept`. [focusIds] — xizmatni
/// yoqishga to'sqinlik qilgan qoidalar (ular birinchi turadi).
Future<RulesOutcome> showServiceRulesSheet(
  BuildContext context, {
  required String serviceId,
  required String serviceName,
  List<String> focusIds = const [],
}) async {
  final args = ServiceRulesArgs(serviceId, focusIds: focusIds);
  final tracker = _AcceptTracker();
  // Ilova oynalarining umumiy qobig'i: ildiz navigatori (Xizmatlarim tabidan
  // ochilsa ham pastki menyuni yopadi), tutqich, xavfsiz hudud.
  final result = await showActionSheet<RulesOutcome>(
    context,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.92,
      child: ServiceRulesSheet(args: args, serviceName: serviceName, onAccepted: tracker.mark),
    ),
  );
  return result ?? (tracker.accepted ? RulesOutcome.partial : RulesOutcome.none);
}

class _AcceptTracker {
  bool accepted = false;
  void mark() => accepted = true;
}

/// Oyna tarkibi: sarlavha va xizmat nomi, holat qatori (nechta qoida qoldi),
/// qoidalar kartalari (sarlavha, versiya va sana, matn, "Qabul qilaman") va
/// pastda "Tayyor" (hammasi qabul qilingach) yoki "Yopish".
class ServiceRulesSheet extends ConsumerWidget {
  const ServiceRulesSheet({super.key, required this.args, required this.serviceName, this.onAccepted});

  final ServiceRulesArgs args;
  final String serviceName;

  /// Biror qoida qabul qilinganda (oyna sudrab yopilsa ham natija to'g'ri bo'lsin).
  final VoidCallback? onAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final async = ref.watch(serviceRulesProvider(args));
    final state = async.value;
    final done = state != null && state.done;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Row(
            children: [
              const IconBadge(icon: AppIcons.duoScroll, size: 52),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      l.sellerServicesV3RulesSheetTitle,
                      style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (serviceName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      FitText(serviceName, style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: async.when(
            skipLoadingOnRefresh: false,
            loading: () => const _RulesSkeleton(),
            error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(serviceRulesProvider(args))),
            data: (s) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    l.sellerServicesV3RulesLead,
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                  ),
                ),
                const SizedBox(height: 12),
                if (s.rules.isEmpty)
                  StateBar(icon: AppIcons.shieldCheck, title: '', text: l.sellerServicesV3RulesEmpty)
                else if (s.done)
                  StateBar(
                    icon: AppIcons.shieldCheck,
                    title: l.sellerServicesV3RulesDone,
                    text: l.sellerServicesV3RulesDoneText,
                  )
                else
                  StateBar(
                    icon: AppIcons.checklist,
                    title: l.sellerServicesV3RulesPending(s.missingCount),
                    text: l.sellerServicesV3RulesPendingText,
                  ),
                for (final rule in s.rules) ...[
                  const SizedBox(height: 12),
                  _RuleCard(
                    key: ValueKey(rule.id.isNotEmpty ? rule.id : rule.label),
                    rule: rule,
                    blocking: !rule.accepted && s.focus.contains(rule.id),
                    accepting: s.accepting.contains(rule.id),
                    error: s.errors[rule.id],
                    onAccept: () async {
                      final ok = await ref.read(serviceRulesProvider(args).notifier).accept(rule.id);
                      if (ok) onAccepted?.call();
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: done
                ? WideButton(
                    label: l.sellerServicesV3RulesReady,
                    icon: AppIcons.check,
                    onPressed: () => Navigator.of(context).pop(RulesOutcome.done),
                  )
                : WideButton(
                    label: l.sellerServicesV3Close,
                    kind: WideButtonKind.secondary,
                    onPressed: state != null && state.accepting.isNotEmpty
                        ? null
                        : () => Navigator.of(context).maybePop(),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Bitta qoida: belgi, nom, versiya · kuchga kirish sanasi · qamrovi, holat
/// ("✓ … da qabul qilingan"), matn (qabul qilinmaganda ochiq; "Matnni
/// ko'rsatish / yashirish") va "Qabul qilaman" (xato bo'lsa — ostida qizil matn).
class _RuleCard extends StatefulWidget {
  const _RuleCard({
    super.key,
    required this.rule,
    required this.blocking,
    required this.accepting,
    required this.error,
    required this.onAccept,
  });

  final ServiceRule rule;
  final bool blocking;
  final bool accepting;
  final Object? error;
  final VoidCallback onAccept;

  @override
  State<_RuleCard> createState() => _RuleCardState();
}

class _RuleCardState extends State<_RuleCard> {
  late bool _open = !widget.rule.accepted;

  @override
  void didUpdateWidget(_RuleCard old) {
    super.didUpdateWidget(old);
    // Qabul qilingach matn yig'iladi (keyingi qoida ko'rinsin).
    if (!old.rule.accepted && widget.rule.accepted) _open = false;
  }

  String _meta(AppLocalizations l) {
    final r = widget.rule;
    final at = r.effectiveAt;
    final parts = [
      // Versiya raqami ko'rsatilmaydi (ichki atama) — faqat qachondan amal qilishi.
      if (at != null)
        at.isAfter(DateTime.now().toUtc())
            ? l.sellerServicesV3RuleFrom(formatDate(at))
            : l.sellerServicesV3RuleSince(formatDate(at)),
      switch (r.scopeType) {
        'service' => l.sellerServicesV3RuleScopeService,
        'category' => l.sellerServicesV3RuleScopeCategory,
        'global' => l.sellerServicesV3RuleScopeGlobal,
        _ => '',
      },
    ];
    return parts.where((p) => p.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final r = widget.rule;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final meta = _meta(l);
    final paragraphs = ruleParagraphs(r.body).map((p) => serverText(context, p)).toList();
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final border = widget.blocking ? cs.primary.withValues(alpha: dark ? 0.6 : 0.45) : cs.outlineVariant;
    return AnimatedContainer(
      duration: motionDurationOf(context, const Duration(milliseconds: 220)),
      // Pastda: qabul qilinmagan qoidada — tugma ostida 14; qabul qilinganda —
      // "Matnni ko'rsatish" qatorining o'z bo'shlig'i (48 pt) yetadi.
      padding: EdgeInsets.fromLTRB(14, 12, 14, r.accepted ? 4 : 14),
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: r.accepted ? AppIcons.shieldCheck : AppIcons.policy, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      serverText(context, r.label),
                      style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (meta.isNotEmpty) ...[const SizedBox(height: 2), Text(meta, style: muted)],
                    if (r.accepted) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(AppIcons.check, size: 16, color: blue),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              r.acceptedAt == null
                                  ? l.sellerServicesV3RuleAccepted
                                  : l.sellerServicesV3RuleAcceptedAt(formatDate(r.acceptedAt)),
                              style: theme.textTheme.labelMedium?.copyWith(color: blue, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Matnni ochish/yig'ish — bosish joyi 48 pt.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _open ? l.sellerServicesV3RuleHide : l.sellerServicesV3RuleShow,
                          style: theme.textTheme.labelLarge?.copyWith(color: blue, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                        child: Icon(AppIcons.expand, size: 18, color: blue),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          MotionSize(
            duration: const Duration(milliseconds: 240),
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (paragraphs.isEmpty)
                          Text(l.sellerServicesV3RuleNoBody, style: muted)
                        else
                          for (final (i, p) in paragraphs.indexed) ...[
                            if (i > 0) const SizedBox(height: 8),
                            Text(p, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                          ],
                      ],
                    ),
                  ),
          ),
          if (!r.accepted) ...[
            const SizedBox(height: 10),
            WideButton(
              label: l.sellerServicesV3RuleAccept,
              icon: AppIcons.check,
              height: 48,
              busy: widget.accepting,
              onPressed: widget.accepting ? null : widget.onAccept,
            ),
            if (widget.error != null) ...[
              const SizedBox(height: 6),
              Text(_errorOf(context, widget.error!), style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
            ],
          ],
        ],
      ),
    );
  }

  /// Tarmoq va server xatosi — umumiy matn; boshqasi — "Qabul qilib bo'lmadi".
  static String _errorOf(BuildContext context, Object e) {
    final text = e is StateError ? '' : errorText(context, e);
    return text.isNotEmpty ? text : AppLocalizations.of(context).sellerServicesV3RuleAcceptFailed;
  }
}

/// Yuklanish: uchta qoida kartasi shaklida.
class _RulesSkeleton extends StatelessWidget {
  const _RulesSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
    children: [
      const Skeleton(width: 280),
      const SizedBox(height: 8),
      const Skeleton(width: 200),
      const SizedBox(height: 16),
      const Skeleton(height: 56, radius: 14),
      for (var i = 0; i < 3; i++) ...[const SizedBox(height: 12), const Skeleton(height: 132, radius: 16)],
    ],
  );
}
