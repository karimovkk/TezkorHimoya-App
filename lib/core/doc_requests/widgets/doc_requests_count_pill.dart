import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import '../doc_requests_controller.dart';

/// Profil menyusidagi "So'ralgan hujjatlar" qatorining o'ng tomoni: yuborish
/// kerak bo'lgan so'rovlar soni (ko'k kapsula, faqat > 0 da) va "›". Ko'ringanda
/// ro'yxat 30 s dan eski bo'lsa — yangilanadi.
class DocRequestsCountPill extends ConsumerStatefulWidget {
  const DocRequestsCountPill({super.key});

  @override
  ConsumerState<DocRequestsCountPill> createState() => _DocRequestsCountPillState();
}

class _DocRequestsCountPillState extends ConsumerState<DocRequestsCountPill> {
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && !_shown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(docRequestsEnabledProvider)) {
          unawaited(ref.read(incomingDocRequestsProvider.notifier).refreshIfStale(const Duration(seconds: 30)));
        }
      });
    }
    _shown = shown;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final count = ref.watch(docRequestsEnabledProvider) ? ref.watch(incomingPendingCountProvider) : 0;
    final chevron = Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant);
    if (count <= 0) return chevron;
    final label = count > 99 ? '99+' : '$count';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(999)),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 6),
        chevron,
      ],
    );
  }
}
