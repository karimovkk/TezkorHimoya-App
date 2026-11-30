import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/model_helpers.dart';
import 'package:tezkor_himoya_app/features/profile/logic/account_controller.dart';
import 'package:tezkor_himoya_app/features/profile/logic/avatar_encoder.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/action_error.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/avatar_view.dart';

/// Profil boshi (2026-11-16, foydalanuvchi namunasi): ekran tepasidan boshlanuvchi
/// ko'k panel (yon menyudagidek gradient, ortida xira TH logo qalqoni), tepada
/// "Profil", "Xabarlar" (o'qilmaganlar soni bilan; 2026-11-18 — pastki menyudan
/// ko'chdi) va bildirishnomalar; o'rtada oq halqali avatar — pastki o'ng
/// burchakda kamera tugmasi (rasmni almashtirish); ism, o'z telefoni (to'liq —
/// faqat egasiga), "ID" (bosilsa nusxalanadi); ikki tugma —
/// "Profilni tahrirlash" (oq) va "Yordam" (operator bilan yozishma).
class ProfileHeader extends ConsumerWidget {
  const ProfileHeader({super.key});

  Future<void> _copyId(BuildContext context, String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (context.mounted) showSnack(context, AppLocalizations.of(context).commonCopied);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final account = ref.watch(accountProvider);
    final p = account.value;

    final name = firstText([p?.name ?? '', user?.name ?? '']);
    final phone = firstText([p?.phone ?? '', user?.phone ?? '']);
    final lexgoId = (user?.lexgoId ?? '').trim();
    final failed = account.hasError && !account.isLoading;
    final soft = theme.textTheme.bodyMedium?.copyWith(color: on.withValues(alpha: 0.86));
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
              // Bezak: yon menyudagidek logo qalqoni — oq, juda xira, chapdan chiqib turadi.
              PositionedDirectional(
                top: top - 24,
                start: -110,
                child: ExcludeSemantics(
                  child: Image.asset(
                    'assets/images/logo/mark_dark.png',
                    width: 330,
                    color: on.withValues(alpha: 0.07),
                    colorBlendMode: BlendMode.srcIn,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, top + 4, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sarlavha: "Profil", xabarlar va bildirishnomalar (oq).
                    SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          const SizedBox(width: 4),
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                l.profileTitle,
                                style: theme.textTheme.titleLarge?.copyWith(color: on, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          ChatsButton(color: on),
                          NotificationBell(color: on),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: _CameraAvatar(url: p?.avatarUrl ?? '', name: name),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      name.isEmpty ? l.profileNotSet : name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(color: on, fontWeight: FontWeight.w700, height: 1.2),
                    ),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        isValidUzPhone(phone) ? formatUzPhone(phone) : phone,
                        textAlign: TextAlign.center,
                        style: soft,
                      ),
                    ],
                    if (lexgoId.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: _IdPill(label: l.commonUserId(lexgoId), onTap: () => _copyId(context, lexgoId)),
                      ),
                    ],
                    if (failed) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(AppIcons.warning, size: 18, color: on),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(l.profileLoadError, style: theme.textTheme.bodySmall?.copyWith(color: on)),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: on),
                            onPressed: () => ref.invalidate(accountProvider),
                            child: Text(l.commonRetry),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _HeroButton(
                            label: l.profileEditTitle,
                            filled: true,
                            onPressed: () => context.push(Routes.settingsProfile),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _HeroButton(
                            label: l.commonSupport,
                            filled: false,
                            onPressed: () => context.push(Routes.support),
                          ),
                        ),
                      ],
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

/// Avatar (oq halqa, soya) va pastki o'ng burchakda kamera tugmasi: galereyadan
/// rasm tanlanadi va darhol saqlanadi (ism va e-pochta o'zgarmaydi).
class _CameraAvatar extends ConsumerStatefulWidget {
  const _CameraAvatar({required this.url, required this.name});

  final String url;
  final String name;

  static const size = 104.0;

  @override
  ConsumerState<_CameraAvatar> createState() => _CameraAvatarState();
}

class _CameraAvatarState extends ConsumerState<_CameraAvatar> {
  bool _busy = false;

  Future<void> _change() async {
    final l = AppLocalizations.of(context);
    final p = ref.read(accountProvider).value;
    if (_busy || p == null) return;
    setState(() => _busy = true);
    try {
      final String? url;
      try {
        url = await pickAvatarDataUrl();
      } catch (_) {
        if (mounted) showSnack(context, l.profilePhotoFailed);
        return;
      }
      if (url == null || !mounted) return;
      await ref.read(accountProvider.notifier).save(name: p.name, email: p.email, avatarUrl: url);
      if (mounted) showSnack(context, l.profilePhotoUpdated);
    } catch (e) {
      if (mounted) showActionError(context, l.profileSaveFailed, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final on = cs.onPrimary;
    final ready = ref.watch(accountProvider.select((a) => a.hasValue));
    const size = _CameraAvatar.size;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on,
              boxShadow: [
                BoxShadow(color: cs.shadow.withValues(alpha: 0.2), blurRadius: 18, offset: const Offset(0, 6)),
              ],
            ),
            child: AvatarView(url: widget.url, name: widget.name, radius: size / 2 - 3),
          ),
          // Kamera: ko'k doira, oq chegara (halqa ustida), oq belgi.
          PositionedDirectional(
            end: -2,
            bottom: -2,
            child: Semantics(
              button: true,
              label: l.profilePhotoChange,
              child: PressScale(
                enabled: ready && !_busy,
                child: Material(
                  color: cs.primary,
                  shape: CircleBorder(side: BorderSide(color: on, width: 3)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: ready && !_busy ? _change : null,
                    child: SizedBox.square(
                      dimension: 38,
                      child: Center(
                        child: _busy
                            ? SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: on),
                              )
                            : Icon(AppIcons.cameraFill, size: 18, color: on),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ko'k panel ustidagi tugma: [filled] — oq fon, ko'k matn (asosiy); aks holda
/// shaffof oq fon, oq matn.
class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.label, required this.filled, required this.onPressed});

  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final on = cs.onPrimary;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: filled ? on : on.withValues(alpha: 0.16),
        foregroundColor: filled ? cs.primary : on,
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      onPressed: onPressed,
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
    );
  }
}

/// "ID …" — shaffof oq belgi, bosilsa ID nusxalanadi.
class _IdPill extends StatelessWidget {
  const _IdPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    return Material(
      color: on.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 5, 10, 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(color: on),
                ),
              ),
              const SizedBox(width: 6),
              Icon(AppIcons.copy, size: 14, color: on),
            ],
          ),
        ),
      ),
    );
  }
}
