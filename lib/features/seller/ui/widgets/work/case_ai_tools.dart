import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/case_ai_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/case_ai_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_result_sheet.dart';

/// "AI vositalari" kapsulasining ichi (ish sahifasi, 2026-11-23; web
/// `portal/CaseAiTools.tsx`): qisqa izoh (faqat shu ish materiallari,
/// shaxsiy ma'lumot niqoblanadi), 5 vosita qatori — Ish xulosasi,
/// Xronologiya, Yetishmayotgan hujjatlar, Mijozga savollar, Versiyalarni
/// solishtirish — va pastda "TH AI'dan so'rash" ([aiRoute]).
///
/// Qator bosilsa — vosita tayyorlanadi (qatorda aylana) va natija pastki
/// oynada ochiladi: tahrirlanadi, "AI tayyorlagan", "Tasdiqlash" — telefonda
/// saqlanadi; tasdiqlangan qatorda "Tasdiqlangan · sana" va bosilsa o'sha
/// matn ("Yangidan tayyorlash" bilan). Xato — kapsula ichida: 402 — neytral
/// izoh (amal yo'q), 403 — vositalar nofaol, 429 va boshqalari — "Qayta urinish".
class CaseAiTools extends ConsumerWidget {
  const CaseAiTools({super.key, required this.caseId, required this.aiRoute});

  final String caseId;

  /// TH AI shu ish bilan (`lawyerAiAboutRoute`).
  final String aiRoute;

  static String toolName(AppLocalizations l, CaseAiTool t) => switch (t) {
    CaseAiTool.summary => l.aiWorkCaseToolSummary,
    CaseAiTool.chronology => l.aiWorkCaseToolChronology,
    CaseAiTool.missingDocs => l.aiWorkCaseToolMissingDocs,
    CaseAiTool.questions => l.aiWorkCaseToolQuestions,
    CaseAiTool.compareVersions => l.aiWorkCaseToolCompare,
  };

  static IconData toolIcon(CaseAiTool t) => switch (t) {
    CaseAiTool.summary => AppIcons.document,
    CaseAiTool.chronology => AppIcons.history,
    CaseAiTool.missingDocs => AppIcons.search,
    CaseAiTool.questions => AppIcons.chatText,
    CaseAiTool.compareVersions => AppIcons.layers,
  };

  /// Vositani tayyorlaydi (yoki tayyorini ochadi) va natija oynasini ko'rsatadi.
  static Future<void> open(BuildContext context, WidgetRef ref, String caseId, CaseAiTool tool) async {
    final notifier = ref.read(caseAiProvider(caseId).notifier);
    var text = ref.read(caseAiProvider(caseId)).textOf(tool);
    var fresh = false;
    if (text.isEmpty) {
      final r = await notifier.run(tool);
      if (r == null || !context.mounted) return;
      text = r;
      fresh = true;
    }
    while (context.mounted) {
      final l = AppLocalizations.of(context);
      final result = await showCaseAiResultSheet(
        context,
        title: toolName(l, tool),
        text: caseAiDisplayText(context, text),
        canRegenerate: !fresh,
        onApprove: (t) => notifier.approve(tool, t),
      );
      if (!context.mounted) return;
      if (result == true) {
        showSnack(context, l.aiWorkCaseSaved);
        return;
      }
      if (result != regenerate) return;
      final again = await notifier.run(tool);
      if (again == null || !context.mounted) return;
      text = again;
      fresh = true;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = ref.watch(caseAiProvider(caseId));
    final busy = s.running != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.aiWorkCaseToolsLead,
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
        ),
        const SizedBox(height: 6),
        for (final t in CaseAiTool.values)
          _ToolRow(
            icon: toolIcon(t),
            title: toolName(l, t),
            subtitle: s.running == t
                ? l.aiWorkCaseToolRunning
                : s.results.containsKey(t)
                ? l.aiWorkCaseToolDraft
                : s.approved[t] != null
                ? l.aiWorkCaseToolApproved(formatDateTime(s.approved[t]!.at))
                : '',
            approved: s.approved[t] != null && !s.results.containsKey(t),
            running: s.running == t,
            onTap: busy || s.denied ? null : () => open(context, ref, caseId, t),
          ),
        if (s.failure != null) ...[
          const SizedBox(height: 8),
          _Failure(state: s, onRetry: () => open(context, ref, caseId, s.failureTool ?? CaseAiTool.summary)),
        ],
        if (lawyerAiEntryOpen(ref)) ...[
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InlineAction(
              label: l.aiWorkAskAi,
              icon: AppIcons.aiFill,
              onPressed: () => openRoute(context, aiRoute),
            ),
          ),
        ],
      ],
    );
  }
}

/// Bitta vosita qatori (≥ 52 pt): belgi, nom, holat va "›" (tayyorlanayotganda — aylana).
class _ToolRow extends StatelessWidget {
  const _ToolRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.approved,
    required this.running,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool approved;
  final bool running;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: enabled || running ? cs.primary : cs.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tor ekran va katta matnda uzun so'z bo'linmaydi — shrift biroz kichrayadi.
                        FitText(
                          title,
                          minScale: 0.6,
                          style: theme.textTheme.bodyMedium!.copyWith(
                            fontWeight: FontWeight.w600,
                            color: enabled || running ? cs.onSurface : cs.onSurfaceVariant,
                          ),
                        ),
                        if (subtitle.isNotEmpty)
                          FitText(
                            subtitle,
                            minScale: 0.6,
                            style: theme.textTheme.bodySmall!.copyWith(
                              color: approved ? cs.primary : cs.onSurfaceVariant,
                              fontWeight: approved ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (running)
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, strokeCap: StrokeCap.round, color: cs.primary),
                    )
                  else
                    Icon(
                      approved ? AppIcons.checks : AppIcons.chevronRight,
                      size: 18,
                      color: approved ? cs.primary : cs.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Xato: sababi (402/403/429 — o'z matni) va bitta amal.
class _Failure extends StatelessWidget {
  const _Failure({required this.state, required this.onRetry});

  final CaseAiState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final f = state.failure!;
    final server = state.error == null ? '' : errorText(context, state.error!);
    final text = switch (f) {
      CaseAiFailure.quota => l.commonFeatureUnavailable,
      CaseAiFailure.denied => l.aiWorkCaseErrDenied,
      CaseAiFailure.rate => l.aiWorkCaseErrRate,
      CaseAiFailure.offline => l.commonOffline,
      CaseAiFailure.other => server.isNotEmpty ? server : l.aiWorkCaseError,
    };
    final danger = f == CaseAiFailure.other;
    final Widget? action = switch (f) {
      CaseAiFailure.quota || CaseAiFailure.denied => null,
      _ => InlineAction(label: l.commonRetry, icon: AppIcons.refresh, chevron: false, onPressed: onRetry),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                f == CaseAiFailure.denied ? AppIcons.lock : AppIcons.warning,
                size: 16,
                color: danger ? cs.error : cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: danger ? cs.error : cs.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (action != null) ...[const SizedBox(height: 8), action],
      ],
    );
  }
}

/// Ish sahifalari sarlavhasidagi "TH AI" (2026-11-23): sahifadagi ish bilan
/// TH AI'ni ochadi ([route] — `lawyerAiAboutRoute`). Ko'rinishi —
/// [lawyerAiEntryOpen] (tasdiqlangan advokat/yurist, backend rad etmagan;
/// tekshiruvni o'zi boshlamaydi). Oddiy holatda — ixcham ko'k kapsula
/// (sparkle va "TH AI"; matn kattaligi ≤ 1,3×), [compact] — faqat belgi
/// (sarlavhada boshqa tugmalar bo'lsa). Bosiladigan joy ≥ 48 pt.
class WorkAiButton extends ConsumerWidget {
  const WorkAiButton({super.key, required this.route, this.compact = false, this.tooltip});

  final String route;
  final bool compact;

  /// Maslahat matni (standart — "TH AI'dan so'rash").
  final String? tooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!lawyerAiEntryOpen(ref)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final hint = tooltip ?? l.aiWorkAskAi;
    void open() => openRoute(context, route);
    if (compact) {
      return IconButton(
        tooltip: hint,
        onPressed: open,
        // Sarlavhadagi boshqa belgilar (xabarlar, qo'ng'iroqcha) bilan bir rangda (2026-11-27, A6).
        icon: const Icon(AppIcons.aiFill),
      );
    }
    final fg = dark ? cs.onPrimaryContainer : cs.primary;
    final bg = dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.1);
    return Tooltip(
      message: hint,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: hint,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: open,
              customBorder: const StadiumBorder(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Center(
                  widthFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.3,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(AppIcons.aiFill, size: 16, color: fg),
                            const SizedBox(width: 6),
                            Text(
                              l.lawyerAiTitle,
                              style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// TH AI buyurtma bilan (web `OrderHeader` — `lawyer_work_detail`,
/// `service_order`, nomi "ISH-… · xizmat", [phase] — bosqich). [checklist] —
/// nazorat ro'yxatidan (`lawyer_checklist`, web `OrderChecklist`).
String sellerOrderAiRoute(SellerOrder o, {String phase = '', bool checklist = false}) => lawyerAiAboutRoute(
  pageId: checklist ? 'lawyer_checklist' : 'lawyer_work_detail',
  entityType: 'service_order',
  entityId: o.id,
  title: [o.workId, o.title].where((s) => s.isNotEmpty).join(' · '),
  context: {'work_id': o.workId, 'phase': phase},
);
