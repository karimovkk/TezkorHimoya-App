import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// "Vazifalarim" tanishtiruvining robotli oynasi (2026-11-24, egasi:
/// "qanaqa vazifalar, advokatga nima beradi — to'liq tushuntirish kerak,
/// xuddi mijoz rolidagi AI instruktori kabi"): mijoz bosh sahifasidagi
/// robotli oynaning o'zi ([RobotSheet]) — robot gapiradi: "Bu sizning ish
/// daftaringiz", ostida vazifalar advokatga nima berishi (glifli qatorlar):
/// hech narsa esdan chiqmaydi, muddatlar ko'z oldida, har bir ish tartibda.
/// [stages] — sahifada bosqichlar qatori yo'q (vazifa hali yo'q): uchinchi
/// qatorda to'rt bosqich tushuntiriladi (ko'rsatkich qadami o'rniga).
///
/// "Qani, ko'rsating" — sahifadagi joylarni robot ko'rsatib chiqadi
/// (`runTasksCoach`); × — yopiladi.
class TasksIntroSheet extends StatelessWidget {
  const TasksIntroSheet({super.key, this.stages = false, this.animate = true});

  final bool stages;

  /// false — kirish harakatisiz (ko'rinish rasmlari).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RobotSheet(
      title: l.tasksIntroTitle,
      text: l.tasksIntroText,
      action: l.tasksIntroStart,
      animate: animate,
      childrenTitle: l.tasksIntroGives,
      children: [
        TasksIntroPoint(
          image: 'assets/images/glyphs/checklist.png',
          title: l.tasksIntroMemoryTitle,
          text: l.tasksIntroMemoryText,
        ),
        TasksIntroPoint(
          image: 'assets/images/glyphs/hourglass.png',
          title: l.tasksIntroDeadlineTitle,
          text: l.tasksIntroDeadlineText,
        ),
        // Uchtadan ko'p emas — oyna telefon ekraniga surilmasdan sig'sin. Bosqichlar
        // qatori yo'q bo'lsa (vazifa yo'q) — uchinchisi to'rt bosqich haqida (ishga
        // bog'lash "+" ko'rsatkichida aytiladi).
        if (stages)
          TasksIntroPoint(
            image: 'assets/images/glyphs/layers.png',
            title: l.tasksIntroStagesTitle,
            text: l.tasksIntroStagesText,
          )
        else
          TasksIntroPoint(
            image: 'assets/images/glyphs/briefcase.png',
            title: l.tasksIntroCaseTitle,
            text: l.tasksIntroCaseText,
          ),
      ],
    );
  }
}

/// Oynadagi bitta foyda: ko'k panel ustida oq shaffof kapsula — chapda oq
/// glif, o'ngda qalin nom va bir-ikki gap izoh. Bosilmaydi (tugma emas).
/// Hech narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi.
class TasksIntroPoint extends StatelessWidget {
  const TasksIntroPoint({super.key, required this.image, required this.title, required this.text});

  final String image;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: on.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on.withValues(alpha: 0.18)),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 14, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: TintedGlyph(image: image, size: 28, color: on),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FitText(
                      title,
                      minScale: 0.6,
                      style: theme.textTheme.titleSmall!.copyWith(color: on, fontWeight: FontWeight.w700, height: 1.25),
                    ),
                    const SizedBox(height: 3),
                    FitText(
                      text,
                      minScale: 0.6,
                      style: theme.textTheme.bodySmall!.copyWith(color: on.withValues(alpha: 0.86), height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
