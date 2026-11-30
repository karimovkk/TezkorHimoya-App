import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Sahifaning o'z tushuntirishi (masalan, «Vazifalar qanday ishlaydi»): «?»
/// oynasida operator yo'lidan keyin havola bo'lib turadi — sarlavhada bitta «?»
/// (2026-11-28 UI/UX audit: ikki bir xil «?» yonma-yon chalkashtirardi).
class HelpGuide {
  const HelpGuide({required this.label, required this.onTap});

  final String label;

  /// null — hozir ochib bo'lmaydi (masalan, tanishtiruv ketyapti): havola yo'q.
  final VoidCallback? onTap;
}

/// Sahifa sarlavhasidagi "?" (2026-11-28, vazifa 28235, egasi tanlovi: har
/// sahifada «Tushunmayapsizmi? Operator bilan bog'laning»). Bosilsa pastdan
/// [showHelpSheet]: «Operator bilan bog'lanish» (yangi murojaat — mavjud
/// support API, `Routes.supportNew`), sahifaning o'z tushuntirishi ([guide]
/// berilsa) va «Xato yoki taklif yuborish» (`Routes.supportFeedback`).
/// Tizimga kirmagan foydalanuvchida chizilmaydi (murojaat hisob bilan
/// yuboriladi). Tugma ≥ 48 pt.
///
/// Riverpod daraxti yo'q joyda (alohida vidjet testlari) — chizilmaydi: sessiya
/// noma'lum, tizimga kirmagandek. Ilovada daraxt doim bor.
class HelpAction extends StatelessWidget {
  const HelpAction({super.key, this.guide, this.color});

  static const buttonKey = ValueKey('help-action');
  static const guideKey = ValueKey('help-guide');

  final HelpGuide? guide;

  /// Belgi rangi (ko'k panel yoki tungi AI sahifasi ustida — oq); null — temadan.
  final Color? color;

  /// Tor ekran (< 360 pt) va kattalashtirilgan matnda sarlavha nomi kesilmasin —
  /// «?» chizilmaydi (nom kesilmaydi qoidasi; yordam bosh sahifa sarlavhasida va
  /// Profil → Yordam'da qoladi). Sahifaning o'z tushuntirishi bor joyda ([guide])
  /// tugma doim turadi — u avvalgi alohida «?» o'rnida.
  static bool fitsHeader(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 360 || MediaQuery.textScalerOf(context).scale(16) <= 16 * 1.05;

  @override
  Widget build(BuildContext context) {
    final scoped = context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() != null;
    return scoped && (guide != null || fitsHeader(context))
        ? _HelpButton(guide: guide, color: color)
        : const SizedBox.shrink();
  }
}

class _HelpButton extends ConsumerWidget {
  const _HelpButton({required this.guide, required this.color});

  final HelpGuide? guide;
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(sessionProvider.select((s) => s.user != null));
    if (!signedIn) return const SizedBox.shrink();
    return IconButton(
      key: HelpAction.buttonKey,
      tooltip: AppLocalizations.of(context).supportHelpTooltip,
      style: IconButton.styleFrom(minimumSize: const Size.square(48), foregroundColor: color),
      icon: const Icon(AppIcons.help),
      onPressed: () => showHelpSheet(context, guide: guide),
    );
  }
}

/// «Tushunmayapsizmi?» oynasi: bitta asosiy amal — operator bilan bog'lanish,
/// ostida sahifaning o'z tushuntirishi ([guide]) va xato yoki taklif
/// havolalari, pastda «Orqaga». Tanlangan yo'l oyna yopilgach sahifa
/// [context] idan ochiladi.
Future<void> showHelpSheet(BuildContext context, {HelpGuide? guide}) async {
  final l = AppLocalizations.of(context);
  final onGuide = guide?.onTap;
  final target = await showActionSheet<String>(
    context,
    builder: (sheet) => ActionSheet(
      icon: AppIcons.duoSupport,
      title: l.supportHelpTitle,
      lead: l.supportHelpLead,
      confirmLabel: l.supportHelpOperator,
      onConfirm: () => Navigator.of(sheet).pop(Routes.supportNew),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(sheet).pop(),
      children: [
        if (guide != null && onGuide != null)
          _SheetLink(key: HelpAction.guideKey, label: guide.label, onTap: () => Navigator.of(sheet).pop(_guide)),
        _SheetLink(
          key: _SheetLink.feedbackKey,
          label: l.supportHelpFeedback,
          onTap: () => Navigator.of(sheet).pop(Routes.supportFeedback),
        ),
      ],
    ),
  );
  if (target == null || !context.mounted) return;
  if (target == _guide) {
    onGuide?.call();
    return;
  }
  openRoute(context, target);
}

/// Oynadan qaytgan "sahifaning o'z tushuntirishi" belgisi (yo'l emas).
const _guide = '#guide';

/// Oynadagi ikkinchi darajali yo'l: ko'k matnli havola (tugma emas), ≥ 48 pt.
class _SheetLink extends StatelessWidget {
  const _SheetLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const feedbackKey = ValueKey('help-feedback');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FitText(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge!.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 4),
              Icon(AppIcons.chevronRight, size: 18, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}
