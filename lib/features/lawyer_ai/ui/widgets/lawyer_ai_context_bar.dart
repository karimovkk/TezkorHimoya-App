import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_labels.dart';

/// TH AI qaysi ish bilan ochilgani (2026-11-23; web panel boshidagi kontekst):
/// "tungi" sahifadagi shisha karta (2026-11-24) — fonsiz belgi, ustida kichik
/// tur ("Buyurtma"), ostida qalin nom ("ISH-20261121-0042 · Ijara
/// shartnomasi"; uzun nom o'raladi, "…" yo'q) va o'ngda "Kontekstni uzish"
/// (uzilgandan keyin — "Kontekstni qaytarish"). Ishsiz sahifada (ishlar
/// navbati) — faqat nom, tugmasiz. Joy tor bo'lsa (320 pt, katta matn)
/// tugma nom ostiga tushadi.
///
/// Bo'sh suhbatda halqa ostida turadi, suhbat davomida — sarlavha ostida.
/// Ranglar: kontekst bog'langan — och ko'k belgi va oq matn; uzilgan — kulrang.
class LawyerAiContextBar extends StatelessWidget {
  const LawyerAiContextBar({
    super.key,
    required this.ai,
    required this.attached,
    required this.onDetach,
    required this.onAttach,
  });

  final LawyerAiContext ai;
  final bool attached;
  final VoidCallback onDetach;
  final VoidCallback onAttach;

  /// Qator ko'rsatiladimi: ish bor yoki bosh sahifadan boshqa sahifa.
  static bool shows(LawyerAiContext c) => c.entity != null || c.surface != LawyerAiSurface.dashboard;

  /// Qatordagi matn: "Tur · nom" (nom bo'lmasa — faqat tur).
  static String label(BuildContext context, LawyerAiContext c) {
    final l = AppLocalizations.of(context);
    final type = LawyerAiLabels.contextType(l, c) ?? '';
    // Ish nomi — backend katalogi yoki raqam (ilova yozuvida).
    final title = serverText(context, c.title);
    if (type.isEmpty) return title;
    if (title.isEmpty) return type;
    return l.lawyerAiCtxLabel(type, title);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final glow = Color.lerp(cs.primary, cs.onPrimary, 0.35)!;
    final canDetach = ai.entity != null;
    final on = attached || !canDetach;
    final text = on ? label(context, ai) : l.lawyerAiCtxDetached;
    final duration = motionDurationOf(context, const Duration(milliseconds: 200));
    final strong = theme.textTheme.bodyMedium!.copyWith(
      fontWeight: on ? FontWeight.w600 : FontWeight.w500,
      color: on ? cs.onSurface : cs.onSurfaceVariant,
      height: 1.3,
    );
    final type = LawyerAiLabels.contextType(l, ai) ?? '';
    final title = serverText(context, ai.title);
    // Ikki qator: ustida kichik tur ("Buyurtma"), ostida qalin nom ("ISH-… · Ijara
    // shartnomasi"); uzun raqam tor ekranda katta matnda — shrift biroz kichrayadi.
    final Widget body = !on || type.isEmpty || title.isEmpty
        ? FitText(text, style: strong, minScale: 0.6)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FitText(
                type,
                minScale: 0.6,
                style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.25),
              ),
              FitText(title, style: strong, minScale: 0.6),
            ],
          );
    final caption = Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: duration,
        layoutBuilder: (current, previous) =>
            Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
        child: KeyedSubtree(key: ValueKey(text), child: body),
      ),
    );
    final icon = AnimatedSwitcher(
      duration: duration,
      child: Icon(
        on ? LawyerAiLabels.contextIcon(ai) : AppIcons.linkOff,
        key: ValueKey(on),
        size: 20,
        color: on ? glow : cs.onSurfaceVariant,
      ),
    );
    final buttonLabel = attached ? l.lawyerAiDetach : l.lawyerAiAttach;
    final button = canDetach
        ? TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              foregroundColor: attached ? cs.onSurfaceVariant : glow,
            ),
            onPressed: attached ? onDetach : onAttach,
            icon: Icon(attached ? AppIcons.linkOff : AppIcons.link, size: 17),
            label: Text(buttonLabel),
          )
        : null;
    return AnimatedContainer(
      duration: duration,
      decoration: BoxDecoration(
        color: AppColors.nightCard(cs),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: (on ? glow : cs.onPrimary).withValues(alpha: on ? 0.28 : 0.1)),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 4, 4),
      child: LayoutBuilder(
        builder: (context, box) {
          final row = ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              children: [
                icon,
                const SizedBox(width: 12),
                Expanded(child: caption),
                if (button != null) ...[const SizedBox(width: 4), button],
              ],
            ),
          );
          if (button == null || !box.maxWidth.isFinite) return row;
          // Tugma (belgi, nom va ichki joy) yonida nomga joyning yarmi qolmasa — ustma-ust.
          final painter = TextPainter(
            text: TextSpan(text: buttonLabel, style: theme.textTheme.labelLarge),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final buttonWidth = painter.width + 17 + 8 + 20;
          painter.dispose();
          if (box.maxWidth - 32 - 4 - buttonWidth >= box.maxWidth * 0.45) return row;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, right: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(padding: const EdgeInsets.only(top: 1), child: icon),
                    const SizedBox(width: 12),
                    Expanded(child: caption),
                  ],
                ),
              ),
              Align(alignment: AlignmentDirectional.centerEnd, child: button),
            ],
          );
        },
      ),
    );
  }
}
