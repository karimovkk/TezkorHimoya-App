import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/auth/ui/widgets/step_progress.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/smooth_size.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/step_switcher.dart';

/// Qadamli oqimlar sahifasi: ro'yxatdan o'tish va parolni tiklash.
///
/// - **Tepada:** orqaga tugmasi, o'rtada qadamlar ko'rsatkichi, o'ngda "2/4"
///   hisobi. Ular har qadamda bir xil joyda turadi.
/// - **O'rtada:** qadam mazmuni ([StepSwitcher]). Har qadam tepadan, bir xil
///   balandlikdan boshlanadi va kerak bo'lsa aylanadi (scroll).
/// - **Pastda:** asosiy tugma ekran pastiga mahkamlangan. Klaviatura
///   ochilsa uning ustida turadi. Panel balandligi o'zgarsa silliq
///   o'zgaradi ("Harakatni kamaytirish"da — darhol).
///
/// Tizimning "orqaga" tugmasi va iOS'dagi suring ham [onBack] ni chaqiradi:
/// oqim ichida oldingi qadamga qaytiladi.
class AuthFlowScaffold extends StatelessWidget {
  const AuthFlowScaffold({
    super.key,
    required this.stepKey,
    required this.forward,
    required this.child,
    this.step,
    this.total,
    this.onBack,
    this.canPop = false,
    this.bottom,
  });

  /// Har qadam o'tishida yangi qiymat ([StepSwitcher.stepKey]).
  final Object stepKey;
  final bool forward;

  /// Qadam mazmuni (aylantirishni sahifa o'zi qo'shadi).
  final Widget child;

  /// Ikkalasi berilsa — qadamlar ko'rsatkichi va hisob; null — yashirin
  /// (masalan, yakuniy "tayyor" holat).
  final int? step;
  final int? total;

  /// null — orqaga tugmasi yo'q.
  final VoidCallback? onBack;

  /// true — oqimning birinchi qadami: tizim "orqaga"si sahifani yopadi.
  final bool canPop;

  /// Pastga mahkamlangan panel (asosiy tugma va izoh). null — panel yo'q.
  final Widget? bottom;

  static const _maxWidth = 440.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final showSteps = step != null && total != null;
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack?.call();
      },
      child: Scaffold(
        backgroundColor: cs.surface,
        appBar: AppBar(
          backgroundColor: cs.surface,
          automaticallyImplyLeading: false,
          leading: onBack == null ? null : BackButton(onPressed: onBack),
          centerTitle: true,
          title: showSteps ? StepProgress(step: step!, total: total!) : null,
          actions: [
            if (showSteps)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 20),
                child: Center(
                  child: Text(
                    '$step/$total',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: StepSwitcher(
                  stepKey: stepKey,
                  forward: forward,
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _maxWidth),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
              SmoothSize(
                duration: const Duration(milliseconds: 260),
                alignment: Alignment.center,
                child: bottom == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: _maxWidth),
                            child: bottom,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
