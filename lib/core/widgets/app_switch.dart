import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors, CupertinoSwitch;
import 'package:material_ui/material_ui.dart';

/// Ilovaning yagona on/off almashtirgichi (2026-11-28, egasi: "hamma joyda on/off — iOS'da faqat yashil iOS
/// switch, ko'k ishlatilmasin"): iOS'da tizimning o'z almashtirgichi (`CupertinoSwitch`, yashil `systemGreen` —
/// iPhone Sozlamalaridagidek), Android'da — temadagi Material `Switch` (avvalgidek).
///
/// [shrinkWrap] — Material'da teginish maydoni almashtirgich o'lchamida (qator o'zi ≥ 48 pt bo'lsa).
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged, this.shrinkWrap = false});

  final bool value;

  /// null — nofaol.
  final ValueChanged<bool>? onChanged;
  final bool shrinkWrap;

  /// iPhone (va Mac) — tizim almashtirgichi.
  static bool cupertinoOf(BuildContext context) {
    final p = Theme.of(context).platform;
    return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
  }

  @override
  Widget build(BuildContext context) {
    if (cupertinoOf(context)) {
      return CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: CupertinoColors.systemGreen);
    }
    return Switch(
      value: value,
      onChanged: onChanged,
      materialTapTargetSize: shrinkWrap ? MaterialTapTargetSize.shrinkWrap : null,
    );
  }
}
