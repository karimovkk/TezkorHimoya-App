import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_robot.dart';

/// Ko'rsatkichning bitta qadami: nishon ([locate] — vidjetning o'zi, masalan
/// "+" tugmasi yoki bosqichlar qatori; har safar qaytadan topiladi) va
/// robotning gapi ([text]).
class TasksCoachStep {
  const TasksCoachStep(this.locate, this.text);

  /// Nishon vidjetining konteksti (sahifada yo'q — null).
  final BuildContext? Function() locate;
  final String text;

  /// Nishon sahifada bormi (masalan, vazifa yo'q — bosqichlar qatori yo'q).
  bool get available => locate() != null;

  /// Nishonning ekrandagi o'rni (o'lchab bo'lmasa — null).
  Rect? measure() {
    final box = locate()?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}

/// Nishonni qo'li bilan ko'rsatib turgan robot (mijoz bosh sahifasi
/// tanishtiruvidagi yo'ldosh bilan bir xil): strelka barmoq uchidan chiqadi.
class TasksRobotCompanion extends CoachCompanion {
  const TasksRobotCompanion({this.width = 112});

  final double width;

  RobotLayout get _layout => RobotLayout(width);

  @override
  Size get size => Size(width, _layout.height);

  @override
  Widget build(BuildContext context, {required Offset aim, required double appear}) =>
      TourRobot(width: width, gesture: RobotGesture.point, aim: aim, appear: appear);

  /// Barmoq uchidan biroz oldinda — "turtish" harakati strelkaga tegmasin.
  @override
  Offset tip(Offset aim) => _layout.tip(aim) + _layout.dirTo(aim) * 8;

  @override
  Offset? leave(Offset aim) => _layout.dirTo(aim);
}

/// "Vazifalarim" ko'rsatkichlari (mijoz bosh sahifasi tanishtiruvi naqshida):
/// har qadamda ekran xiralashadi, nishon atrofida teshik, robot uni qo'li
/// bilan ko'rsatadi va tushuntiradi; pastda oq "Keyingisi" / oxirida
/// "Tushunarli". Chapga surish — keyingi qadam, o'ngga — oldingisi; birinchi
/// qadamda tizim "orqaga"si — tugatadi. Nishon yo'q qadam (masalan, vazifa
/// hali yo'q — bosqichlar qatori ham yo'q) o'tkazib yuboriladi. Sahifadagi
/// nishon ekranda yetarli joy bilan ko'rinmasa — sahifa unga suriladi.
/// Qadamlar orasida sahifa yopilsa (ustida boshqa ekran) — to'xtaydi.
/// "Harakatni kamaytirish"da hammasi darhol.
Future<void> runTasksCoach(BuildContext context, List<TasksCoachStep> all) async {
  final steps = all.where((s) => s.available).toList();
  if (steps.isEmpty) return;
  final l = AppLocalizations.of(context);
  final reduce = reduceMotionOf(context);
  final bottomInset = MediaQuery.paddingOf(context).bottom;
  const companion = TasksRobotCompanion();
  var i = 0;
  while (i >= 0 && i < steps.length) {
    final step = steps[i];
    final last = i == steps.length - 1;
    final action = last ? l.tasksIntroDone : l.tasksIntroNext;
    final back = i > 0 ? l.commonBack : null;
    final rect = await _reveal(
      step,
      reduce: reduce,
      room: (ctx, media) => CoachMarkMetrics.of(
        ctx,
        media: media,
        text: step.text,
        action: action,
        back: back,
        backButton: false,
        steps: steps.length,
        bottomInset: bottomInset,
      ).roomBelow(companion),
    );
    if (!context.mounted) return;
    // Nishon o'lchanmadi (sahifa qayta qurildi) — keyingi qadamga.
    if (rect == null) {
      i++;
      continue;
    }
    // Ustida boshqa ekran ochildi — ko'rsatkich o'sha ekran ustida chizilmasin.
    if (!TickerMode.getValuesNotifier(context).value.enabled) return;
    final r = await showCoachMark(
      context,
      target: rect,
      text: step.text,
      action: action,
      back: back,
      backButton: false,
      step: i,
      steps: steps.length,
      companion: companion,
      bottomInset: bottomInset,
    );
    if (!context.mounted) return;
    switch (r) {
      case CoachMarkResult.next:
        i++;
      case CoachMarkResult.back:
        i--;
      case CoachMarkResult.skip:
        i = -1;
    }
  }
}

/// Butun ekran o'lchami, chetlari va matn kattaligi — ko'rsatkich ochiladigan
/// ildiz navigatordan.
MediaQueryData _rootMedia(BuildContext context) {
  final root = Navigator.of(context, rootNavigator: true).context;
  return root.getInheritedWidgetOfExactType<MediaQuery>()?.data ?? MediaQueryData.fromView(View.of(context));
}

/// Nishonni ekranga chiqaradi: ostida strelka, robot, matn va tugmalar uchun
/// joy ([room]) qoladigan qilib sahifa suriladi; nishonning ekrandagi o'rni.
Future<Rect?> _reveal(
  TasksCoachStep step, {
  required bool reduce,
  required double Function(BuildContext context, MediaQueryData media) room,
}) async {
  final ctx = step.locate();
  if (ctx == null) return null;
  // O'lchov oxirgi joylashuvdan: oldingi oyna yopilib, sahifa qayta chizilsin.
  await SchedulerBinding.instance.endOfFrame;
  if (!ctx.mounted) return null;
  var rect = step.measure();
  if (rect == null) return null;
  final scrollable = Scrollable.maybeOf(ctx);
  if (scrollable == null) return rect;
  final pos = scrollable.position;
  final media = _rootMedia(ctx);
  final top = media.padding.top + kToolbarHeight + 8;
  // Nishon (teshik — 8 pt kengroq) ostida: strelka, robot va matn, nuqtalar va tugmalar (+2 pt zaxira).
  final need = 8 + room(ctx, media) + 2;
  var delta = 0.0;
  if (rect.bottom + need > media.size.height) delta = rect.bottom + need - media.size.height;
  if (rect.top - delta < top) delta = rect.top - top;
  final to = (pos.pixels + delta).clamp(pos.minScrollExtent, pos.maxScrollExtent).toDouble();
  if ((to - pos.pixels).abs() > 1) {
    if (reduce) {
      pos.jumpTo(to);
    } else {
      await pos.animateTo(to, duration: const Duration(milliseconds: 420), curve: Curves.easeInOutCubic);
    }
    // Surilishning oxirgi kadri joylashib bo'lgach o'lchanadi (aks holda teshik siljiydi).
    await SchedulerBinding.instance.endOfFrame;
    rect = step.measure();
  }
  return rect;
}
