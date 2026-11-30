import 'package:material_ui/material_ui.dart';

/// Tanishtiruv roboti bo'laklari (2026-11-17, ChatGPT'da loyiha ranglarida —
/// oq keramika, qora-kulrang, brend ko'ki — yasalgan 3D render; manba
/// `design/tour/robot_*_chatgpt.png`). Shaffof fonli PNG, chetlari kesilgan.
/// Robotni [TourRobot] jonlantiradi. (Avvalgi qalqon maskoti "bolalarcha"
/// deb rad etilgan — `design/tour/rad_etilgan/`.)
abstract final class TourArt {
  static const _dir = 'assets/images/tour';

  /// Bosh (visor bo'sh — ko'zlarni ilova chizadi), 523 × 410.
  static const robotHead = '$_dir/robot_head.png';
  static const robotHeadAspect = 523 / 410;

  /// Visor (qora shisha) — bosh rasmiga nisbatan; ko'zlar shu ichida.
  static const robotVisor = Rect.fromLTRB(0.19, 0.36, 0.86, 0.88);

  /// Tana (ko'ksida qalqon, tagida ko'k nur), 408 × 520.
  static const robotBody = '$_dir/robot_body.png';
  static const robotBodyAspect = 408 / 520;

  /// O'ng qo'l — ochiq kaft, barmoqlar tepaga, 214 × 300 (chap qo'l — ko'zgusi).
  static const robotHand = '$_dir/robot_hand.png';
  static const robotHandAspect = 214 / 300;

  /// O'ng qo'l — "tushuntirish": kaft yuqoriga ochiq, barmoqlar o'ngga, 340 × 210
  /// (chap qo'l — ko'zgusi).
  static const robotPresent = '$_dir/robot_present.png';
  static const robotPresentAspect = 340 / 210;

  /// O'ng qo'l — erkin, barmoqlar biroz bukilib pastga osilgan, 271 × 300.
  static const robotRest = '$_dir/robot_rest.png';
  static const robotRestAspect = 271 / 300;

  /// O'ng qo'l — ko'rsatkich barmog'i o'ngga, 340 × 197; barmoq uchi 98,8 % / 18,3 %.
  static const robotPoint = '$_dir/robot_point.png';
  static const robotPointAspect = 340 / 197;
  static const robotPointTip = Offset(0.988, 0.183);
}
