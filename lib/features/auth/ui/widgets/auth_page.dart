import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';

/// Kirish bo'limining oddiy sahifasi (2FA, "so'rov yuborildi", xodim):
/// oq fon, AppBar'da orqaga tugmasi, belgi ([badge]), sarlavha, izoh va
/// kontent. Qadamli oqimlar (ro'yxatdan o'tish, parolni tiklash) —
/// `AuthFlowScaffold`.
///
/// Kontent tepadan boshlanadi (kod kiritiladigan sahifada klaviatura uni
/// yopmaydi). [centered] — maydonsiz holat sahifalari ekran o'rtasida.
///
/// Animatsiya yumshoq va bir marta: belgi o'zi "kattalashib" chiqadi,
/// sarlavha, izoh va kontent ketma-ket pastdan ko'tarilib paydo bo'ladi.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.children,
    this.onBack,
    this.badge,
    this.title,
    this.subtitle,
    this.formKey,
    this.centered = false,
    this.bottom,
  });

  /// null — orqaga tugmasi yo'q (masalan, "Parol yangilandi").
  final VoidCallback? onBack;

  final Widget? badge;
  final String? title;
  final String? subtitle;
  final List<Widget> children;

  /// Berilsa, kontent shu `Form` ichida.
  final GlobalKey<FormState>? formKey;

  /// Kontent ekranning o'rtasida (maydonsiz holat sahifalari uchun).
  final bool centered;

  /// Pastga mahkamlangan asosiy tugma (klaviatura ochilsa uning ustida) —
  /// qadamli oqimlardagidek.
  final Widget? bottom;

  /// Belgidan sarlavhagacha: holat belgisining shaffof hoshiyasi hisobga
  /// olinadi (belgi joyning ~70 %i) — belgi sarlavhadan "uzilib" qolmasin.
  static double gapBelow(Widget badge) => switch (badge) {
    IconBadge(:final size) => IconBadge.gapBelow(size),
    _ => 18,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (badge != null) ...[Center(child: badge), SizedBox(height: gapBelow(badge!))],
        if (title != null)
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: Text(
              title!,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
          ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: Text(
              subtitle!,
              style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ),
        ],
        if (title != null || subtitle != null) const SizedBox(height: 26),
        FadeSlideIn(
          delay: const Duration(milliseconds: 150),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ],
    );
    if (formKey != null) body = Form(key: formKey, child: body);
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        automaticallyImplyLeading: false,
        leading: onBack == null ? null : BackButton(onPressed: onBack),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Align(
                alignment: centered ? Alignment.center : Alignment.topCenter,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: body),
                ),
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: Center(
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: bottom),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
