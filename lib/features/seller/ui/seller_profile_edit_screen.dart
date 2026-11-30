import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/regions/region_error.dart';
import 'package:tezkor_himoya_app/core/regions/region_keys.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_status.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_account.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/own_profile_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_completeness.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_account_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_avatar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/practice_area_picker_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_public_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/name_fields.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/practice_area_label.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_completeness.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/seller_avatar_image.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// "Profilni tahrirlash" — 2026-11-28 da qaytadan (egasi: "musur bo'lib yotibdi, keraksizlarini olib tashla,
/// ayniqsa «Ishlar soni» — qo'lda o'zgartirish mantiqsiz"): forma to'plamida (`FormScaffold`). Tepada rasm
/// ("Rasm qo'shish / Rasmni almashtirish") va ixcham to'liqlik ("Profil N% to'ldirilgan", chiziq, yetishmayotganlar
/// bitta qatorda — bosilsa o'sha maydonga suriladi); glifli bo'limlar — Shaxsiy ma'lumotlar (Familiya, Ism,
/// Otasining ismi, Email), Asosiy (hudud ›, tillar ›, ma'lumoti, tajriba yillari; advokatda — guvohnomadagi staj),
/// advokatda Advokatlik tuzilmasi, Kasbiy yo'nalishlar, O'zim haqimda (belgilar soni, kontakt yozilmaydi);
/// pastda bitta "Saqlash" (✓), "Ko'rish" — sarlavhada
/// (saqlanmagan o'zgarishlar bilan ommaviy profil). "Ishlar soni" formada yo'q — saqlangan qiymatlar o'zgarishsiz
/// qaytariladi.
///
/// Viloyat (2026-11-21, MOBILE §4): faqat 14 kalit taklif qilinadi; kalit
/// bo'lmagan eski qiymat "Ko'rsatilmagan" ko'rinadi va ostida izoh
/// ("Viloyatni ro'yxatdan qayta tanlang") — o'zgartirilmasa o'sha qiymat
/// yuboriladi (`PUT` butun yozuvni almashtiradi, hech narsa tushirib
/// qoldirilmaydi). 422 `region_invalid` — xato viloyat qatori ostida va forma
/// o'sha qatorga suriladi.
///
/// Qoidalar o'zgarmagan: kasbiy profil — `PUT /lawyers/me` (web
/// `upsertMyLawyer`: advokat litsenziya raqami va stajni yubormaydi,
/// ilovada tahrirlanmaydigan maydonlar (`OwnLawyerProfile.kept`) o'zgarishsiz
/// qaytariladi, `seller_type` advokat tashkilotida
/// ham `advokat`), ism (F.I.Sh. bitta `name` bo'lib — "Ism Familiya Otasining
/// ismi"), e-pochta va rasm — keyin `PUT /clients/me` (faqat o'zgargani, web
/// `updateClientProfile`). Saqlanmagan o'zgarish bilan chiqishda pastdan
/// tasdiq so'raladi.
class SellerProfileEditScreen extends ConsumerWidget {
  const SellerProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(ownProfileProvider);
    final account = ref.watch(sellerAccountProvider);
    // Ism va rasm hisob yozuvidan: u yuklanguncha kutiladi (xato bo'lsa — usiz). Forma o'z sahifasida
    // (`FormScaffold`); yuklanish va xato — oddiy sahifada (sarlavha va orqaga tugmasi har doim bor).
    final waitAccount = account.isLoading && !account.hasValue && !account.hasError;
    if (profile.hasValue && !waitAccount) return _ProfileForm(profile: profile.value!, account: account.value);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.profileEditTitle)),
      body: profile.hasError
          ? ErrorView(error: profile.error, onRetry: () => ref.invalidate(ownProfileProvider))
          : const FormSkeleton(),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile, required this.account});

  final OwnLawyerProfile profile;

  /// null — hisob yozuvini o'qib bo'lmadi (ism va rasm faqat o'zgartirilsa yuboriladi).
  final SellerAccount? account;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final OwnLawyerProfile _p = widget.profile;
  late final String _initialName = _nameOf();

  /// F.I.Sh. va e-pochta (alohida maydonlar; saqlashda bitta `name`).
  late final _identity = SellerIdentityDraft(name: _initialName, email: widget.account?.email ?? '');

  /// "Profil N% to'ldirilgan" kapsulalari shu langarlarga suradi.
  final _anchors = ProfileFieldAnchors();
  late final _education = TextEditingController(text: _p.education);
  late final _orgName = TextEditingController(text: _p.organizationName);
  late final _years = TextEditingController();
  late final _bio = TextEditingController(text: _p.bio);

  late String _photo = widget.account?.avatarUrl ?? '';
  bool _photoChanged = false;
  bool _picking = false;
  String _region = '';
  bool _regionReady = false;
  late String _district = _p.district;
  late String _structure = _p.advocateStructure;
  late final List<String> _languages = [..._p.languages];
  late final List<String> _areas = [..._p.specializations];

  bool _dirty = false;
  FormSaveState _saveState = FormSaveState.idle;
  bool _tried = false;
  bool _leaving = false;
  Map<String, String> _fieldErrors = const {};

  bool get _advocate => ref.read(sessionProvider).user?.appRole == AppRole.advocate;

  bool get _saving => _saveState != FormSaveState.idle;

  List<TextEditingController> get _controllers => [_education, _orgName, _years, _bio];

  String _nameOf() {
    final session = ref.read(sessionProvider);
    final cabinet = ref.read(sessionCabinetProvider);
    for (final s in [widget.account?.name ?? '', _p.name, cabinet?.profile.name ?? '', session.user?.name ?? '']) {
      if (s.trim().isNotEmpty) return s.trim();
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    final years = _advocate ? _p.lawyerYears : (_p.lawyerYears != 0 ? _p.lawyerYears : _p.experienceYears);
    _years.text = years == 0 ? '' : '${years.round()}';
    for (final c in _controllers) {
      c.addListener(_touch);
    }
    _identity.addListener(_touch);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Viloyat kaliti yorliqlar bo'yicha bir marta aniqlanadi.
    if (!_regionReady) {
      _region = regionKeyOf(AppLocalizations.of(context), _p.region);
      _regionReady = true;
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    _identity.dispose();
    super.dispose();
  }

  void _touch() {
    if (!mounted) return;
    // Belgilar soni va kontakt tekshiruvi har harfda yangilanadi.
    setState(() => _dirty = true);
  }

  int _int(TextEditingController c) => GroupedDigitsFormatter.digitsOf(c.text);

  Future<void> _save() async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _tried = true;
      _fieldErrors = const {};
    });
    final nameChanged = _identity.nameChanged;
    final emailChanged = _identity.emailChanged;
    if (!_identity.valid || findContacts(_bio.text).isNotEmpty) {
      showSnack(context, l.sellerCabinetFixErrors);
      return;
    }
    final advocate = _advocate;
    final years = _int(_years);
    final input = OwnLawyerInput(
      advocate: advocate,
      region: _region,
      district: _district.trim(),
      licenseNumber: _p.licenseNumber,
      barAssociation: _p.barAssociation,
      advocateStructure: _structure,
      organizationName: _orgName.text.trim(),
      experienceYears: advocate ? _p.experienceYearsRaw : years,
      lawyerYears: years,
      specializations: _areas,
      languages: _languages,
      bio: _bio.text.trim(),
      education: _education.text.trim(),
      // "Ishlar soni" formada yo'q (2026-11-28, egasi: qo'lda o'zgartirish mantiqsiz) — `PUT` butun yozuvni
      // almashtiradi, shuning uchun saqlangan qiymatlar o'zgarishsiz qaytariladi.
      totalCases: _p.totalCases,
      winsCount: _p.winsCount,
      partialWinsCount: _p.partialWinsCount,
      // Ilovada tahrirlanmaydigan maydonlar ham o'zgarishsiz qaytariladi, o'chib ketmaydi.
      kept: _p.kept,
    );
    setState(() => _saveState = FormSaveState.busy);
    try {
      await ref.read(ownProfileProvider.notifier).save(input);
    } catch (e) {
      if (!mounted) return;
      // Kodli 422 `region_invalid` (`fieldErrorsOf` kod xabarini tashlab yuboradi).
      final regionBad = isRegionInvalid(e);
      setState(() {
        _fieldErrors = {...fieldErrorsOf(e, lang), if (regionBad) 'region': l.commonErrRegionInvalid};
        _saveState = FormSaveState.idle;
      });
      showErrorSnack(context, e);
      if (regionBad) unawaited(_anchors.reveal(context, ProfileItem.region));
      return;
    }
    // Ism, e-pochta va rasm hisob yozuvida (web kabi — kasbiy profildan keyin, faqat o'zgargani).
    if (nameChanged || emailChanged || _photoChanged) {
      try {
        await ref
            .read(sellerAccountProvider.notifier)
            .save(
              name: nameChanged ? _identity.fullName : null,
              email: emailChanged ? _identity.emailValue : null,
              avatarUrl: _photoChanged ? _photo : null,
            );
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _fieldErrors = fieldErrorsOf(e, lang);
          _saveState = FormSaveState.idle;
        });
        showSnack(context, l.sellerProfileV3AccountSaveFailed);
        return;
      }
    }
    if (!mounted) return;
    // Tugmada ✓ — keyin sahifa yopiladi (`FormSaveBar.onDone`).
    setState(() {
      _saveState = FormSaveState.done;
      _leaving = true;
    });
  }

  /// `PopScope` yangi qiymatni ko'rishi uchun chiqish keyingi kadrda.
  void _leave() {
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (ok && mounted) _leave();
  }

  /// "Ko'rish": saqlanmagan o'zgarishlar bilan ommaviy profil (web
  /// `MarketPreviewModal`) — hech narsa saqlanmaydi, orqaga — shu forma.
  void _preview() {
    final advocate = _advocate;
    final name = _identity.fullName;
    openPublicProfilePreview(
      context,
      PublicProfileDraft(
        name: name.isEmpty ? _initialName : name,
        advocate: advocate,
        avatarUrl: _photo,
        region: _region,
        district: _district.trim(),
        specializations: [..._areas],
        languages: [..._languages],
        bio: _bio.text,
        experienceYears: advocate ? (_p.advocateActiveYears ?? 0) : _int(_years),
        totalCases: _p.totalCases,
        barAssociation: _p.barAssociation,
        organizationName: _orgName.text,
      ),
    );
  }

  Future<void> _pickPhoto() async {
    if (_picking || _saving) return;
    final l = AppLocalizations.of(context);
    setState(() => _picking = true);
    try {
      final url = await pickSellerAvatar();
      if (url != null && mounted) {
        setState(() {
          _photo = url;
          _photoChanged = url != (widget.account?.avatarUrl ?? '');
          _dirty = true;
        });
      }
    } catch (_) {
      if (mounted) showSnack(context, l.profilePhotoFailed);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickRegion() async {
    final picked = await showActionSheet<(String, String)>(
      context,
      builder: (_) => _RegionSheet(region: _region, district: _district),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _region = picked.$1;
      _district = picked.$2;
      _dirty = true;
    });
  }

  Future<void> _pickLanguages() async {
    final picked = await showActionSheet<List<String>>(context, builder: (_) => _LanguagesSheet(selected: _languages));
    if (picked == null || !mounted) return;
    setState(() {
      _languages
        ..clear()
        ..addAll(picked);
      _dirty = true;
    });
  }

  Future<void> _pickStructure() async {
    final l = AppLocalizations.of(context);
    final items = [...structureKeys, if (_structure.isNotEmpty && !structureKeys.contains(_structure)) _structure];
    final picked = await showSelectSheet<String>(
      context,
      title: l.sellerCabinetStructure,
      selected: _structure.isEmpty ? null : _structure,
      options: [for (final s in items) SelectOption(value: s, label: structureLabel(l, s))],
    );
    if (picked == null || !mounted) return;
    setState(() {
      _structure = picked;
      _dirty = true;
    });
  }

  Future<void> _pickAreas() async {
    final picked = await openPracticeAreaPicker(context, selected: _areas, advocate: _advocate);
    if (picked == null || !mounted) return;
    setState(() {
      _areas
        ..clear()
        ..addAll(picked);
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final advocate = _advocate;
    final bioHits = findContacts(_bio.text);
    // Kalit bo'lmagan eski viloyat — "Ko'rsatilmagan" va izoh (qiymati saqlanadi).
    final regionKnown = _region.isEmpty || isRegionKey(_region);
    final place = [
      if (_region.isNotEmpty && regionKnown) regionLabel(l, _region),
      _district.trim(),
    ].where((s) => s.isNotEmpty);
    final languages = _languages.map((k) => languageLabel(l, k)).join(', ');
    final yearsKey = advocate ? 'lawyer_experience_years' : 'experience_years';
    final adYears = practiceYearsLabel(l, years: _p.advocateActiveYears, days: _p.advocateActiveDays);
    final completeness = ProfileCompleteness.of(
      advocate: advocate,
      photo: _photo,
      email: _identity.emailValue,
      region: regionKnown ? _region : '',
      languages: _languages,
      licenseStatus: _p.advocateStatusVerification,
      areas: _areas,
      bio: _bio.text,
    );
    final bioError = bioHits.isNotEmpty ? l.commonContactBlocked : _fieldErrors['bio'];
    final shownName = _identity.fullName;
    final busy = _saving;

    // 2026-11-28 (egasi: "musur bo'lib yotibdi" — qaytadan): forma to'plamida — tepada rasm va to'liqlik, glifli
    // bo'limlar, pastda bitta "Saqlash"; "Ko'rish" — sarlavhada. "Ishlar soni" yo'q (qo'lda yozish mantiqsiz).
    return PopScope(
      canPop: _leaving || (!_dirty && !busy),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) _confirmLeave();
      },
      // `AppBar` da bitta so'zli nom (bosh surilgach): "Profilni tahrirlash" tor ekranda va katta matnda sig'masdi.
      child: FormScaffold(
        title: l.profileTitle,
        hero: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KeyedSubtree(
              key: _anchors.of(ProfileItem.photo),
              child: _PhotoBlock(
                url: _photo,
                name: shownName.isEmpty ? _initialName : shownName,
                busy: _picking,
                error: _fieldErrors['avatar_url'],
                onTap: _pickPhoto,
              ),
            ),
            const SizedBox(height: 18),
            ProfileCompletenessBar(
              report: completeness,
              anchors: _anchors,
              inline: const {ProfileItem.photo},
              compact: true,
            ),
          ],
        ),
        saveBar: FormSaveBar(
          label: l.commonSave,
          state: _saveState,
          onPressed: _save,
          onDone: () {
            if (mounted) Navigator.of(context).pop();
          },
        ),
        children: [
          SellerIdentityGroup(
            draft: _identity,
            showErrors: _tried,
            serverErrors: _fieldErrors,
            emailKey: _anchors.of(ProfileItem.email),
            enabled: !busy,
          ),
          FormSection(
            title: l.sellerProfileV3EditMain,
            footer: advocate ? _Hint(l.sellerProfileV3AdvocacyFromLicense) : null,
            children: [
              KeyedSubtree(
                key: _anchors.of(ProfileItem.region),
                child: FormFieldRow(
                  icon: AppIcons.place,
                  label: l.sellerCabinetRegion,
                  value: place.join(', '),
                  placeholder: l.profileNotSet,
                  // Kalit bo'lmagan eski qiymat: "Ko'rsatilmagan" va izoh (o'zgartirilmasa o'sha qiymat yuboriladi).
                  note: regionKnown || _fieldErrors['region'] != null ? null : l.commonErrRegionInvalid,
                  error: _fieldErrors['region'] ?? _fieldErrors['district'],
                  onTap: busy ? null : _pickRegion,
                ),
              ),
              KeyedSubtree(
                key: _anchors.of(ProfileItem.languages),
                child: FormFieldRow(
                  image: _Glyph.language,
                  label: l.sellerCabinetLanguages,
                  value: languages,
                  placeholder: l.profileNotSet,
                  error: _fieldErrors['languages'],
                  onTap: busy ? null : _pickLanguages,
                ),
              ),
              FormTextRow(
                image: _Glyph.certificate,
                label: l.sellerProfileV3FieldEducation,
                controller: _education,
                hint: l.sellerCabinetEducationHint,
                error: _fieldErrors['education'],
                maxLines: null,
                enabled: !busy,
              ),
              FormTextRow(
                image: _Glyph.briefcase,
                label: advocate ? l.sellerCabinetPreAdvocateYears : l.sellerCabinetLawyerYears,
                controller: _years,
                hint: '0',
                error: _fieldErrors[yearsKey],
                keyboardType: TextInputType.number,
                enabled: !busy,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
              ),
              if (advocate)
                // Faqat o'qish: staj tasdiqlangan guvohnomadan hisoblanadi — bosilsa "Guvohnoma".
                KeyedSubtree(
                  key: _anchors.of(ProfileItem.license),
                  child: FormFieldRow(
                    image: _Glyph.shield,
                    label: l.sellerCabinetStatAdvocacy,
                    value: adYears ?? practiceStatusLabel(l, PracticeStatus.of(_p.advocateStatusVerification)),
                    onTap: busy ? null : () => openRoute(context, Routes.license),
                  ),
                ),
            ],
          ),
          if (advocate)
            FormSection(
              title: l.sellerCabinetStructure,
              children: [
                FormFieldRow(
                  image: _Glyph.scales,
                  label: l.sellerProfileV3StructureKind,
                  value: _structure.isEmpty ? '' : structureLabel(l, _structure),
                  placeholder: l.sellerCabinetStructureHint,
                  error: _fieldErrors['advocate_structure'],
                  onTap: busy ? null : _pickStructure,
                ),
                FormTextRow(
                  image: _Glyph.organization,
                  label: l.sellerCabinetOrgName,
                  controller: _orgName,
                  hint: l.sellerCabinetOrgNameHint,
                  error: _fieldErrors['organization_name'],
                  maxLines: null,
                  enabled: !busy,
                ),
              ],
            ),
          KeyedSubtree(
            key: _anchors.of(ProfileItem.areas),
            child: FormSection(
              title: l.sellerCabinetAreasTitle,
              footer: _fieldErrors['specializations'] != null
                  ? FormRowError(_fieldErrors['specializations'])
                  : (_areas.isEmpty ? _Hint(l.sellerProfileV3AreasEmpty) : null),
              children: [
                _AreasCard(areas: [for (final a in _areas) practiceAreaLabel(l, a)], onAdd: busy ? null : _pickAreas),
              ],
            ),
          ),
          KeyedSubtree(
            key: _anchors.of(ProfileItem.bio),
            child: FormSection(
              title: l.sellerProfileV3EditBio,
              footer: _BioFooter(controller: _bio, max: bioMaxLength, error: bioError),
              children: [
                FormTextRow(
                  icon: AppIcons.editNote,
                  label: l.sellerProfileV3BioLabel,
                  controller: _bio,
                  hint: l.sellerCabinetBioHint,
                  maxLines: null,
                  minLines: 4,
                  maxLength: bioMaxLength,
                  // Namuna uzun (kesilmaydi): tor ekran va katta matnda ham to'liq.
                  hintMaxLines: 60,
                  enabled: !busy,
                ),
              ],
            ),
          ),
          // "Ko'rish": saqlanmagan o'zgarishlar bilan ommaviy profil (hech narsa saqlanmaydi).
          FormSection(
            children: [
              FormFieldRow(
                key: const ValueKey('profile-preview'),
                image: _Glyph.visibility,
                label: l.sellerProfileV3Preview,
                value: l.sellerProfileV3PublicView,
                onTap: busy ? null : _preview,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Forma glif rasmlari (bir rangli, ilova ko'kiga bo'yaladi).
abstract final class _Glyph {
  static const language = 'assets/images/glyphs/language.png';
  static const certificate = 'assets/images/glyphs/certificate.png';
  static const briefcase = 'assets/images/glyphs/briefcase.png';
  static const shield = 'assets/images/glyphs/shield_check.png';
  static const scales = 'assets/images/glyphs/scales.png';
  static const organization = 'assets/images/glyphs/organization.png';
  static const visibility = 'assets/images/glyphs/visibility.png';
}

/// Bo'lim ostidagi kichik kulrang izoh.
class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

/// "O'zim haqimda" ostida: izoh (kontakt yozilmaydi) yoki xato va o'ngda belgilar soni ("120 / 1000").
class _BioFooter extends StatelessWidget {
  const _BioFooter({required this.controller, required this.max, this.error});

  final TextEditingController controller;
  final int max;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bad = error != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              error ?? l.sellerProfileV3BioNoContacts,
              style: theme.textTheme.bodySmall?.copyWith(color: bad ? cs.error : cs.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, v, _) => Text(
              '${v.text.characters.length} / $max',
              style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar va kamera, ostida "Rasm qo'shish / Rasmni almashtirish" va izoh
/// (mijozning profil tahriridagidek).
class _PhotoBlock extends StatelessWidget {
  const _PhotoBlock({required this.url, required this.name, required this.busy, required this.onTap, this.error});

  final String url;
  final String name;
  final bool busy;
  final VoidCallback onTap;
  final String? error;

  static const _size = 104.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final label = url.trim().isEmpty ? l.profilePhotoAdd : l.profilePhotoChange;
    final err = error;
    return Column(
      children: [
        Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: busy ? null : onTap,
          child: GestureDetector(
            onTap: busy ? null : onTap,
            child: SizedBox.square(
              dimension: _size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SellerAvatarImage(url: url, name: name, size: _size),
                  PositionedDirectional(
                    end: -2,
                    bottom: -2,
                    child: Material(
                      color: cs.primary,
                      shape: CircleBorder(side: BorderSide(color: theme.scaffoldBackgroundColor, width: 3)),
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
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: busy ? null : onTap,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          l.profilePhotoHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        if (err != null) ...[
          const SizedBox(height: 4),
          Text(
            err,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
          ),
        ],
      ],
    );
  }
}

/// Kasbiy yo'nalishlar: kulrang kapsulalar va oxirida ko'k "+ Qo'shish" (bo'lim kartasi ichida;
/// yo'nalishlar sahifasini ochadi — u yerda olib tashlash ham mumkin).
class _AreasCard extends StatelessWidget {
  const _AreasCard({required this.areas, required this.onAdd});

  final List<String> areas;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? cs.onPrimaryContainer : cs.primary;
    final chip = theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final a in areas)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: FitText(a, minScale: 0.7, style: chip!),
            ),
          // Bosiladigan joy 48 pt, kapsulaning o'zi boshqalari bilan bir xil o'lchamda.
          Semantics(
            button: true,
            label: l.sellerProfileV3AreasAdd,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAdd,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  widthFactor: 1,
                  child: Material(
                    color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.1),
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onAdd,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(11, 9, 14, 9),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(AppIcons.add, size: 16, color: blue),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                l.sellerProfileV3AreasAdd,
                                style: chip?.copyWith(color: blue, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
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

/// Hudud: viloyat (pastdan tanlash oynasi, qidiruv bilan) va tuman/shahar.
/// Natija — (viloyat kaliti, tuman); null — o'zgarishsiz yopildi.
class _RegionSheet extends StatefulWidget {
  const _RegionSheet({required this.region, required this.district});

  final String region;
  final String district;

  @override
  State<_RegionSheet> createState() => _RegionSheetState();
}

class _RegionSheetState extends State<_RegionSheet> {
  late String _region = widget.region;
  late final _district = TextEditingController(text: widget.district);

  @override
  void dispose() {
    _district.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Faqat 14 kalit (MOBILE §4): eski qiymat ro'yxatga qo'shilmaydi — tanlanmagan ko'rinadi.
    return ActionSheet(
      title: l.sellerCabinetRegion,
      confirmLabel: l.commonDone,
      onConfirm: () => Navigator.of(context).pop((_region, _district.text.trim())),
      cancelLabel: l.commonCancel,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        SelectBox<String>(
          value: regionKeys.contains(_region) ? _region : null,
          label: l.sellerProfileV3RegionField,
          placeholder: l.sellerCabinetRegionHint,
          prefixIcon: AppIcons.place,
          options: [for (final r in regionKeys) SelectOption(value: r, label: regionLabel(l, r))],
          onChanged: (v) => setState(() => _region = v),
        ),
        const SizedBox(height: 14),
        LabeledField(
          controller: _district,
          label: l.sellerCabinetDistrict,
          hint: l.sellerCabinetDistrictHint,
          prefix: const Icon(AppIcons.mapTrifold, size: 20),
          textCapitalization: TextCapitalization.words,
        ),
      ],
    );
  }
}

/// Tillar: katakchalar (o'zbek, rus, ingliz, qoraqalpoq, turk, arab va
/// profildagi boshqalari). Natija — tanlangan kalitlar.
class _LanguagesSheet extends StatefulWidget {
  const _LanguagesSheet({required this.selected});

  final List<String> selected;

  @override
  State<_LanguagesSheet> createState() => _LanguagesSheetState();
}

class _LanguagesSheetState extends State<_LanguagesSheet> {
  late final List<String> _sel = [...widget.selected];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final keys = [...languageKeys, ...widget.selected.where((k) => !languageKeys.contains(k))];
    return ActionSheet(
      title: l.sellerCabinetLanguages,
      confirmLabel: l.commonDone,
      onConfirm: () => Navigator.of(context).pop(_sel),
      cancelLabel: l.commonCancel,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        for (final k in keys)
          TickCheckbox(
            value: _sel.contains(k),
            onChanged: (_) => setState(() => _sel.contains(k) ? _sel.remove(k) : _sel.add(k)),
            label: Text(languageLabel(l, k)),
          ),
      ],
    );
  }
}
