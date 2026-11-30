import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Ish sahifasidagi bitta yo'l: belgi, nom va ochiladigan manzil.
typedef CaseLink = ({String key, IconData icon, String label, String route});

/// "Majlis, vazifa va fayllar" kapsulasi (2026-11-23, web bilan tenglik) —
/// shu ish bo'yicha kalendar, vazifalar va fayllar; har biri o'z sahifasida,
/// ish oldindan tanlangan (asosiy amal — ish kartasida, o'zgarmagan). Uch
/// qator, hammasi qalin glif bilan (tekshiruv: ikki "vazifa" qatori ortiqcha
/// edi — vazifa qo'shish Vazifalar sahifasining o'zida bor):
/// - "Sud majlisini qo'shish" → Kalendar, yangi voqea formasi (turi — sud
///   majlisi, ish bog'langan);
/// - "Ish vazifalari" → faqat shu ishning vazifalari (u yerda "Vazifa qo'shish");
/// - "Ish fayllari" → Fayllar, shu ish daraxti (yuklash va papka ish bilan).
///
/// Hisob ocha olmaydigan sahifa (rol siyosati, tasdiqlanmagan hisob —
/// [appRedirect]) qatori chizilmaydi ([linksOf]); hammasi yopiq bo'lsa —
/// kapsula ham qo'yilmaydi.
class CaseLinksSection extends StatelessWidget {
  const CaseLinksSection({super.key, required this.links});

  final List<CaseLink> links;

  /// Shu ish bo'yicha [session] ocha oladigan yo'llar (tartib — yuqoridagi ro'yxat).
  static List<CaseLink> linksOf(AppLocalizations l, SessionState session, String caseId) {
    final id = caseId.trim();
    if (id.isEmpty) return const [];
    final all = <CaseLink>[
      (
        key: 'hearing',
        icon: AppIcons.gavel,
        label: l.sellerWorkV3CaseHearingAdd,
        route: Routes.sellerCalendarAt(caseId: id, create: true),
      ),
      (key: 'tasks', icon: AppIcons.tasks, label: l.sellerWorkV3CaseTasks, route: Routes.sellerTasksAt(caseId: id)),
      (key: 'files', icon: AppIcons.folder, label: l.workspaceCaseTitle, route: Routes.sellerFilesAt(caseId: id)),
    ];
    return [
      for (final link in all)
        if (appRedirect(session: session, consentRequired: false, path: Uri.parse(link.route).path) == null) link,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return InfoCapsule(
      icon: AppIcons.calendarCheck,
      title: l.sellerWorkV3CaseTools,
      summary: l.sellerWorkV3CaseToolsSummary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final link in links)
            _LinkRow(
              key: ValueKey('case-link-${link.key}'),
              icon: link.icon,
              label: link.label,
              onTap: () => openRoute(context, link.route),
            ),
        ],
      ),
    );
  }
}

/// Kapsula ichidagi qator: fonsiz ko'k belgi, nom (o'raladi, "…" yo'q) va
/// "›"; bosiladigan joy ≥ 48 pt.
class _LinkRow extends StatelessWidget {
  const _LinkRow({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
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
                  TintedGlyph(icon: icon, size: 22, color: cs.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.35),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
