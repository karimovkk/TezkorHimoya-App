import 'package:material_ui/material_ui.dart';

/// "Harakatni kamaytirish" yoqilganmi: Android — `disableAnimations`
/// ("Animatsiyalarni o'chirish"), iOS — `reduceMotion` ("Reduce Motion").
/// iOS bu sozlamada `disableAnimations` ni yoqmaydi (Flutter 3.50,
/// `MediaQueryData.disableAnimations` hujjati), shuning uchun ikkalasi ham
/// tekshiriladi.
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);

/// Animatsiya davomiyligi: "Harakatni kamaytirish"da — 0 (darhol).
Duration motionDurationOf(BuildContext context, Duration d) => reduceMotionOf(context) ? Duration.zero : d;
