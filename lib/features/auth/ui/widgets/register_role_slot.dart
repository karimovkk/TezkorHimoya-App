import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/balanced_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/role_picker.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/smooth_size.dart';

/// Ro'yxatdan o'tish formasidagi rol joyi — sarlavha ostida, "Ism" ustida
/// (2026-11-20, foydalanuvchi: «Rolingizni tanlang» o'rniga alohida
/// «Advokat yoki yuristmisiz?»). Hamma standart holatda mijoz bo'lib
/// ro'yxatdan o'tadi; advokat va yurist shu yerdan o'z rolini tanlaydi.
///
/// - **Mijoz:** chegarali karta — bir rangli portfel belgisi (fonsiz; kasb
///   ma'nosida — "tezkor advokat" xizmati belgisi emas), "Advokat yoki
///   yuristmisiz?", ostida "Xizmatlaringizni mijozlarga taklif qiling" va "›".
///   Bosilsa — kasb oynasi.
/// - **Advokat / yurist:** tanlangan karta (ko'k ramka, och fon, soya) —
///   foydalanuvchi bergan illyustratsiya (tor joyda — kasb belgisi), "Advokat
///   hisobi" va "O'zgartirish".
///
/// Holatlar silliq almashadi (o'lcham, ramka, mazmun); "Harakatni
/// kamaytirish"da — darhol. Chapdagi rasm/belgi faqat sarlavha uning yonida
/// bir qatorga sig'sa ko'rsatiladi (tor ekran, katta matnda — matnga joy;
/// ×1,6 dan — doim yo'q); matn so'z o'rtasidan bo'linmaydi.
class RegisterRoleSlot extends StatelessWidget {
  const RegisterRoleSlot({super.key, required this.role, required this.onTap});

  final RegisterRole role;

  /// null — bosib bo'lmaydi (so'rov ketmoqda).
  final VoidCallback? onTap;

  static const _radius = BorderRadius.all(Radius.circular(18));

  /// Shundan tor joyda rasm o'rnida belgi (matnga joy qolsin).
  static const _imageMinWidth = 300.0;

  /// Chapdagi belgi (36) yoki rasm (72) va matngacha oraliq (12).
  static const _iconLead = 36.0 + 12;
  static const _imageLead = 72.0 + 12;

  /// O'ngdagi "›" (20) va matndan oraliq (8).
  static const _chevron = 20.0 + 8;

  /// Hisob nomi: "Advokat hisobi" / "Yurist hisobi" (mijoz — kirish matni).
  static String title(AppLocalizations l, RegisterRole r) => switch (r) {
    RegisterRole.client => l.authProEntryTitle,
    RegisterRole.advocate => l.authProAccountAdvocate,
    RegisterRole.lawyer => l.authProAccountLawyer,
  };

  /// Sarlavha uslubi (o'lchash ham shu bilan).
  static TextStyle titleStyle(ThemeData theme) => (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
    fontWeight: FontWeight.w700,
    color: theme.colorScheme.onSurface,
  );

  /// Chapda nima turadi: rasm (kasb tanlangan va joy keng), belgi yoki hech
  /// narsa — sarlavha uning yonida bir qatorga sig'sagina ([width] — mazmun eni).
  static _Lead _leadFor(BuildContext context, RegisterRole role, String name, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    if (scaler.scale(14) / 14 >= 1.6 || !width.isFinite) return _Lead.none;
    final painter = TextPainter(
      text: TextSpan(text: name, style: DefaultTextStyle.of(context).style.merge(titleStyle(Theme.of(context)))),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final titleWidth = painter.width;
    painter.dispose();
    bool fits(double lead) => titleWidth + 1 <= width - lead - _chevron;
    if (role != RegisterRole.client && width + 26 >= _imageMinWidth && fits(_imageLead)) return _Lead.image;
    return fits(_iconLead) ? _Lead.icon : _Lead.none;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final pro = role != RegisterRole.client;
    final surface = dark ? cs.surfaceContainerLow : cs.surface;
    Duration ms(int v) => reduce ? Duration.zero : Duration(milliseconds: v);
    final name = title(l, role);
    return Semantics(
      button: true,
      enabled: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      label: pro ? name : '$name. ${l.authProEntrySubtitle}',
      hint: pro ? l.authProChange : null,
      child: PressScale(
        enabled: onTap != null,
        child: AnimatedContainer(
          duration: ms(240),
          curve: Curves.ease,
          decoration: BoxDecoration(
            // To'liq rang (shaffof emas): soya fon orqali ko'rinib qolmasin.
            color: pro ? Color.alphaBlend(cs.primary.withValues(alpha: dark ? 0.14 : 0.05), surface) : surface,
            borderRadius: _radius,
            border: Border.all(color: pro ? cs.primary : cs.outlineVariant, width: pro ? 1.8 : 1.2),
            boxShadow: pro && !dark
                ? [BoxShadow(color: cs.primary.withValues(alpha: 0.16), blurRadius: 20, offset: const Offset(0, 8))]
                : const [],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: _radius,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
                    // Karta mazmun bilan birga silliq o'sadi/kichrayadi (ramka ham).
                    child: LayoutBuilder(
                      builder: (context, c) => SmoothSize(
                        duration: const Duration(milliseconds: 280),
                        alignment: AlignmentDirectional.topStart,
                        child: AnimatedSwitcher(
                          duration: ms(260),
                          reverseDuration: ms(140),
                          switchInCurve: Curves.easeOutCubic,
                          layoutBuilder: (current, previous) =>
                              Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                          // Kirayotgani — paydo bo'ladi va biroz kattalashadi, chiqayotgani — so'nadi.
                          transitionBuilder: (child, animation) => FadeTransition(
                            opacity: animation,
                            child: child.key == ValueKey(role)
                                ? ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(animation), child: child)
                                : child,
                          ),
                          child: _SlotContent(
                            key: ValueKey(role),
                            role: role,
                            title: name,
                            lead: _leadFor(context, role, name, c.maxWidth),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chapdagi bezak.
enum _Lead { none, icon, image }

/// Joy mazmuni: chapda rasm yoki belgi, o'rtada matn, o'ngda "›".
class _SlotContent extends StatelessWidget {
  const _SlotContent({super.key, required this.role, required this.title, required this.lead});

  final RegisterRole role;
  final String title;
  final _Lead lead;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final pro = role != RegisterRole.client;
    final Widget? leading = switch (lead) {
      _Lead.none => null,
      // Fonsiz, bir rangli belgi (foydalanuvchi talabi, 2026-11-16): mijoz
      // kirishida — portfel (kasb), kasb tanlanganda — o'sha kasb belgisi.
      _Lead.icon => IconTile(icon: pro ? RolePicker.icon(role) : RolePicker.briefcase, size: 36),
      _Lead.image => TweenAnimationBuilder<double>(
        tween: Tween(begin: reduce ? 1 : 0.85, end: 1),
        duration: reduce ? Duration.zero : const Duration(milliseconds: 360),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Transform.scale(scale: v, child: child),
        child: Image.asset(
          RolePicker.asset(role),
          width: 72,
          height: 54,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    };
    return Row(
      children: [
        if (leading != null) ...[leading, const SizedBox(width: 12)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BalancedText(title, style: RegisterRoleSlot.titleStyle(theme)),
              const SizedBox(height: 2),
              if (pro)
                Text(
                  l.authProChange,
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600, color: cs.primary),
                )
              else
                BalancedText(
                  l.authProEntrySubtitle,
                  style: (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Icon(AppIcons.chevronRight, size: 20, color: pro ? cs.primary : cs.onSurfaceVariant),
      ],
    );
  }
}
