import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/sos/logic/sos_history_controller.dart';

/// Sarlavhadagi "Murojaatlarim" tugmasi (2026-11-23): faqat murojaat bo'lsa
/// chiziladi; ko'k nishonda — yakunlanmagan murojaatlar soni. Ro'yxat
/// yuklanmagan yoki o'qilmagan bo'lsa — yo'q (sahifa o'zgarmaydi).
class SosHistoryButton extends ConsumerWidget {
  const SosHistoryButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(sosHistoryProvider).value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    final active = items.where((r) => !r.isFinished).length;
    final cs = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: AppLocalizations.of(context).sosHistoryTitle,
      onPressed: onTap,
      icon: Badge(
        isLabelVisible: active > 0,
        backgroundColor: cs.primary,
        textColor: cs.onPrimary,
        label: Text('$active', textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)),
        child: const Icon(AppIcons.history),
      ),
    );
  }
}
