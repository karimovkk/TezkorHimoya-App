import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_robot.dart';

/// Ko'rsatkichdagi robot (mijoz tanishtiruvidagi yordamchining o'zi): matn
/// chap tomonida turib, qo'lini nishonga buradi va ko'rsatadi; strelka
/// barmog'i uchidan, barmoq yo'nalishida chiqadi.
class SellerTourRobot extends CoachCompanion {
  const SellerTourRobot({this.width = 112});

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
