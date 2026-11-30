import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/bio_labels.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart' show keepHyphenated;
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';

import 'package:tezkor_himoya_app/features/profile/ui/app_lock_pin_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/footnote.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/group_caption.dart';

/// "Xavfsizlik" sahifasidagi "Ilova qulfi" guruhi: PIN-kod bilan qulflash
/// (yoqish/o'chirish), Face ID / Touch ID / barmoq izi bilan kirish,
/// avtomatik qulflash vaqti va PIN-kodni o'zgartirish.
///
/// Qat'iyroq o'zgarish (biometrikani o'chirish, vaqtni qisqartirish) — darhol;
/// qulfni o'chirish va kodni almashtirish — har gal joriy PIN-kod bilan;
/// biometrikani yoqish va vaqtni uzaytirish — 2 daqiqalik ruxsat bilan
/// (bo'lmasa PIN-kod so'raladi). Biometrika sozlamani o'zgartira olmaydi.
class AppLockSection extends ConsumerStatefulWidget {
  const AppLockSection({super.key});

  @override
  ConsumerState<AppLockSection> createState() => _AppLockSectionState();
}

class _AppLockSectionState extends ConsumerState<AppLockSection> {
  late final AppLifecycleListener _life;

  /// Ko'rinadigan qiymat: sahifa yopilgach (kadrdan keyin) holatga tenglashadi (M17).
  late bool _displayOn = ref.read(appLockProvider).lockEnabled;
  bool _pushing = false;
  bool _bioWorking = false;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) unawaited(ref.read(appLockProvider.notifier).refreshBiometrics());
  }

  /// Sahifa yopilgach ko'rinadigan qiymatni holatga tenglashtirish.
  void _syncDisplay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final on = ref.read(appLockProvider).lockEnabled;
      if (on != _displayOn) setState(() => _displayOn = on);
    });
  }

  Future<bool?> _push(String mode) async {
    if (_pushing) return null;
    _pushing = true;
    try {
      final r = await context.push<bool>(Routes.appLockPin(mode));
      // go_router natijani yopilish BOSHIDA beradi — sahifa hali ustida
      // sirpanib tushmoqda. Qatorlar animatsiyasi (M17) va Face ID oynasi
      // sahifa butunlay yopilgach.
      await _routeSettled();
      return r;
    } finally {
      _pushing = false;
    }
  }

  /// Ustidagi PIN-kod sahifasi yopilish animatsiyasi tugaguncha (zaxira — 2 s).
  Future<void> _routeSettled() async {
    await AppLockPinScreen.settled().timeout(const Duration(seconds: 2), onTimeout: () {});
  }

  Future<void> _toggleLock() async {
    final s = ref.read(appLockProvider);
    if (s.phase == AppLockPhase.checking || s.phase == AppLockPhase.idle || _pushing) return;
    final l = AppLocalizations.of(context);
    if (!s.lockEnabled) {
      await _push('create');
      if (mounted) _syncDisplay();
      return;
    }
    final ok = await _push('off');
    if (!mounted) return;
    _syncDisplay();
    if (ok == true) showSnack(context, l.securityLockOffDone);
  }

  Future<void> _toggleBio(bool on) async {
    if (_bioWorking) return;
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(appLockProvider.notifier);
    final texts = bioEnableTexts(l, ref.read(appLockProvider).bio.kind);
    setState(() => _bioWorking = true);
    try {
      if (!on) {
        final r = await ctrl.setBiometric(false, texts);
        if (mounted && r != LockOpResult.ok) showSnack(context, l.securitySaveFailed);
        return;
      }
      var r = await ctrl.setBiometric(true, texts);
      if (r == LockOpResult.needsPin && mounted) {
        setState(() => _bioWorking = false);
        final ok = await _push('verify');
        if (ok != true || !mounted) return;
        setState(() => _bioWorking = true);
        r = await ctrl.setBiometric(true, texts);
      }
      if (!mounted) return;
      switch (r) {
        case LockOpResult.ok || LockOpResult.cancelled || LockOpResult.needsPin:
          break;
        case LockOpResult.lockedOut:
          showSnack(context, l.securityBioLocked(bioName(l, ref.read(appLockProvider).bio.kind)));
        case LockOpResult.failed:
          showSnack(context, l.securityBioEnableFailed);
        case LockOpResult.unavailable:
          await ctrl.refreshBiometrics();
          // Qator o'zgarmagan bo'lsa (biometrika "tayyor"), sababi ko'rinmaydi — xabar.
          if (mounted && ref.read(appLockProvider).bio.ready) showSnack(context, l.securityBioEnableFailed);
      }
    } finally {
      if (mounted) setState(() => _bioWorking = false);
    }
  }

  Future<void> _pickDelay() async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(appLockProvider.notifier);
    final current = ref.read(appLockProvider).settings?.delaySec ?? kDefaultDelaySec;
    final picked = await showSelectSheet<int>(
      context,
      title: l.securityAutoLockSheet,
      selected: current,
      options: [
        for (final sec in kLockDelays)
          SelectOption(
            value: sec,
            label: sec == 0 ? l.securityAutoLockNow : l.securityAutoLockMinutes(sec ~/ 60),
            subtitle: sec == 0 ? l.securityAutoLockNowHint : null,
          ),
      ],
    );
    if (picked == null || !mounted || picked == current) return;
    var r = await ctrl.setDelay(picked);
    if (r == LockOpResult.needsPin && mounted) {
      final ok = await _push('verify');
      if (ok != true || !mounted) return;
      r = await ctrl.setDelay(picked);
    }
    if (mounted && r == LockOpResult.failed) showSnack(context, l.securitySaveFailed);
  }

  String _delayLabel(AppLocalizations l, int sec) =>
      sec == 0 ? l.securityAutoLockNow : l.securityAutoLockMinutes(((sec + 59) ~/ 60).clamp(1, 60));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(appLockProvider);
    final cs = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final pending = s.phase == AppLockPhase.checking || s.phase == AppLockPhase.idle;
    // Sahifa ochiq bo'lmaganda (yuklanish, boshqa o'zgarish) — darhol tenglashadi.
    ref.listen(appLockProvider.select((x) => x.lockEnabled), (_, v) {
      if (!_pushing && v != _displayOn) setState(() => _displayOn = v);
    });
    final on = !pending && _displayOn;

    final rows = <Widget>[];
    if (s.phase == AppLockPhase.error) {
      rows.add(
        _LockTile(
          icon: AppIcons.warning,
          color: cs.error,
          title: l.securityLoadFailed,
          trailing: TextButton(
            onPressed: () => unawaited(ref.read(appLockProvider.notifier).retryLoad()),
            child: Text(l.commonRetry),
          ),
        ),
      );
    } else {
      rows.add(
        _SwitchTile(
          // PIN-kod klaviaturasi (pastdagi 2FA qulfidan ajralib tursin).
          icon: AppIcons.numpadFill,
          title: l.securityPinSwitch,
          subtitle: l.securityPinSwitchHint,
          value: on,
          onChanged: pending ? null : (_) => unawaited(_toggleLock()),
        ),
      );
      if (on) {
        final bioRow = _bioRow(l, s, cs);
        if (bioRow != null) rows.add(FadeSlideIn(child: bioRow));
        rows.add(
          FadeSlideIn(
            delay: const Duration(milliseconds: 40),
            child: _LockTile(
              icon: AppIcons.timer,
              title: l.securityAutoLock,
              subtitle: _delayLabel(l, s.settings?.delaySec ?? kDefaultDelaySec),
              onTap: s.busy ? null : () => unawaited(_pickDelay()),
            ),
          ),
        );
        rows.add(
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: _LockTile(
              icon: AppIcons.passwordFill,
              title: l.securityChangePin,
              onTap: s.busy || _pushing ? null : () => unawaited(_push('change')),
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupCaption(title: l.securityLockGroup, lead: l.securityLockLead),
        // "Harakatni kamaytirish"da AnimatedSize yo'q (nol davomiylikda u o'z joylashuvi ichida qayta chiziladi).
        if (reduce)
          MenuGroup(children: rows)
        else
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            reverseDuration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: MenuGroup(children: rows),
          ),
        if (on && s.phase != AppLockPhase.error)
          FadeSlideIn(delay: const Duration(milliseconds: 120), child: Footnote(keepHyphenated(l.securityStoredNote))),
      ],
    );
  }

  Widget? _bioRow(AppLocalizations l, AppLockState s, ColorScheme cs) {
    final bio = s.bio;
    if (bio.kind == BioKind.none || bio.status == BioStatus.unknown || bio.status == BioStatus.noHardware) {
      return null;
    }
    final title = bioTitle(l, bio.kind);
    // To'ldirilgan shakl — yonidagi rasm belgilari bilan bir og'irlikda.
    final icon = bioIconFill(bio.kind);
    switch (bio.status) {
      case BioStatus.ready:
        return _SwitchTile(
          icon: icon,
          title: title,
          subtitle: l.securityBioHint,
          value: s.bioEnabled,
          busy: _bioWorking,
          onChanged: s.busy || _bioWorking ? null : (v) => unawaited(_toggleBio(v)),
        );
      case BioStatus.notEnrolled || BioStatus.permissionDenied:
        return _UnavailableTile(
          icon: icon,
          title: title,
          subtitle: l.securityBioUnavailable,
          action: l.securityBioOpenSettings,
          onAction: () => unawaited(ref.read(appLockProvider.notifier).openSystemSettings()),
        );
      case BioStatus.weakOnly:
        return _SwitchTile(
          icon: icon,
          title: title,
          subtitle: l.securityBioWeak,
          value: false,
          muted: true,
          onChanged: null,
        );
      case BioStatus.lockedOut:
        return _SwitchTile(
          icon: icon,
          title: title,
          subtitle: l.securityBioUnavailable,
          value: s.bioEnabled,
          muted: true,
          onChanged: null,
        );
      case BioStatus.unknown || BioStatus.noHardware:
        return null;
    }
  }
}

/// Almashtirgichli menyu qatori: butun qator bosiladi, ekran o'quvchi uchun bitta tugun.
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.busy = false,
    this.muted = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool busy;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tile = _LockTile(
      icon: icon,
      color: muted ? cs.onSurfaceVariant : null,
      title: title,
      subtitle: subtitle,
      // Aylanuvchi belgi almashtirgich o'lchamida (52 × 32) — matn qayta bo'linmaydi.
      trailing: busy
          ? const SizedBox(
              width: 52,
              height: 32,
              child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            )
          : AppSwitch(value: value, onChanged: onChanged, shrinkWrap: true),
      onTap: onChanged == null || busy ? null : () => onChanged!(!value),
    );
    return MergeSemantics(
      child: Opacity(opacity: muted ? 0.55 : 1, child: tile),
    );
  }
}

/// Telefonda sozlanmagan biometrika: qator xira (55 %), o'ngda to'liq
/// ko'rinadigan "Sozlamalarni ochish".
class _UnavailableTile extends StatelessWidget {
  const _UnavailableTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: 0.55,
            child: IconTile(icon: icon, size: 38, color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Opacity(
                  opacity: 0.55,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        keepHyphenated(title),
                        minScale: 0.6,
                        style: (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 2),
                      FitText(
                        keepHyphenated(subtitle),
                        minScale: 0.6,
                        style: (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                // Telefon sozlamalari — to'liq ko'rinishda (bosiladigan).
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  child: Text(action),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sozlama qatori ([MenuTile] ko'rinishida): sarlavha va izohdagi uzun so'z
/// sig'masa shrift kichrayadi — katta matnda ham so'z o'rtasidan bo'linmaydi,
/// "PIN-kod" qator oxirida ajralmaydi.
class _LockTile extends StatelessWidget {
  const _LockTile({required this.icon, required this.title, this.subtitle, this.trailing, this.onTap, this.color});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final error = color == cs.error;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            IconTile(icon: icon, size: 38, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    keepHyphenated(title),
                    minScale: 0.6,
                    style: (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
                      fontWeight: FontWeight.w500,
                      color: error ? cs.error : cs.onSurface,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    FitText(
                      keepHyphenated(subtitle!),
                      minScale: 0.6,
                      style: (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
