import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/screen_privacy_scope.dart';

/// Maxfiy matn (hujjat namunasi): faqat ekran himoyasi yoqilganda
/// ko'rsatiladi. Yuqorida [ScreenPrivacyScope] bo'lishi shart.
///
/// - Himoya tasdiqlanmaguncha (~1 kadr) matn joyini egallab turadi, lekin
///   chizilmaydi, bosilmaydi va ekran o'quvchiga berilmaydi — sakrash yo'q.
/// - Ekran yozilayotgan yoki uzatilayotgan paytda (iOS) — matn o'rnida
///   tushuntirish (qulf belgisi); yozuv to'xtasa — matn qaytadi.
/// - Himoyani yoqib bo'lmasa — matn ko'rsatilmaydi, "Qayta urinish".
class ProtectedContent extends ConsumerWidget {
  const ProtectedContent({super.key, required this.child});

  final Widget child;

  /// Tushuntirish uchun eng kichik balandlik.
  static const noticeMinHeight = 180.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    assert(ScreenPrivacyScope.isIn(context), 'ProtectedContent ScreenPrivacyScope ichida bo\'lishi kerak');
    final s = ref.watch(screenPrivacyProvider);
    final l = AppLocalizations.of(context);
    if (s.captured) {
      return _Covered(
        notice: _Notice(title: l.screenPrivacyCapturedTitle, text: l.screenPrivacyCapturedText),
        child: child,
      );
    }
    if (s.failed && ScreenPrivacyController.failClosed) {
      return _Covered(
        notice: _Notice(
          title: l.screenPrivacyFailedTitle,
          text: l.screenPrivacyFailedText,
          onRetry: ref.read(screenPrivacyProvider.notifier).retry,
        ),
        child: child,
      );
    }
    if (!s.reveal) return _hidden(child);
    return child;
  }
}

/// Joyni saqlaydi, lekin chizmaydi, bosilmaydi, ekran o'quvchiga berilmaydi.
Widget _hidden(Widget child) =>
    Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: child);

/// Yashirin matn ustida (tepasida) tushuntirish: balandlik — matn va
/// tushuntirishdan kattasi (kamida [ProtectedContent.noticeMinHeight]).
class _Covered extends StatelessWidget {
  const _Covered({required this.notice, required this.child});

  final Widget notice;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      _hidden(child),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: ProtectedContent.noticeMinHeight),
        child: Center(heightFactor: 1, child: notice),
      ),
    ],
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.text, this.onRetry});

  final String title;
  final String text;
  final VoidCallback? onRetry;

  static const _badge = 52.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IconBadge(icon: AppIcons.duoLock, size: _badge),
          SizedBox(height: IconBadge.gapBelow(_badge, 12)),
          Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(AppIcons.refresh, size: 18),
              label: Text(l.commonRetry),
            ),
          ],
        ],
      ),
    );
  }
}
