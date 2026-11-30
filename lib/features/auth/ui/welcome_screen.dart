import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/app_logo.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/language_switch.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/welcome_orbit.dart';

/// Kirmagan foydalanuvchining birinchi sahifasi (2026-11-18, foydalanuvchi
/// qarori: ilovaga kirganda ikki tugma — "Hisob yaratish" va "Kirish"; ko'p
/// foydalanuvchi yangi, shuning uchun asosiysi — "Hisob yaratish").
///
/// - Tepada o'ngda til tanlagich.
/// - O'rtada logo (kirish animatsiyasidan Hero bilan uchib keladi), atrofida
///   imkoniyatlar halqasi ([WelcomeOrbit]), "Tezkor Himoya" yozuvi, sarlavha
///   va izoh.
/// - Pastda "Hisob yaratish" (asosiy) va "Kirish".
///
/// Kirish va ro'yxatdan o'tish shu sahifa ustida ochiladi: tizim "orqaga"si
/// va iOS surishi shu yerga qaytaradi. Joy kam bo'lsa (kichik ekran, katta
/// matn) halqa kichrayadi yoki faqat logo qoladi, matn suriladi — hech narsa
/// toshib ketmaydi.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const _maxWidth = 440.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: cs.surface,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 0),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FadeSlideIn(
                        delay: const Duration(milliseconds: 620),
                        offset: 0,
                        child: const LanguageSwitch(),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _Hero(title: l.authWelcomeTitle, subtitle: l.authWelcomeSubtitle),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: Column(
                      children: [
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 420),
                          offset: 18,
                          child: _WelcomeButton(
                            primary: true,
                            label: l.authCreateAccount,
                            onPressed: () => context.push(Routes.register),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 500),
                          offset: 18,
                          child: _WelcomeButton(
                            primary: false,
                            label: l.authGoLogin,
                            onPressed: () => context.push(Routes.login),
                          ),
                        ),
                      ],
                    ),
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

/// Logo, halqa, yozuv, sarlavha va izoh. Halqa o'lchami qolgan joyga qarab
/// (matn balandligi joriy shrift o'lchami bilan o'lchanadi).
class _Hero extends StatelessWidget {
  const _Hero({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  static const _pad = 24.0;
  static const _vPad = 12.0;

  /// Halqa — yozuv — sarlavha — izoh oraliqlari va yozuv balandligi.
  static const _gapOrbit = 14.0;
  static const _wordmark = 20.0;
  static const _gapWordmark = 26.0;
  static const _gapTitle = 10.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final titleStyle = theme.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.18,
      letterSpacing: -0.4,
    );
    final subtitleStyle = theme.textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant, height: 1.45);
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth - _pad * 2;
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        double measure(String text, TextStyle? style) {
          final p = TextPainter(
            text: TextSpan(text: text, style: style),
            textAlign: TextAlign.center,
            textDirection: direction,
            textScaler: scaler,
          )..layout(maxWidth: math.max(0, width));
          final h = p.height;
          p.dispose();
          return h;
        }

        // Sarlavha — eng uzun so'zi sig'adigan o'lchamda (FitText), balandligi shu o'lchamda.
        final head = FitText.fit(
          title,
          DefaultTextStyle.of(context).style.merge(titleStyle),
          scaler: scaler,
          direction: direction,
          maxWidth: math.max(0, width),
        ).height;
        final text = head + measure(subtitle, subtitleStyle);
        final free = c.maxHeight - _vPad * 2 - _gapOrbit - _wordmark - _gapWordmark - _gapTitle - text;
        final orbit = math.min(free, math.min(width, 360.0));
        final showOrbit = orbit >= 150;
        final logoHeight = showOrbit ? orbit * 0.29 : free.clamp(52.0, 84.0);
        final logo = Hero(
          tag: BrandHero.mark,
          child: AppLogo(height: logoHeight),
        );
        // Sig'masa (kichik ekran, juda katta matn) — suriladi, pastki chekka
        // yumshoq so'nadi: davomi borligi ko'rinsin.
        final overflows = !showOrbit && free < logoHeight;
        final scroll = SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(_pad, _vPad, _pad, overflows ? 36 : _vPad),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0, c.maxHeight - _vPad * 2)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showOrbit) WelcomeOrbit(size: orbit, center: logo) else logo,
                const SizedBox(height: _gapOrbit),
                const Hero(
                  tag: BrandHero.wordmark,
                  child: AppLogo.wordmark(height: _wordmark),
                ),
                const SizedBox(height: _gapWordmark),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 260),
                  child: Semantics(
                    header: true,
                    child: FitText(title, style: titleStyle ?? const TextStyle(), textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(height: _gapTitle),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 340),
                  child: Text(subtitle, style: subtitleStyle, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        );
        if (!overflows) return scroll;
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cs.surface, cs.surface, cs.surface.withValues(alpha: 0)],
            stops: [0, 1 - math.min(0.2, 28 / math.max(1, rect.height)), 1],
          ).createShader(rect),
          child: scroll,
        );
      },
    );
  }
}

/// To'liq kenglikdagi tugma: nomi joy yetmasa ikki qatorga o'tadi (katta
/// matnda ham "…" bilan kesilmaydi), bosilganda biroz kichrayadi.
class _WelcomeButton extends StatelessWidget {
  const _WelcomeButton({required this.primary, required this.label, required this.onPressed});

  final bool primary;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const size = Size.fromHeight(56);
    const padding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    final text = Text(label, textAlign: TextAlign.center);
    return PressScale(
      child: SizedBox(
        width: double.infinity,
        child: primary
            ? FilledButton(
                style: FilledButton.styleFrom(minimumSize: size, padding: padding),
                onPressed: onPressed,
                child: text,
              )
            : OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: size, padding: padding),
                onPressed: onPressed,
                child: text,
              ),
      ),
    );
  }
}
