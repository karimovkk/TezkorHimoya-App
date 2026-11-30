import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_rules.dart';

/// "Profilni tahrirlash" → "Shaxsiy ma'lumotlar" maydonlarining holati:
/// familiya, ism, otasining ismi va e-pochta (web `SellerProfileEditor`,
/// "personal" bo'limi). Formaning o'zi yaratadi va [dispose] qiladi.
///
/// Ism backendda BITTA `name` (hisob yozuvi): ochilganda [SellerFullName.split]
/// bilan ajratiladi, saqlashda [name] `joined` bo'lib yuboriladi (web bilan
/// bir xil tartib — "Ism Familiya Otasining ismi"). E-pochta — o'sha yozuvda
/// (`PUT /clients/me {email}`); bo'sh — o'chiriladi.
class SellerIdentityDraft {
  SellerIdentityDraft({required String name, required String email})
    : _initialName = SellerFullName.split(name),
      _initialEmail = email.trim() {
    lastName = TextEditingController(text: _initialName.lastName);
    firstName = TextEditingController(text: _initialName.firstName);
    middleName = TextEditingController(text: _initialName.middleName);
    this.email = TextEditingController(text: _initialEmail);
  }

  final SellerFullName _initialName;
  final String _initialEmail;

  late final TextEditingController lastName;
  late final TextEditingController firstName;
  late final TextEditingController middleName;
  late final TextEditingController email;

  List<TextEditingController> get controllers => [lastName, firstName, middleName, email];

  /// Hozirgi qiymat (bo'shliqlar olib tashlangan).
  SellerFullName get name => SellerFullName(
    lastName: lastName.text.trim(),
    firstName: firstName.text.trim(),
    middleName: middleName.text.trim(),
  );

  /// Saqlanadigan to'liq ism ("Ism Familiya Otasining ismi").
  String get fullName => name.joined;

  /// Ism o'zgardimi (bo'shliqlar farqi o'zgarish emas).
  bool get nameChanged => fullName != _initialName.joined;

  String get emailValue => email.text.trim();

  bool get emailChanged => emailValue != _initialEmail;

  bool get changed => nameChanged || emailChanged;

  /// Saqlash mumkin: ism faqat o'zgargan bo'lsa tekshiriladi (eski bir so'zli
  /// ism bilan ham boshqa maydonlar saqlanaversin), e-pochta — doim.
  bool get valid => (!nameChanged || name.valid) && sellerEmailValid(emailValue);

  /// Hamma maydon o'zgarishini tinglash (forma "o'zgardi" belgisi uchun).
  void addListener(VoidCallback listener) {
    for (final c in controllers) {
      c.addListener(listener);
    }
  }

  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
  }
}

/// "SHAXSIY MA'LUMOTLAR" guruhi: katta harfli sarlavha, oq karta — Familiya,
/// Ism, Otasining ismi (ixtiyoriy), Email — va ostida izoh: profildagi
/// to'liq ism qanday ko'rinishi va e-pochta mijozlarga ko'rinmasligi.
///
/// Xatolar [showErrors] bo'lgach (birinchi "Saqlash"dan keyin) ko'rinadi:
/// familiya va ism majburiy, har biri kamida 2 harf; otasining ismi yozilsa
/// — u ham; e-pochta shakli. [serverErrors] — 422 maydon xatolari (`name`,
/// `email`). [emailKey] — "Profil N% to'ldirilgan" dan e-pochtaga surish
/// uchun. Hech narsa "…" bilan kesilmaydi.
class SellerIdentityGroup extends StatelessWidget {
  const SellerIdentityGroup({
    super.key,
    required this.draft,
    this.showErrors = false,
    this.serverErrors = const {},
    this.emailKey,
    this.enabled = true,
  });

  final SellerIdentityDraft draft;
  final bool showErrors;
  final Map<String, String> serverErrors;
  final Key? emailKey;

  /// Saqlanayotganda — o'zgartirilmaydi.
  final bool enabled;

  static const _person = 'assets/images/glyphs/person.png';
  static const _mail = 'assets/images/glyphs/envelope.png';

  static String? issueText(AppLocalizations l, NamePartIssue? issue, {required String empty}) => switch (issue) {
    NamePartIssue.empty => empty,
    NamePartIssue.short => l.profileNameShort,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final n = draft.name;
    final check = showErrors && draft.nameChanged;
    final lastError = check ? issueText(l, n.lastNameIssue, empty: l.sellerProfileV3LastNameRequired) : null;
    final firstError = check ? issueText(l, n.firstNameIssue, empty: l.sellerProfileV3FirstNameRequired) : null;
    final middleError = check ? issueText(l, n.middleNameIssue, empty: '') : null;
    final emailError =
        serverErrors['email'] ?? (showErrors && !sellerEmailValid(draft.emailValue) ? l.profileEmailInvalid : null);
    final nameError = serverErrors['name'];
    final shown = draft.fullName;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final notes = [if (shown.isNotEmpty) l.sellerProfileV3NameShown(shown), l.sellerProfileV3EmailNote];
    // 2026-11-28: forma to'plamida — glifli qatorlar, oq karta, ostida izoh (kulrang KATTA HARF sarlavha yo'q).
    return FormSection(
      title: l.sellerProfileV3EditPersonal,
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (nameError != null) FormRowError(nameError),
            for (final n in notes) Text(n, style: muted),
          ],
        ),
      ),
      children: [
        FormTextRow(
          image: _person,
          label: l.sellerProfileV3FieldLastName,
          controller: draft.lastName,
          hint: l.profileNotSet,
          error: lastError,
          enabled: enabled,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        FormTextRow(
          image: _person,
          label: l.sellerProfileV3FieldFirstName,
          controller: draft.firstName,
          hint: l.profileNotSet,
          error: firstError,
          enabled: enabled,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        FormTextRow(
          image: _person,
          label: l.sellerProfileV3FieldMiddleName,
          controller: draft.middleName,
          hint: l.sellerProfileV3OptionalHint,
          error: middleError,
          enabled: enabled,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        KeyedSubtree(
          key: emailKey,
          child: FormTextRow(
            image: _mail,
            label: l.profileEmail,
            controller: draft.email,
            hint: l.sellerProfileV3EmailHint,
            error: emailError,
            enabled: enabled,
            keyboardType: TextInputType.emailAddress,
            textCapitalization: TextCapitalization.none,
            textInputAction: TextInputAction.done,
          ),
        ),
      ],
    );
  }
}
