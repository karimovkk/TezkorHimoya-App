import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart' show CapsuleFilter;

/// Chat papkalari — Telegram'dagi tablar (2026-11-26, egasi: "filterlari ham Telegram dizaynidagidek"): matnli
/// tablar bitta qatorda (sig'masa suriladi), tanlangani ko'k va ostida yumaloq chiziq (silliq ko'chadi), yonida son
/// (o'qilmagan — ko'k, boshqasi — kulrang kapsulada); pastda butun en bo'ylab ingichka chiziq.
class ChatFolderTabs<T> extends StatelessWidget {
  const ChatFolderTabs({super.key, required this.items, required this.value, required this.onChanged, this.hotValue});

  final List<CapsuleFilter<T>> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// Soni ko'k ko'rsatiladigan tab (o'qilmaganlar).
  final T? hotValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final duration = motionDurationOf(context, const Duration(milliseconds: 220));
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7), width: 0.6)),
      ),
      // O'ng chet so'nadi — keyingi tab borligi bilinib turadi (oxirida tilim qolmaydi).
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(
          colors: [Colors.black, Colors.black, Colors.transparent],
          stops: [0, 0.9, 1],
        ).createShader(r),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(left: 8, right: 32),
          child: Row(
            children: [
              for (final it in items)
                _Tab(
                  key: ValueKey('chat-tab-${it.value}'),
                  label: it.label,
                  count: it.count,
                  selected: it.value == value,
                  hot: it.value == hotValue,
                  duration: duration,
                  onTap: () => onChanged(it.value),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.hot,
    required this.duration,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final bool hot;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = selected ? cs.primary : cs.onSurfaceVariant;
    final n = count;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700, color: color),
                      child: Text(label, maxLines: 1),
                    ),
                    if (n != null && n > 0) ...[
                      const SizedBox(width: 6),
                      AnimatedContainer(
                        duration: duration,
                        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: hot || selected ? cs.primary : cs.onSurfaceVariant.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          n > 99 ? '99+' : '$n',
                          style: theme.textTheme.labelSmall!.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  height: 3,
                  width: selected ? 28 : 0,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
