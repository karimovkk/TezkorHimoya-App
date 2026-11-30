import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/account_deletion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';

import 'package:tezkor_himoya_app/features/profile/logic/presence_settings_controller.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_status.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/app_version_footer.dart';

/// «Sozlamalar» (2026-11-24, egasi: "mijozga ham, advokatga ham burger menu
/// ichida hammasi bor, lekin «Sozlamalar» degan qismi — o'sha qismini ham
/// qil"): yon menyudagi «Sozlamalar» qatoridan ochiladi (`/settings`, ildiz
/// navigatorida, pastki menyusiz). Hamma kirgan rol uchun (tasdiqlanmagan
/// advokat ham).
///
/// "Shablon" ko'rinish yo'q (2026-11-24 dizayn qoidalari — kulrang KATTA HARF
/// sarlavhalar va oddiy qatorlar emas):
/// - tepada ko'k bosh (yon menyu gradienti, xira TH qalqoni): "orqaga", oq
///   tishli g'ildirak glifi (kirishda bir marta buriladi), "Sozlamalar" va
///   bitta gap;
/// - har guruh — qalin nom va oq karta, qatorlarda fonsiz glif, nom va izoh:
///   **Hisob** — Shaxsiy ma'lumotlar (mijozda `/settings/profile`, advokat va
///   yuristda `/s/profile/edit`), Xavfsizlik (holati: 2FA va ilova qulfi),
///   Tasdiqlash kodlari, Faol sessiyalar; **Ilova** — Til va mavzu (joriy til
///   va mavzu), Xabarnoma sozlamalari; **Huquqiy** — Huquqiy hujjatlar va
///   qizil «Hisobni o'chirish» (2026-11-27, App Store; [showAccountDeletionSheet]);
/// - pastda logo va versiya.
///
/// Bo'limlar ketma-ket yumshoq paydo bo'ladi ("Harakatni kamaytirish"da —
/// darhol). Ko'k bosh surilib ketgach status bar ostida sahifa rangidagi
/// qatlam paydo bo'ladi. Sahifa tarmoqqa so'rov yubormaydi.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _scroll = ScrollController();
  final _heroKey = GlobalKey();

  /// Ko'k bosh status bar ostidan chiqib ketdi.
  final _pastHero = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pastHero.dispose();
    super.dispose();
  }

  void _onScroll() {
    final box = _heroKey.currentContext?.findRenderObject();
    final height = box is RenderBox && box.hasSize ? box.size.height : 0.0;
    final top = MediaQuery.paddingOf(context).top;
    _pastHero.value = height > 0 && _scroll.offset > height - top;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final seller = ref.watch(sessionProvider.select((s) => s.user?.isSeller ?? false));
    final tfaOn = ref.watch(twoFactorStatusProvider.select((s) => s?.enabled ?? false));
    final lockOn = ref.watch(appLockProvider.select((s) => s.lockEnabled));
    final languageName = ref.watch(appLanguageProvider).nativeName(l);
    final themeName = switch (ref.watch(themeModeProvider)) {
      ThemeMode.light => l.profileThemeLight,
      ThemeMode.dark => l.profileThemeDark,
      ThemeMode.system => l.profileThemeSystem,
    };
    final top = MediaQuery.paddingOf(context).top;
    final presence = ref.watch(presenceSettingsProvider).value;

    SettingsRow row(IconData icon, String title, String route, {String? subtitle, Key? key}) => SettingsRow(
      key: key ?? ValueKey('settings-row-$route'),
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: () => openRoute(context, route),
    );

    final groups = <(String, List<Widget>)>[
      (
        l.settingsHubGroupAccount,
        [
          row(
            AppIcons.person,
            l.profileMenuPersonal,
            seller ? Routes.sellerProfileEdit : Routes.settingsProfile,
            subtitle: l.settingsHubPersonalHint,
          ),
          // Holati izohda: 2FA va ilova qulfi; ikkalasi o'chiq bo'lsa — ogohlantiruvchi qalqon.
          row(
            tfaOn || lockOn ? AppIcons.shieldCheck : AppIcons.shieldWarning,
            l.securityTitle,
            Routes.settingsSecurity,
            subtitle: switch ((tfaOn, lockOn)) {
              (true, true) => l.securityStatusBoth,
              (true, false) => l.securityStatusTfa,
              (false, true) => l.securityStatusLock,
              (false, false) => l.securityStatusOff,
            },
          ),
          row(AppIcons.sms, l.profileMenuOtpChannel, Routes.settingsOtpChannel, subtitle: l.settingsHubOtpHint),
          row(AppIcons.devices, l.profileMenuSessions, Routes.settingsSessions, subtitle: l.settingsHubSessionsHint),
          // Onlayn holatim (MD 2026-11-26 §9): server qiymati o'qilgandagina.
          if (presence != null)
            SettingsSwitchRow(
              key: const ValueKey('settings-presence'),
              icon: presence ? AppIcons.visibility : AppIcons.visibilityOff,
              title: l.settingsHubPresence,
              subtitle: presence ? l.settingsHubPresenceOn : l.settingsHubPresenceOff,
              value: presence,
              onChanged: (v) async {
                final ok = await ref.read(presenceSettingsProvider.notifier).setVisible(v);
                if (!ok && context.mounted) showSnack(context, l.settingsHubPresenceFailed);
              },
            ),
        ],
      ),
      (
        l.settingsHubGroupApp,
        [
          row(
            AppIcons.language,
            l.profileMenuLanguage,
            Routes.settingsLanguage,
            subtitle: '$languageName · $themeName',
          ),
          row(
            AppIcons.notifications,
            l.profileMenuNotifications,
            Routes.settingsNotifications,
            subtitle: l.settingsHubNotificationsHint,
          ),
        ],
      ),
      (
        l.settingsHubGroupLegal,
        [
          row(AppIcons.policy, l.profileMenuLegal, Routes.settingsLegal, subtitle: l.settingsHubLegalHint),
          // App Store 5.1.1(v): hamma rolda (2026-11-27).
          SettingsRow(
            key: const ValueKey('settings-delete-account'),
            icon: AppIcons.delete,
            title: l.profileDataDeleteButton,
            subtitle: l.profileDataDeleteText,
            destructive: true,
            onTap: () => showAccountDeletionSheet(context),
          ),
        ],
      ),
    ];

    // Bo'limlar ketma-ket paydo bo'ladi (60 ms oraliq); ko'k boshdan keyingilari chetlardan 16 pt ichkarida.
    Widget item(int i, Widget child) => FadeSlideIn(
      delay: Duration(milliseconds: 60 * i),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child),
    );

    return Scaffold(
      body: Stack(
        children: [
          ListView(
            controller: _scroll,
            padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
            children: [
              FadeSlideIn(child: SettingsHero(key: _heroKey)),
              for (final (i, (title, rows)) in groups.indexed) ...[
                const SizedBox(height: 22),
                item(i + 1, SettingsGroup(title: title, children: rows)),
              ],
              const SizedBox(height: 30),
              item(groups.length + 1, const AppVersionFooter()),
            ],
          ),
          // Status bar osti: ko'k bosh surilib ketgach — sahifa rangidagi qatlam (soat va belgilar o'qilsin).
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top,
            child: ValueListenableBuilder<bool>(
              valueListenable: _pastHero,
              builder: (context, past, _) => past
                  ? AnnotatedRegion<SystemUiOverlayStyle>(
                      value: theme.brightness == Brightness.dark
                          ? SystemUiOverlayStyle.light
                          : SystemUiOverlayStyle.dark,
                      child: ColoredBox(color: theme.scaffoldBackgroundColor),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sahifa boshi: ekran tepasidan boshlanuvchi ko'k panel (yon menyu
/// gradienti, pastki burchaklari 28, ortida xira TH qalqoni), "orqaga" (oq),
/// o'rtada oq tishli g'ildirak ([SettingsGear]), "Sozlamalar" va bitta gap.
/// Status bar oq.
class SettingsHero extends StatelessWidget {
  const SettingsHero({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppColors.menuGradient(cs),
            ),
          ),
          child: Stack(
            children: [
              // Bezak: yon menyudagidek logo qalqoni — oq, juda xira, o'ngdan chiqib turadi.
              PositionedDirectional(
                top: top - 30,
                end: -120,
                child: ExcludeSemantics(
                  child: Image.asset(
                    'assets/images/logo/mark_dark.png',
                    width: 300,
                    color: on.withValues(alpha: 0.07),
                    colorBlendMode: BlendMode.srcIn,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(4, top + 4, 4, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: BackButton(color: on),
                    ),
                    const SizedBox(height: 2),
                    const Center(child: SettingsGear()),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Semantics(
                        header: true,
                        child: FitText(
                          l.settingsHubTitle,
                          textAlign: TextAlign.center,
                          minScale: 0.6,
                          style: theme.textTheme.headlineSmall!.copyWith(color: on, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: FitText(
                        l.settingsHubLead,
                        textAlign: TextAlign.center,
                        minScale: 0.7,
                        style: theme.textTheme.bodyMedium!.copyWith(color: on.withValues(alpha: 0.86), height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Oq tishli g'ildirak glifi (fonsiz): sahifa ochilganda bir marta yumshoq
/// buriladi va kattalashib chiqadi (0,9 s), keyin harakatsiz — kadr
/// so'ralmaydi; "Harakatni kamaytirish"da darhol joyida.
class SettingsGear extends StatelessWidget {
  const SettingsGear({super.key, this.size = 64});

  final double size;

  static const turn = Duration(milliseconds: 900);

  @override
  Widget build(BuildContext context) {
    final on = Theme.of(context).colorScheme.onPrimary;
    final path = AppGlyphs.of(AppIcons.settings);
    final glyph = ExcludeSemantics(
      child: path == null
          ? Icon(AppIcons.settings, size: size, color: on)
          : Image.asset(
              path,
              width: size,
              height: size,
              color: on,
              colorBlendMode: BlendMode.srcIn,
              filterQuality: FilterQuality.medium,
            ),
    );
    if (reduceMotionOf(context)) return glyph;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: turn,
      curve: Curves.easeOutCubic,
      child: glyph,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.rotate(
          // Olti tishli g'ildirak: 60° burilish — oxirida yana o'z ko'rinishida.
          angle: (t - 1) * 1.0472,
          child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
        ),
      ),
    );
  }
}

/// Sozlamalar guruhi: qalin nom (kulrang katta harf emas) va bitta oq karta,
/// qatorlar orasida ingichka chiziq (glifdan keyin boshlanadi).
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 10),
          child: Semantics(
            header: true,
            child: FitText(
              title,
              minScale: 0.7,
              style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700, color: cs.onSurface),
            ),
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, indent: 66, color: cs.outlineVariant.withValues(alpha: 0.6)),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Sozlamalar qatori: fonsiz glif (brend ko'ki), nom, ostida izoh yoki holat
/// va "›". Nom va izoh "…" bilan kesilmaydi (katta matnda o'raladi, eng uzun
/// so'z sig'magudek bo'lsa shrift biroz kichrayadi); bosiladigan joy ≥ 64 pt.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  /// Qaytarib bo'lmaydigan amal (hisobni o'chirish): belgi va nom qizil.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sub = subtitle;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
          child: Row(
            children: [
              IconTile(icon: icon, size: 40, color: destructive ? cs.error : null),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      title,
                      minScale: 0.7,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w600,
                        color: destructive ? cs.error : cs.onSurface,
                      ),
                    ),
                    if (sub != null && sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      FitText(
                        sub,
                        minScale: 0.7,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kalitli qator ([SettingsRow] o'lchamida): glif, nom, holat izohi va o'ngda tizim kaliti
/// (iPhone'da — iOS kaliti). Butun qator bosiladi.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
            child: Row(
              children: [
                IconTile(icon: icon, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        title,
                        minScale: 0.7,
                        style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600, color: cs.onSurface),
                      ),
                      const SizedBox(height: 2),
                      FitText(
                        subtitle,
                        minScale: 0.7,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
