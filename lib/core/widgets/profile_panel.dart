import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

/// Profil tabining ko'k boshi — qayta ishlatiladigan (2026-11-21, advokat v3
/// "A": egasi tasdiqlagan prototip `build/previews/seller_v3/profile*.png`;
/// ko'rinishi mijozdagi `ProfileHeader` ning aynan o'zi, ma'lumot va amallar
/// tashqaridan beriladi — bo'limlarga bog'liq emas).
///
/// Ekran tepasidan boshlanuvchi ko'k panel (yon menyudagidek gradient,
/// pastki burchaklari 28, ortida xira TH qalqoni), status bar oq:
/// - sarlavha qatori: [title] ("Profil") va [actions] (standart — "Xabarlar"
///   va bildirishnomalar, oq);
/// - oq halqali avatar ([avatarUrl] — `data:image/…` yoki https, bo'lmasa
///   ism bosh harflari), pastki o'ngda kamera tugmasi ([onCamera]; null —
///   tugma yo'q);
/// - ism (tasdiqlangan bo'lsa yonida oq muhr — [verified]), [subtitle]
///   ("Advokat · Toshkent shahri"), o'z telefoni ([phone], to'liq — faqat
///   egasiga), "ID …" kapsulasi ([userId]; bosilsa nusxalanadi);
/// - ikki tugma: oq asosiy ([primaryLabel], "Profilni tahrirlash") va shisha
///   ([secondaryLabel], "Yordam").
///
/// Hech narsa "…" bilan kesilmaydi: ism va tugma nomlari o'raladi, eng uzun
/// so'z sig'masa shrift biroz kichrayadi. Bosiladigan joylar ≥ 48 pt (ID
/// kapsulasi va kamera — ko'rinishi kichik, bosish maydoni 48 pt).
class ProfilePanel extends StatelessWidget {
  const ProfilePanel({
    super.key,
    required this.name,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
    this.stats,
    this.title,
    this.verified = false,
    this.subtitle = '',
    this.phone = '',
    this.userId = '',
    this.avatarUrl = '',
    this.onCamera,
    this.cameraBusy = false,
    this.actions,
    this.footer,
  });

  /// Ism ('' — "Kiritilmagan").
  final String name;

  /// Sarlavha (null — "Profil").
  final String? title;

  /// Tasdiqlangan hisob: ism yonida oq muhr.
  final bool verified;

  /// Ism ostidagi qator ("Advokat · Toshkent shahri"); '' — yo'q.
  final String subtitle;

  /// O'z telefoni (to'liq; O'zbekiston raqami `+998 93 555 11 22` ko'rinishida); '' — yo'q.
  final String phone;

  /// Tezkor Himoya ID'si (`lexgo_id`): "ID …" kapsulasi; '' — yo'q.
  final String userId;

  /// Avatar rasmi: `data:image/…;base64` yoki https; boshqasi yoki ochilmasa —
  /// ism bosh harflari.
  final String avatarUrl;

  /// Kamera tugmasi (rasmni almashtirish); null — tugma yo'q.
  final VoidCallback? onCamera;

  /// Rasm saqlanmoqda: kamera o'rnida aylanuvchi belgi, bosilmaydi.
  final bool cameraBusy;

  /// Sarlavha qatoridagi oq belgilar; null — "Xabarlar" va bildirishnomalar.
  final List<Widget>? actions;

  /// ID va tugmalar orasidagi qo'shimcha qator (masalan, yuklash xatosi).
  final Widget? footer;

  /// Tugmalar ustidagi ko'rsatkichlar qatori (2026-11-23, egasi namunasi `image copy 23.png`: "100 Posts │ 294K
  /// Followers │ 10 Following" kabi) — [ProfileStatsRow].
  final Widget? stats;

  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  /// Avatar (oq halqa bilan) o'lchami.
  static const avatarSize = 104.0;

  Future<void> _copyId(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: userId.trim()));
    if (context.mounted) showSnack(context, AppLocalizations.of(context).commonCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final soft = theme.textTheme.bodyMedium?.copyWith(color: on.withValues(alpha: 0.86));
    final top = MediaQuery.paddingOf(context).top;
    final shown = name.trim().isEmpty ? l.profileNotSet : name.trim();
    final tel = phone.trim();
    final id = userId.trim();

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
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          const SizedBox(width: 4),
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: FitText(
                                title ?? l.profileTitle,
                                style: theme.textTheme.titleLarge!.copyWith(color: on, fontWeight: FontWeight.w700),
                                minScale: 0.7,
                              ),
                            ),
                          ),
                          ...?actions,
                          if (actions == null) ...[
                            ChatsButton(color: on),
                            NotificationBell(color: on),
                            HelpAction(color: on),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: _CameraAvatar(url: avatarUrl, name: name.trim(), onCamera: onCamera, busy: cameraBusy),
                    ),
                    const SizedBox(height: 14),
                    _Name(name: shown, verified: verified),
                    if (subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(subtitle.trim(), textAlign: TextAlign.center, style: soft),
                    ],
                    if (tel.isNotEmpty) ...[
                      SizedBox(height: subtitle.trim().isNotEmpty ? 2 : 4),
                      Text(isValidUzPhone(tel) ? formatUzPhone(tel) : tel, textAlign: TextAlign.center, style: soft),
                    ],
                    // Kapsula ko'rinishi 26 pt, bosish maydoni 48 pt: kapsula maydonning
                    // biroz yuqorisida — telefondan 8 pt, tugmalargacha 20 pt (prototipdagidek).
                    if (id.isNotEmpty) _IdPill(label: l.commonUserId(id), onTap: () => _copyId(context)),
                    ?footer,
                    if (stats != null) ...[SizedBox(height: id.isEmpty ? 16 : 10), stats!],
                    SizedBox(height: stats != null ? 18 : (id.isEmpty ? 20 : 6)),
                    _HeroButtons(
                      primaryLabel: primaryLabel,
                      onPrimary: onPrimary,
                      secondaryLabel: secondaryLabel,
                      onSecondary: onSecondary,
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

/// Ism (o'raladi, kesilmaydi) va tasdiqlangan bo'lsa oq muhr.
class _Name extends StatelessWidget {
  const _Name({required this.name, required this.verified});

  final String name;
  final bool verified;

  /// Muhr (20 pt) va undan oldingi oraliq (6 pt).
  static const _sealRoom = 26.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    final style = theme.textTheme.titleLarge!.copyWith(color: on, fontWeight: FontWeight.w700, height: 1.2);
    return LayoutBuilder(
      builder: (context, c) {
        // Eng uzun so'z sig'masa — shrift biroz kichrayadi (muhr oxirgi so'zga
        // yopishadi, uning joyi ham qoldiriladi).
        final fit = FitText.fit(
          name,
          style,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
          maxWidth: verified ? c.maxWidth - _sealRoom : c.maxWidth,
          minScale: 0.7,
        );
        final scaled = FitText.scaled(style, fit.scale);
        return Text.rich(
          TextSpan(
            text: name,
            children: [
              if (verified)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 6),
                    child: Icon(
                      AppIcons.verifiedFill,
                      size: 20 * fit.scale,
                      color: on,
                      semanticLabel: AppLocalizations.of(context).commonVerified,
                    ),
                  ),
                ),
            ],
          ),
          textAlign: TextAlign.center,
          style: scaled,
        );
      },
    );
  }
}

/// Avatar (oq halqa, soya) va pastki o'ng burchakda kamera tugmasi (ko'k
/// doira, oq chegara, oq belgi; bosish maydoni 48 pt).
class _CameraAvatar extends StatelessWidget {
  const _CameraAvatar({required this.url, required this.name, required this.onCamera, required this.busy});

  final String url;
  final String name;
  final VoidCallback? onCamera;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final on = cs.onPrimary;
    const size = ProfilePanel.avatarSize;
    final tap = busy ? null : onCamera;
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
            child: _AvatarImage(url: url, name: name, size: size - 6),
          ),
          if (onCamera != null)
            // Bosish maydoni avatar ichida (48 pt), ko'k doira (38 pt) — burchakda.
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Semantics(
                button: true,
                enabled: tap != null,
                label: l.profilePhotoChange,
                onTap: tap,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: tap,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        PositionedDirectional(
                          end: -2,
                          bottom: -2,
                          child: PressScale(
                            enabled: tap != null,
                            child: Material(
                              color: cs.primary,
                              shape: CircleBorder(side: BorderSide(color: on, width: 3)),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: tap,
                                child: SizedBox.square(
                                  dimension: 38,
                                  child: Center(
                                    child: busy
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
                      ],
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

/// Doira rasm: `data:image/…` (SVG emas) yoki https; bo'lmasa yoki ochilmasa —
/// ism bosh harflari ([PersonAvatar]). Rasm bir marta o'qiladi (har chizishda
/// base64 qayta ochilmasin).
class _AvatarImage extends StatefulWidget {
  const _AvatarImage({required this.url, required this.name, required this.size});

  final String url;
  final String name;
  final double size;

  @override
  State<_AvatarImage> createState() => _AvatarImageState();
}

class _AvatarImageState extends State<_AvatarImage> {
  late ImageProvider? _image = _resolve(widget.url);

  @override
  void didUpdateWidget(_AvatarImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _image = _resolve(widget.url);
  }

  static ImageProvider? _resolve(String url) {
    final u = url.trim();
    if (u.isEmpty) return null;
    final lower = u.toLowerCase();
    if (lower.startsWith('data:image/') && !lower.startsWith('data:image/svg')) {
      try {
        return MemoryImage(UriData.parse(u).contentAsBytes());
      } catch (_) {
        return null;
      }
    }
    return Links.isHttps(u) ? NetworkImage(u) : null;
  }

  @override
  Widget build(BuildContext context) {
    // Ism bo'lmasa ham bosh harflar (qum soat emas — bu egasining o'z profili).
    final initials = PersonAvatar(name: widget.name.trim().isEmpty ? 'Tezkor Himoya' : widget.name, size: widget.size);
    final image = _image;
    if (image == null) return initials;
    return ClipOval(
      child: Image(
        image: image,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => initials,
      ),
    );
  }
}

/// Ikki tugma yonma-yon, bir xil balandlikda: nom o'raladi (kesilmaydi),
/// eng uzun so'z sig'masa shrift biroz kichrayadi; kamida 48 pt. O'lcham
/// shu yerda hisoblanadi (`IntrinsicHeight` emas — u o'lchovchi
/// `LayoutBuilder` bilan ishlamaydi).
class _HeroButtons extends StatelessWidget {
  const _HeroButtons({
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  static const _gap = 10.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700, height: 1.2);
    return LayoutBuilder(
      builder: (context, c) {
        final inner = (c.maxWidth - _gap) / 2 - _padding.horizontal;
        ({double scale, double height}) fit(String label) => FitText.fit(
          label,
          style,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
          maxWidth: inner,
          minScale: 0.7,
        );
        final a = fit(primaryLabel);
        final b = fit(secondaryLabel);
        final height = math.max(48.0, math.max(a.height, b.height) + _padding.vertical);
        return Row(
          children: [
            Expanded(
              child: _HeroButton(
                label: primaryLabel,
                style: FitText.scaled(style, a.scale),
                height: height,
                filled: true,
                onPressed: onPrimary,
              ),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: _HeroButton(
                label: secondaryLabel,
                style: FitText.scaled(style, b.scale),
                height: height,
                filled: false,
                onPressed: onSecondary,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Ko'k panel ustidagi tugma: [filled] — oq fon, ko'k matn (asosiy); aks holda
/// shaffof oq fon, oq matn.
class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.style,
    required this.height,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final TextStyle style;
  final double height;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final on = cs.onPrimary;
    final fg = filled ? cs.primary : on;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: filled ? on : on.withValues(alpha: 0.16),
        foregroundColor: fg,
        minimumSize: Size.fromHeight(height),
        padding: _HeroButtons._padding,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: style.copyWith(color: fg),
      ),
    );
  }
}

/// "ID …" — shaffof oq kapsula (nusxalash belgisi bilan), bosilsa ID
/// nusxalanadi. Ko'rinishi ixcham, bosish maydoni 48 pt balandlikda.
class _IdPill extends StatelessWidget {
  const _IdPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    final radius = BorderRadius.circular(999);
    return Semantics(
      button: true,
      label: label,
      hint: AppLocalizations.of(context).commonCopy,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: const Alignment(0, -0.25),
            child: Material(
              color: on.withValues(alpha: 0.14),
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 5, 10, 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(label, style: theme.textTheme.labelMedium?.copyWith(color: on)),
                      ),
                      const SizedBox(width: 6),
                      Icon(AppIcons.copy, size: 14, color: on),
                    ],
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
