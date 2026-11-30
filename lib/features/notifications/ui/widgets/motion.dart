import 'package:material_ui/material_ui.dart';

/// Holat almashish animatsiyasi davomiyligi. "Harakatni kamaytirish"
/// yoqilgan bo'lsa — 0 (darhol).
Duration motionOf(BuildContext context, [Duration duration = const Duration(milliseconds: 220)]) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
