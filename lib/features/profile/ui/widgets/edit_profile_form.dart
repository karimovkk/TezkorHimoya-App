import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/client_profile.dart';
import 'package:tezkor_himoya_app/features/profile/logic/account_controller.dart';
import 'package:tezkor_himoya_app/features/profile/logic/avatar_encoder.dart';
import 'package:tezkor_himoya_app/features/profile/logic/profile_validators.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/action_error.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/avatar_view.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/bottom_action_bar.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/footnote.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/group_caption.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/motion.dart';

/// Ism, email va rasm formasi. Rasm faqat o'zgarganda yuboriladi; '' —
/// rasmni olib tashlaydi. "Saqlash" pastga yopishgan.
class EditProfileForm extends ConsumerStatefulWidget {
  const EditProfileForm({super.key, required this.initial});

  final ClientProfile initial;

  @override
  ConsumerState<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<EditProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial.name);
  late final _email = TextEditingController(text: widget.initial.email);
  late String _photo = widget.initial.avatarUrl;
  bool _photoChanged = false;
  bool _busy = false;
  bool _picking = false;
  bool _leaving = false;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _photoChanged || _name.text.trim() != widget.initial.name || _email.text.trim() != widget.initial.email;

  Future<void> _pickPhoto() async {
    if (_picking || _busy) return;
    setState(() => _picking = true);
    try {
      final url = await pickAvatarDataUrl();
      if (url != null && mounted) {
        setState(() {
          _photo = url;
          _photoChanged = url != widget.initial.avatarUrl;
          _serverErrors = {..._serverErrors}..remove('avatar_url');
        });
      }
    } catch (_) {
      if (mounted) showSnack(context, AppLocalizations.of(context).profilePhotoFailed);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _removePhoto() => setState(() {
    _photo = '';
    _photoChanged = widget.initial.avatarUrl.isNotEmpty;
  });

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _serverErrors = const {});
    if (!(_form.currentState?.validate() ?? false)) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .save(name: _name.text.trim(), email: _email.text.trim(), avatarUrl: _photoChanged ? _photo : null);
      if (!mounted) return;
      showSnack(context, l.profileSaved);
      setState(() => _leaving = true);
      context.pop();
    } on ApiError catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, lang);
      setState(() => _serverErrors = fields);
      if (fields.isEmpty) showActionError(context, l.profileSaveFailed, e);
    } catch (e) {
      if (mounted) showActionError(context, l.profileSaveFailed, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Saqlanmagan o'zgarish bilan chiqish — yagona "Saqlanmagan o'zgarishlar" oynasi.
  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final phone = widget.initial.phone;
    return PopScope(
      canPop: _leaving || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _confirmLeave();
      },
      child: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  FadeSlideIn(
                    child: _PhotoPicker(
                      photo: _photo,
                      name: _name.text,
                      picking: _picking,
                      onPick: _busy || _picking ? null : _pickPhoto,
                      onRemove: _busy || _photo.isEmpty ? null : _removePhoto,
                      error: _serverErrors['avatar_url'],
                    ),
                  ),
                  const SizedBox(height: 26),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GroupCaption(title: l.profileMenuPersonal),
                        const SizedBox(height: 6),
                        AppTextField(
                          controller: _name,
                          label: l.profileName,
                          hint: l.profileNamePh,
                          enabled: !_busy,
                          errorText: _serverErrors['name'],
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          inputFormatters: [LengthLimitingTextInputFormatter(nameMaxLength)],
                          prefix: const Icon(AppIcons.person, size: 20),
                          onChanged: (_) => setState(() {}),
                          validator: (v) => switch (nameProblem(v ?? '')) {
                            NameProblem.required => l.commonRequired,
                            NameProblem.tooShort => l.profileNameShort,
                            null => null,
                          },
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _email,
                          label: l.profileEmail,
                          hint: l.profileEmailPh,
                          enabled: !_busy,
                          errorText: _serverErrors['email'],
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.email],
                          inputFormatters: [LengthLimitingTextInputFormatter(emailMaxLength)],
                          prefix: const Icon(AppIcons.envelope, size: 20),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _save(),
                          validator: (v) => emailProblem(v ?? '') == null ? null : l.profileEmailInvalid,
                        ),
                      ],
                    ),
                  ),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppCard(
                            padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                            child: Row(
                              children: [
                                IconTile(
                                  icon: AppIcons.phoneField,
                                  size: 40,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l.profilePhone,
                                        style: theme.textTheme.labelMedium?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        isValidUzPhone(phone) ? formatUzPhone(phone) : phone,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(AppIcons.lock, size: 18, color: theme.colorScheme.onSurfaceVariant),
                              ],
                            ),
                          ),
                          Footnote(l.profilePhoneHint),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            BottomActionBar(
              child: AppButton(label: l.commonSave, loading: _busy, onPressed: _picking ? null : _save),
            ),
          ],
        ),
      ),
    );
  }
}

/// Katta avatar (bosilsa — rasm tanlash), pastki burchakda kamera belgisi,
/// ostida "Rasmni almashtirish" / "Rasmni olib tashlash" va izoh.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.photo,
    required this.name,
    required this.picking,
    required this.onPick,
    required this.onRemove,
    this.error,
  });

  final String photo;
  final String name;
  final bool picking;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Column(
      children: [
        Semantics(
          button: true,
          label: photo.isEmpty ? l.profilePhotoAdd : l.profilePhotoChange,
          child: GestureDetector(
            onTap: onPick,
            child: SizedBox.square(
              dimension: 108,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedSwitcher(
                    duration: motionOf(context, const Duration(milliseconds: 260)),
                    child: KeyedSubtree(
                      key: ValueKey(photo),
                      child: AvatarView(url: photo, name: name, radius: 54),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.scaffoldBackgroundColor, width: 3),
                        boxShadow: dark
                            ? null
                            : [
                                BoxShadow(
                                  color: cs.shadow.withValues(alpha: 0.12),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                      ),
                      child: Center(
                        child: picking
                            ? SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: cs.onPrimary),
                              )
                            : Icon(AppIcons.addPhoto, size: 17, color: cs.onPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          children: [
            TextButton(onPressed: onPick, child: Text(photo.isEmpty ? l.profilePhotoAdd : l.profilePhotoChange)),
            if (photo.isNotEmpty)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: cs.error),
                onPressed: onRemove,
                child: Text(l.profilePhotoRemove),
              ),
          ],
        ),
        Text(
          l.profilePhotoHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              error!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
            ),
          ),
      ],
    );
  }
}
