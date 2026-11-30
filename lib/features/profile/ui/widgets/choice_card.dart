import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/motion.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/radio_dot.dart';

/// Tanlov kartasi (kod kanali, 2FA usuli): belgi, nom (yonida ixtiyoriy
/// belgilar), qisqa izoh va o'ngda tanlov doirasi — yoki [action] bo'lsa
/// "›" (bosilsa darhol amal). Tanlanganda ko'k chegara va och ko'k fon.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.badges = const [],
    this.selected = false,
    this.action = false,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Nom yonidagi kichik belgilar (masalan, "Joriy", "Tavsiya etiladi").
  final List<Widget> badges;
  final bool selected;

  /// true — tanlov emas, amal: o'ngda "›".
  final bool action;

  /// Amal bajarilmoqda: "›" o'rnida aylana.
  final bool busy;

  /// null — bosib bo'lmaydi.
  final VoidCallback? onTap;

  static const _radius = BorderRadius.all(Radius.circular(18));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = onTap != null || busy;
    final Widget trailing = busy
        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
        : action
            ? Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant)
            : RadioDot(selected: selected);
    return Semantics(
      button: true,
      selected: action ? null : selected,
      inMutuallyExclusiveGroup: !action,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: AnimatedContainer(
          duration: motionOf(context, const Duration(milliseconds: 200)),
          curve: Curves.ease,
          decoration: BoxDecoration(
            color: selected
                ? cs.primary.withValues(alpha: dark ? 0.14 : 0.06)
                : (dark ? cs.surfaceContainerLow : cs.surface),
            borderRadius: _radius,
            border: Border.all(
              color: selected ? cs.primary : (dark ? cs.outlineVariant : cs.outlineVariant.withValues(alpha: 0.9)),
              width: selected ? 1.6 : 1,
            ),
            boxShadow: dark || selected
                ? null
                : [BoxShadow(color: cs.shadow.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: _radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                child: Row(
                  children: [
                    IconTile(icon: icon, size: 44, selected: selected),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [Text(title, style: theme.textTheme.titleSmall), ...badges],
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle!,
                              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    trailing,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
