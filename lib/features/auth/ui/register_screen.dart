import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/regions/region_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_request.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/register_controller.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_done_view.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_feedback_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_flow_scaffold.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_message.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/flow_header.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/legal_doc_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_channel_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_status_line.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/pro_role_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/region_field.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_channel_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_channel_sheet_model.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_consent.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_role_slot.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/role_picker.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/smooth_size.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/ticking_builder.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_documents_controller.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/terms_sheet.dart';

/// Ro'yxatdan o'tish — bitta sahifada 2 qadam (2026-11-20, foydalanuvchi:
/// «Rolingizni tanlang» o'rniga alohida «Advokat yoki yuristmisiz?»,
/// ketma-ketlik va joylashuv ma'noliroq bo'lsin):
///
/// 1. **Hisob yaratish (forma):** sarlavha ostida rol joyi
///    ([RegisterRoleSlot]) — hamma standart holatda mijoz bo'lib ro'yxatdan
///    o'tadi; advokat va yurist uni bosib kasb oynasida ([ProRoleSheet]) o'z
///    rolini tanlaydi ("Mijoz sifatida davom etish" — qaytadi). Ostida ism va
///    familiya, viloyat (14 ta), telefon, parol va yagona rozilik: hujjat
///    nomlari bosilsa — hujjat oynasi, "Foydalanish shartlari" — guruh oynasi.
///    Roziliklar rolga qarab; ro'yxat kengaysa belgi olinadi va izoh chiqadi
///    (ko'rilmagan hujjatga rozilik bo'lmaydi).
///
///    422 `region_invalid` — viloyat maydoni ostida, forma o'sha maydonga
///    suriladi.
///
///    "Davom etish" faqat tekshiradi va kod oynasini ochadi
///    ([RegisterChannelSheet]: Telegram Verification Codes yoki SMS); "Kod
///    olish" = `register/start`. Raqam band (409) — oyna yopiladi, ogohlantirish
///    va "Kirish" shu formada, telefon maydoni ostida (raqam eslab qolinadi);
///    forma maydoniga tegishli 422 — maydon ostida; kanal ishlamasa (503),
///    429 va tarmoq xatosi — oynaning o'zida.
/// 2. **Kod:** 6 xonali kod (to'liq kiritilsa o'zi tekshiriladi) →
///    `register/verify`; "Kodni boshqa usulda olish" — yana kod oynasi.
///
/// Shu ma'lumotlarga amal qilayotgan kod bo'lsa, "Davom etish" oynasiz kod
/// qadamiga o'tadi; rol yoki ma'lumot o'zgarsa yangi kod 60 soniyalik
/// kutishdan keyin so'raladi. So'rovni oyna emas, sahifa yuboradi: oyna surib
/// yopilsa ham natija ko'rsatiladi.
///
/// Yakun: tokenlar — "Hisob yaratildi" va ilovaga (advokat/yurist —
/// cheklangan kabinetga) kiriladi; roli 2FA talab qilsa (428) — "Hisob
/// yaratildi", keyin kirish sahifasi; eski tokensiz javob — `/pending`.
///
/// Web manbasi (faqat backend shartnomasi): `law/components/register/RegisterFlow.tsx`.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

enum _Step { form, code, done }

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  /// Server (422) xatosi shu maydonlardan biriga tegishli bo'lsa — maydon
  /// ostida, aks holda umumiy xabar sifatida.
  static const _formFields = {'first_name', 'name', 'last_name', 'region', 'phone', 'password'};

  /// Forma va kod.
  static const _total = 2;

  /// "Hisob yaratildi" ko'rinib turadigan vaqt (keyin ilovaga kiriladi).
  static const _doneHold = Duration(milliseconds: 1300);

  final _form = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  /// Kod oynasi holati (oyna yopilsa ham sahifada qoladi).
  final _sheet = RegisterChannelSheetModel();

  _Step _step = _Step.form;
  bool _forward = true;

  /// Har o'tishda oshadi: qadam almashish animatsiyasi kaliti.
  int _nav = 0;

  // ── Forma
  RegisterRole _role = RegisterRole.client;
  UzRegion? _region;

  /// Formaga biror narsa yozilgan: chiqishdan oldin so'raladi.
  bool _dirty = false;

  /// Rozilik berilgan hujjatlar (slug'lar). Rol almashib ro'yxat kengaysa
  /// belgi o'z-o'zidan olinadi (ko'rilmagan hujjatga rozilik bo'lmaydi);
  /// qisqarsa — qoladi.
  Set<String>? _agreedSlugs;
  bool _consentError = false;

  /// Belgi rol tufayli olindi: rozilik ostida nega — izoh.
  bool _consentNotice = false;
  Map<String, String> _fieldErrors = const {};
  AuthFeedback? _formFeedback;

  /// Backend "bu raqam bilan hisob bor" (409) degan raqamlar (E.164). Shu raqam
  /// qayta yozilsa ogohlantirish darhol chiqadi, "Davom etish" formada
  /// to'xtaydi va kod so'ralmaydi (2026-11-19, foydalanuvchi: "bu foydalanuvchi
  /// bor" degan ogohlantirish formada chiqmayapti). Oldindan tekshiruvchi
  /// endpoint yo'q — birinchi marta buni `register/start` aniqlaydi.
  final Set<String> _takenPhones = {};

  /// Maydonlar joyi: xato bo'lsa birinchisiga aylantiriladi.
  BuildContext? _firstNameContext;
  BuildContext? _lastNameContext;
  BuildContext? _regionContext;
  BuildContext? _phoneContext;
  BuildContext? _passwordContext;
  BuildContext? _consentContext;
  BuildContext? _feedbackContext;

  // ── Kod oynasi
  OtpChannel? _channel;
  bool _sheetOpen = false;
  bool _roleSheetOpen = false;

  // ── Kod
  AuthFeedback? _codeFeedback;
  bool _codeError = false;

  /// Hisob yaratildi, kirish sahifasi ochiladi (428 — 2FA bilan kirish).
  bool _doneToLogin = false;

  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(_onCodeChanged);
    _phone.addListener(_onPhoneChanged);
    for (final c in [_firstName, _lastName, _phone, _password]) {
      c.addListener(_syncDirty);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      // Kasb oynasi va rol joyidagi rasmlar darhol ko'rinsin.
      RolePicker.precache(context);
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _password.dispose();
    _code.dispose();
    _sheet.dispose();
    super.dispose();
  }

  void _onCodeChanged() {
    if (!mounted) return;
    setState(() {
      // Yozish boshlansa rad etilgan kod xatosi olib tashlanadi.
      if (_code.text.isNotEmpty && _codeError) {
        _codeError = false;
        _codeFeedback = null;
      }
    });
  }

  bool get _phoneTaken => _takenPhones.contains(normUzPhone(_phone.text));

  bool get _phoneExistsShown => _formFeedback?.kind == AuthFeedbackKind.phoneExists;

  /// Band raqam o'zgartirilsa ogohlantirish yo'qoladi, qayta yozilsa — darhol chiqadi.
  void _onPhoneChanged() {
    if (!mounted || _takenPhones.isEmpty) return;
    final taken = _phoneTaken;
    if (taken == _phoneExistsShown) return;
    setState(() => _formFeedback = taken ? const AuthFeedback(AuthFeedbackKind.phoneExists) : null);
  }

  void _syncDirty() {
    if (!mounted) return;
    final dirty = [_firstName, _lastName, _phone, _password].any((c) => c.text.isNotEmpty) || _region != null;
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  /// Matn kattaligi (1 — oddiy).
  double get _textScale => MediaQuery.textScalerOf(context).scale(14) / 14;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  // ── Navigatsiya

  /// [keepFocus] — keyingi qadamning o'z maydoni fokus oladi (klaviatura
  /// yopilib-ochilmaydi).
  void _goTo(_Step next, {bool keepFocus = false}) {
    if (!mounted || next == _step) return;
    if (!keepFocus) FocusScope.of(context).unfocus();
    setState(() {
      _forward = next.index > _step.index;
      _step = next;
      _nav++;
    });
  }

  bool get _busy {
    final s = ref.read(registerControllerProvider);
    return s.starting || s.verifying || s.resending;
  }

  void _back() {
    if (_busy) return;
    switch (_step) {
      case _Step.form:
        if (_dirty) {
          _confirmLeave();
        } else {
          _leave();
        }
      case _Step.code:
        _goTo(_Step.form);
      case _Step.done:
        break;
    }
  }

  /// Yozilgan ma'lumot bor: tasdiqlansa chiqiladi (yagona qizil "Saqlanmagan
  /// o'zgarishlar" oynasi — [showDiscardSheet]).
  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (ok && mounted) _leave();
  }

  /// Oqimdan chiqish: ochilgan joyiga (xush kelibsiz yoki kirish sahifasi).
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.welcome);
    }
  }

  // ── Rol va roziliklar

  static ConsentAudience _audienceOf(RegisterRole r) => switch (r) {
    RegisterRole.client => ConsentAudience.client,
    RegisterRole.lawyer => ConsentAudience.lawyer,
    RegisterRole.advocate => ConsentAudience.advocate,
  };

  /// Rol uchun joriy hujjatlar. Yuklab bo'lmasa — bo'sh qatorlar: ular ham
  /// rozilik talab qiladi, lekin navbatga yozilmaydi (birinchi kirishda
  /// rozilik oynasi so'raydi).
  List<ConsentDoc> _consentItems(AsyncValue<List<ConsentDoc>> docs, [RegisterRole? role]) {
    final all = docs.value;
    final mine = all == null ? const <ConsentDoc>[] : ConsentRules.consentsFor(all, _audienceOf(role ?? _role));
    if (mine.isNotEmpty) return mine;
    return [for (final s in ConsentRules.placeholderSlugs) ConsentDoc.placeholder(s)];
  }

  /// Belgi [items] ning hammasini qamraydi (ro'yxat qisqarsa ham belgi qoladi).
  bool _agreedTo(List<ConsentDoc> items) {
    final agreed = _agreedSlugs;
    return agreed != null && items.isNotEmpty && items.every((d) => agreed.contains(d.slug));
  }

  /// "Advokat yoki yuristmisiz?" → kasb oynasi.
  Future<void> _pickRole() async {
    if (_roleSheetOpen) return;
    FocusScope.of(context).unfocus();
    _roleSheetOpen = true;
    final r = await showProRoleSheet(context, current: _role);
    _roleSheetOpen = false;
    if (r != null && mounted) _applyRole(r);
  }

  /// Rol darhol almashadi; yozilganlar, viloyat va band raqamlar saqlanadi.
  void _applyRole(RegisterRole next) {
    if (next == _role) return;
    final docs = ref.read(currentLegalDocsProvider);
    final wasAgreed = _agreedTo(_consentItems(docs));
    setState(() {
      _role = next;
      _consentError = false;
      if (!_phoneExistsShown) _formFeedback = null;
      // Izoh belgi qayta qo'yilguncha qoladi (advokat → yurist ham): yangi
      // rol hujjatlari hamon belgilanmagan bo'lsa — sababi ko'rinib tursin.
      _consentNotice = (wasAgreed || _consentNotice) && !_agreedTo(_consentItems(docs, next));
    });
    HapticFeedback.selectionClick();
  }

  // ── Forma

  /// Forma "Davom etish": faqat tekshiradi va saqlaydi; kod oynada so'raladi.
  void _submitForm() {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final items = _consentItems(ref.read(currentLegalDocsProvider));
    final consentOk = _agreedTo(items);
    final taken = _phoneTaken;
    setState(() {
      _formFeedback = taken ? const AuthFeedback(AuthFeedbackKind.phoneExists) : null;
      _fieldErrors = const {};
      _consentError = !consentOk;
    });
    final invalid = _form.currentState?.validateGranularly() ?? const <FormFieldState<Object?>>{};
    if (invalid.isNotEmpty) {
      // Ekrandagi birinchi xato maydon ko'rinsin.
      _reveal(_topmost(invalid).context);
      return;
    }
    if (taken) {
      _reveal(_phoneContext);
      return;
    }
    if (!consentOk) {
      _reveal(_consentContext);
      return;
    }
    final ctrl = ref.read(registerControllerProvider.notifier);
    final draft = RegisterRequest(
      role: _role,
      firstName: _firstName.text.trim(),
      lastName: _lastName.text.trim(),
      region: _region?.wire ?? '',
      phone: normUzPhone(_phone.text),
      password: _password.text,
      // Kanal kod oynasida tanlanadi; bu faqat boshlang'ich qiymat.
      channel: ctrl.requestedChannel ?? _channel ?? OtpChannel.preferred,
    );
    ctrl.prepare(
      draft,
      consents: [
        for (final d in items)
          if (!d.isPlaceholder) d,
      ],
    );
    // Shu ma'lumotlarga kod allaqachon berilgan: oynasiz va so'rovsiz kodga.
    if (ctrl.hasLiveCodeFor(draft, DateTime.now())) {
      setState(() {
        _codeFeedback = null;
        _codeError = false;
      });
      _goTo(_Step.code, keepFocus: true);
      return;
    }
    _openChannelSheet(fromCode: false);
  }

  /// Ekranda eng yuqoridagi maydon (ism va familiya bir qatorda — chapdagisi).
  static FormFieldState<Object?> _topmost(Set<FormFieldState<Object?>> fields) {
    double top(FormFieldState<Object?> f) {
      final box = f.context.findRenderObject();
      return box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero).dy : double.infinity;
    }

    return fields.reduce((a, b) => top(b) < top(a) - 0.5 ? b : a);
  }

  void _reveal(BuildContext? target) {
    if (target == null || !target.mounted) return;
    Scrollable.ensureVisible(
      target,
      alignment: 0.2,
      duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  /// Birinchi xato (ekrandagi tartibda): maydon, band raqam yoki umumiy xabar.
  void _revealFirstError() {
    final e = _fieldErrors;
    final target = e.containsKey('first_name') || e.containsKey('name')
        ? _firstNameContext
        : e.containsKey('last_name')
        ? _lastNameContext
        : e.containsKey('region')
        ? _regionContext
        : e.containsKey('phone') || _phoneExistsShown
        ? _phoneContext
        : e.containsKey('password')
        ? _passwordContext
        : _feedbackContext;
    _reveal(target);
  }

  /// Forma maydoniga tegishli xato (409, 422): kod oynasi yoki kod qadamidan
  /// formaga qaytiladi.
  void _showFormError(AuthFeedback f) {
    final lang = Localizations.localeOf(context).languageCode;
    final ctrl = ref.read(registerControllerProvider.notifier);
    setState(() {
      if (f.kind == AuthFeedbackKind.validation) {
        // Kodli 422 (`region_invalid`) maydon xatosiga aylanadi — `fieldErrorsOf`
        // kod ko'rinishidagi xabarni tashlab yuboradi.
        final fields = {
          ...fieldErrorsOf(f.error, lang),
          if (isRegionInvalid(f.error)) 'region': AppLocalizations.of(context).authRegionInvalid,
        };
        _fieldErrors = fields;
        // Maydoni formada yo'q xato (masalan, `role`) — umumiy xabar.
        _formFeedback = fields.isEmpty || fields.keys.any((k) => !_formFields.contains(k)) ? f : null;
      } else if (f.kind == AuthFeedbackKind.phoneExists) {
        _takenPhones.add(ctrl.draft?.phone ?? normUzPhone(_phone.text));
        // Raqam shu orada o'zgartirilgan bo'lsa — ogohlantirish yo'q (raqam eslab qolinadi).
        _formFeedback = _phoneTaken ? f : null;
      } else {
        _formFeedback = f;
      }
    });
    // Forma qurilgach — birinchi xato (band raqamda — telefon maydoni) ko'rinsin.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealFirstError();
    });
    _goTo(_Step.form);
  }

  /// Umumiy xabar matni: 422 da formada maydoni yo'q xatolar (masalan, `role`).
  String _formFeedbackText(AuthFeedback f) {
    if (f.kind == AuthFeedbackKind.validation) {
      final rest = [
        for (final e in _fieldErrors.entries)
          if (!_formFields.contains(e.key)) e.value,
      ];
      if (rest.isNotEmpty) return rest.join('\n');
    }
    return authFeedbackText(context, f);
  }

  // ── Kod oynasi

  Future<void> _openChannelSheet({required bool fromCode}) async {
    if (_sheetOpen || !mounted) return;
    // Klaviatura oynani yopib qo'ymasin.
    FocusScope.of(context).unfocus();
    final requested = ref.read(registerControllerProvider.notifier).requestedChannel;
    final OtpChannel pick;
    if (fromCode) {
      // "Boshqa usul": amal qilayotgan kod kanalidan boshqasi.
      pick = OtpChannel.offered.firstWhere((c) => c != requested, orElse: () => OtpChannel.preferred);
    } else {
      final c = _channel ?? requested ?? OtpChannel.preferred;
      // Ro'yxatda yo'q kanal (Telegram bot) tanlanmaydi.
      pick = OtpChannel.offered.contains(c) ? c : OtpChannel.preferred;
    }
    _sheet
      ..onCodeStep = fromCode
      ..select(pick)
      ..feedback = null;
    _sheetOpen = true;
    await showRegisterChannelSheet(context, model: _sheet, onSend: _sendCode);
    _sheetOpen = false;
  }

  /// Kod oynasidagi "Kod olish". So'rovni sahifa yuboradi va natijani o'zi
  /// ko'rsatadi — oyna surib yopilgan bo'lsa ham.
  Future<void> _sendCode(OtpChannel c) async {
    final ctrl = ref.read(registerControllerProvider.notifier);
    if (ref.read(registerControllerProvider).starting) return;
    // Kutish (429 yoki boshqa kanal/ma'lumot uchun 60 s): tugma sanaydi.
    if (ctrl.startWaitFor(c, DateTime.now()) > 0) {
      _sheet.select(c);
      return;
    }
    final before = ref.read(registerControllerProvider).challenge?.verificationId ?? '';
    _channel = c;
    _sheet.select(c);
    final f = await ctrl.startVia(c);
    if (!mounted) return;
    if (f == null) {
      final id = ref.read(registerControllerProvider).challenge?.verificationId ?? '';
      if (id.isEmpty) return;
      _sheet.close();
      if (_step == _Step.form) {
        setState(() {
          _codeFeedback = null;
          _codeError = false;
        });
        _goTo(_Step.code, keepFocus: true);
      } else if (id != before) {
        // Kod qadamida yangi kod: eski kod endi amal qilmaydi.
        _code.clear();
        setState(() {
          _codeFeedback = const AuthFeedback(AuthFeedbackKind.resent);
          _codeError = false;
        });
      }
      return;
    }
    if (f.kind == AuthFeedbackKind.phoneExists || (f.kind == AuthFeedbackKind.validation && !_channelOnly(f))) {
      _sheet.close();
      _showFormError(f);
      return;
    }
    if (_sheetOpen) {
      _sheet.feedback = f;
    } else {
      showSnack(context, authFeedbackText(context, f));
    }
  }

  /// 422 faqat kanal haqida (`otp_delivery_method`): xato oynada qoladi.
  bool _channelOnly(AuthFeedback f) {
    final fields = fieldErrorsOf(f.error, Localizations.localeOf(context).languageCode);
    return fields.isNotEmpty && fields.keys.every((k) => k == 'otp_delivery_method');
  }

  // ── Kod

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (!Validators.isOtpCode(code)) return;
    setState(() {
      _codeFeedback = null;
      _codeError = false;
    });
    final ctrl = ref.read(registerControllerProvider.notifier);
    final out = await ctrl.verify(code);
    if (!mounted) return;
    // Viloyat noto'g'ri (422 `region_invalid`): SMS kod emas — forma qadamiga.
    if (out.formInvalid) {
      _showFormError(out.feedback!);
      return;
    }
    switch (out.next) {
      case RegisterNext.home:
        _code.clear();
        _goTo(_Step.done);
        await Future<void>.delayed(_doneHold);
        if (!mounted) return;
        // Muvaffaqiyatda router o'zi bosh sahifaga (yoki rozilik oynasiga) olib boradi.
        if (!await ctrl.completeSignIn() && mounted) context.go(Routes.login);
      case RegisterNext.login when out.created:
        // Hisob yaratildi, roli 2FA talab qiladi: avval "Hisob yaratildi", keyin kirish.
        _code.clear();
        setState(() => _doneToLogin = true);
        _goTo(_Step.done);
        await Future<void>.delayed(_doneHold);
        if (mounted) context.go(Routes.login);
      case RegisterNext.login:
        _code.clear();
        context.go(Routes.login);
      case RegisterNext.pending:
        _code.clear();
        context.go(Routes.pending);
      case RegisterNext.stay:
        final f = out.feedback;
        if (f == null) return;
        if (f.clearCode) _code.clear();
        setState(() {
          _codeFeedback = f;
          _codeError = f.clearCode;
        });
    }
  }

  Future<void> _resend() async {
    setState(() {
      _codeFeedback = null;
      _codeError = false;
    });
    final f = await ref.read(registerControllerProvider.notifier).resend();
    if (!mounted || f == null) return;
    // Raqam band ekan: ogohlantirish formada, telefon ostida.
    if (f.kind == AuthFeedbackKind.phoneExists) {
      _showFormError(f);
      return;
    }
    // Qayta yuborishda kodli 422 (viloyat) — formada, maydon ostida.
    if (isRegionInvalid(f.error)) {
      _showFormError(AuthFeedback(AuthFeedbackKind.validation, error: f.error));
      return;
    }
    if (f.kind == AuthFeedbackKind.resent) _code.clear();
    setState(() => _codeFeedback = f);
  }

  Future<void> _openTelegram(String link) async {
    final failed = AppLocalizations.of(context).commonLinkFailed;
    final ok = await Links.openTelegram(link);
    if (!ok && mounted) showSnack(context, failed);
  }

  // ── Build

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Oqim davomida holat (va forma qoralamasi) saqlanadi.
    final state = ref.watch(registerControllerProvider);
    final docs = ref.watch(currentLegalDocsProvider);
    final done = _step == _Step.done;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: AuthFlowScaffold(
          stepKey: _nav,
          forward: _forward,
          step: done ? null : _step.index + 1,
          total: _total,
          canPop: _step == _Step.form && !_dirty,
          onBack: done ? null : _back,
          bottom: switch (_step) {
            _Step.form => _formActions(l, state),
            _Step.code => _codeAction(l, state),
            _Step.done => null,
          },
          child: switch (_step) {
            _Step.form => _formStep(l, docs, state),
            _Step.code => _codeStep(l, state),
            _Step.done => AuthDoneView(
              title: l.authRegisterDoneTitle,
              subtitle: _doneToLogin ? l.authOpeningLogin : l.authSigningIn,
            ),
          },
        ),
      ),
    );
  }

  // 1. Forma

  /// Pastki panelda faqat "Davom etish": panel balandligi klaviaturaga
  /// bog'liq emas (klaviatura yopilganda tugma ikkinchi marta sakramaydi) va
  /// kichik ekranda forma uchun joy ko'proq.
  Widget _formActions(AppLocalizations l, RegisterState state) =>
      AppButton(label: l.commonContinue, wrapLabel: true, loading: state.starting, onPressed: _submitForm);

  /// "Hisobingiz bormi? Kirish" — forma oxirida. Band raqam ogohlantirishida
  /// o'z "Kirish"i bor: unda bu qator yashiriladi (sahifada doim bitta "Kirish").
  Widget _loginRow(AppLocalizations l) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          l.authHaveAccount,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        TextButton(onPressed: () => context.go(Routes.login), child: Text(l.authGoLogin)),
      ],
    );
  }

  Widget _formStep(AppLocalizations l, AsyncValue<List<ConsentDoc>> docs, RegisterState state) {
    final items = _consentItems(docs);
    final docsLoading = docs.isLoading && !docs.hasValue;
    final busy = state.starting || state.verifying || state.resending;
    // Kod so'ralmoqda (oyna surib yopilgan bo'lsa ham): forma qulflanadi —
    // kod aynan yuborilgan ma'lumotlarga beriladi.
    final editable = !state.starting;
    final agreed = _agreedTo(items);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlowHeader(title: l.authCreateAccount, subtitle: l.authRegisterSubtitle),
        // «Rolingizni tanlang» o'rnida: advokat va yurist uchun alohida kirish.
        RegisterRoleSlot(role: _role, onTap: busy ? null : _pickRole),
        const SizedBox(height: 22),
        _nameRow(l, enabled: editable),
        const SizedBox(height: 14),
        Builder(
          builder: (context) {
            _regionContext = context;
            return RegionField(
              value: _region,
              errorText: _fieldErrors['region'],
              enabled: editable,
              onChanged: (r) {
                setState(() => _region = r);
                _syncDirty();
              },
            );
          },
        ),
        const SizedBox(height: 14),
        Builder(
          builder: (context) {
            _phoneContext = context;
            return PhoneField(
              controller: _phone,
              errorText: _fieldErrors['phone'],
              hasError: _phoneExistsShown,
              enabled: editable,
              textInputAction: TextInputAction.next,
            );
          },
        ),
        // Band raqam: ogohlantirish va "Kirish" aynan telefon maydoni ostida.
        SmoothSize(
          child: _phoneExistsShown
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: AuthMessage(
                      text: authFeedbackText(context, _formFeedback!),
                      actions: [TextButton(onPressed: () => context.go(Routes.login), child: Text(l.authGoLogin))],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 14),
        Builder(
          builder: (context) {
            _passwordContext = context;
            return PasswordField(
              controller: _password,
              label: l.commonPassword,
              helperText: l.authPasswordHint,
              errorText: _fieldErrors['password'],
              enabled: editable,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: (v) => Validators.password(l, v),
            );
          },
        ),
        const SizedBox(height: 10),
        Builder(
          builder: (context) {
            _consentContext = context;
            final pro = l.authConsentAddedForPro(l.legalDocTerms);
            return RegisterConsent(
              docs: items,
              value: agreed,
              loading: docsLoading,
              onOpenDoc: (doc) => showLegalDocSheet(context, doc),
              onOpenTerms: (docs) => showTermsSheet(context, docs),
              onRetry: docs.hasError && !docs.isLoading ? () => ref.invalidate(currentLegalDocsProvider) : null,
              // Belgi rol tufayli olingan bo'lsa — xatoda ham sababi (qizil).
              errorText: _consentError ? (_consentNotice ? pro : l.authConsentMissing) : null,
              notice: _consentNotice ? pro : null,
              onChanged: docsLoading || !editable
                  ? null
                  : (v) => setState(() {
                      _agreedSlugs = v ? {for (final d in items) d.slug} : null;
                      if (v) {
                        _consentError = false;
                        _consentNotice = false;
                      }
                    }),
            );
          },
        ),
        if (_formFeedback != null && !_phoneExistsShown) ...[
          const SizedBox(height: 12),
          Builder(
            builder: (context) {
              _feedbackContext = context;
              return AuthMessage(text: _formFeedbackText(_formFeedback!));
            },
          ),
        ],
        if (!_phoneExistsShown) ...[const SizedBox(height: 16), _loginRow(l)],
      ],
    );
  }

  /// Ism va familiya: joy yetsa yonma-yon, aks holda (tor ekran, katta matn)
  /// ustma-ust — yorliq maydonga sig'sin.
  Widget _nameRow(AppLocalizations l, {required bool enabled}) => LayoutBuilder(
    builder: (context, c) {
      final scaler = MediaQuery.textScalerOf(context);
      final painter = TextPainter(textDirection: Directionality.of(context), textScaler: scaler, maxLines: 1);
      double width(String s) {
        painter
          ..text = TextSpan(text: s, style: Theme.of(context).textTheme.bodyLarge)
          ..layout();
        return painter.width;
      }

      final labelWidth = math.max(width(l.authFirstName), width(l.authLastName));
      painter.dispose();
      final side = _textScale <= 1.3 && labelWidth + 40 <= (c.maxWidth - 12) / 2;
      final first = Builder(
        builder: (context) {
          _firstNameContext = context;
          return AppTextField(
            controller: _firstName,
            label: l.authFirstName,
            errorText: _fieldErrors['first_name'] ?? _fieldErrors['name'],
            enabled: enabled,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.givenName],
            validator: (v) => Validators.required(l, v),
          );
        },
      );
      final last = Builder(
        builder: (context) {
          _lastNameContext = context;
          return AppTextField(
            controller: _lastName,
            label: l.authLastName,
            errorText: _fieldErrors['last_name'],
            enabled: enabled,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.familyName],
            validator: (v) => Validators.required(l, v),
          );
        },
      );
      if (side) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: last),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: 14), last],
      );
    },
  );

  // 2. Kod

  Widget _codeStep(AppLocalizations l, RegisterState state) {
    final via = state.sentVia ?? OtpChannel.preferred;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlowHeader(title: l.authOtpTitle, subtitle: otpSentTo(l, via, maskUzPhone(state.phone))),
        TickingBuilder(
          builder: (context, now) {
            final expired = state.clock.isExpired(now);
            final link = state.telegramLink;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (via == OtpChannel.telegramBot && link.isNotEmpty && !expired && !state.locked) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    onPressed: () => _openTelegram(link),
                    icon: const Icon(AppIcons.telegram, size: 20),
                    label: Text(l.authOpenTelegram),
                  ),
                  const SizedBox(height: 20),
                ],
                if (state.locked) ..._locked(l, state, now) else ..._codeEntry(l, state, now),
              ],
            );
          },
        ),
      ],
    );
  }

  /// 3 marta noto'g'ri kod: blok tugaguncha kod kiritilmaydi, keyin yangi kod.
  List<Widget> _locked(AppLocalizations l, RegisterState state, DateTime now) {
    final blocked = state.clock.blockedIn(now);
    return [
      AuthMessage(
        text: blocked > 0
            ? '${l.authOtpBlockedTitle}\n${l.authOtpBlockedFor(otpClockText(blocked))}'
            : '${l.authOtpBlockedOver}\n${l.authOtpBlockedOverText}',
        error: blocked > 0,
      ),
      if (_codeFeedback != null && blocked > 0) ...[
        const SizedBox(height: 8),
        Text(authFeedbackText(context, _codeFeedback!)),
      ],
    ];
  }

  List<Widget> _codeEntry(AppLocalizations l, RegisterState state, DateTime now) {
    final blocked = state.clock.blockedIn(now) > 0;
    final expired = state.clock.isExpired(now);
    final busy = state.verifying || state.resending || state.starting;
    final inputOn = !busy && !blocked && !expired;
    return [
      OtpField(
        // Yangi kod — yangi maydon (fokus bilan): eski kod qoldig'i qolmaydi.
        key: ValueKey(state.challenge?.verificationId),
        controller: _code,
        enabled: inputOn,
        hasError: _codeError,
        onCompleted: (_) => _verify(),
      ),
      const SizedBox(height: 14),
      Center(child: OtpStatusLine(clock: state.clock)),
      if (_codeFeedback != null) ...[
        const SizedBox(height: 14),
        AuthMessage(text: authFeedbackText(context, _codeFeedback!), error: _codeFeedback!.isError),
      ],
      const SizedBox(height: 18),
      Center(
        child: OtpTimer(
          resendAt: state.clock.resendAt ?? now,
          onResend: _resend,
          resendLabel: l.authOtpResend,
          waitLabel: l.authOtpResendIn,
          // Kod holati qatori va kod oynasi bilan bir xil sanoq: 1:00 → 0:59.
          format: otpClockText,
          busy: busy,
        ),
      ),
      Center(
        child: TextButton(
          onPressed: busy ? null : () => _openChannelSheet(fromCode: true),
          child: Text(l.authOtherMethod, textAlign: TextAlign.center),
        ),
      ),
    ];
  }

  Widget _codeAction(AppLocalizations l, RegisterState state) => TickingBuilder(
    builder: (context, now) {
      if (state.locked) {
        // Blok tugagach — yangi kod; tugaguncha tugma kutadi.
        final blocked = state.clock.blockedIn(now) > 0;
        return AppButton(
          label: blocked ? l.commonConfirm : l.authOtpNewCode,
          wrapLabel: true,
          loading: state.resending,
          onPressed: blocked ? null : _resend,
        );
      }
      final ready =
          !state.resending &&
          !state.starting &&
          state.clock.blockedIn(now) <= 0 &&
          !state.clock.isExpired(now) &&
          Validators.isOtpCode(_code.text);
      return AppButton(
        label: l.commonConfirm,
        wrapLabel: true,
        loading: state.verifying,
        onPressed: ready ? _verify : null,
      );
    },
  );
}
