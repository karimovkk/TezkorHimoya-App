import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// To'rning oxiridagi "Sahifa qo'shish": chegarali karta, o'rtada ko'k "+" va
/// nom (so'z bo'linmaydi — kerak bo'lsa kichrayadi).
class ScanAddTile extends StatelessWidget {
  const ScanAddTile({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final radius = BorderRadius.circular(16);
    return PressScale(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: cs.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.12 : 0.05),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: cs.primary.withValues(alpha: 0.35), width: 1.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(AppIcons.add, color: cs.onPrimary, size: 24),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FitText(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall!.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
