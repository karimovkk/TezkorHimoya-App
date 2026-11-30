import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/organization.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/org_providers.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';

/// [OrganizationFormScreen] natijasi: yaratilgan tashkilot yoki — yaratish bu
/// hisob uchun yopiq (403, tugma yashiriladi).
class OrganizationFormResult {
  const OrganizationFormResult({this.organization, this.denied = false});

  final Organization? organization;
  final bool denied;
}

/// "Yangi tashkilot" — alohida sahifa (seller formalari kabi): nomi
/// (majburiy), turi (advokat tashkiloti — web shunday yuboradi), telefon,
/// STIR, viloyat (14 ta, tanlash oynasi) va manzil → `POST /organizations`.
/// Saqlanmagan o'zgarish bilan chiqishda — "Saqlanmagan o'zgarishlar" oynasi.
class OrganizationFormScreen extends ConsumerStatefulWidget {
  const OrganizationFormScreen({super.key});

  @override
  ConsumerState<OrganizationFormScreen> createState() => _OrganizationFormScreenState();
}

class _OrganizationFormScreenState extends ConsumerState<OrganizationFormScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _inn = TextEditingController();
  final _address = TextEditingController();
  String _region = '';
  bool _sending = false;
  bool _leaving = false;
  bool _tried = false;
  String _error = '';
  Map<String, String> _fieldErrors = const {};

  bool get _dirty =>
      _name.text.trim().isNotEmpty ||
      _phone.text.trim().isNotEmpty ||
      _inn.text.trim().isNotEmpty ||
      _address.text.trim().isNotEmpty ||
      _region.isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _inn.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  String? _phoneError(AppLocalizations l) {
    final digits = uzSubscriber(_phone.text);
    if (digits.isEmpty || digits.length == 9) return _fieldErrors['phone'];
    return l.commonPhoneInvalid;
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _tried = true;
      _error = '';
    });
    if (_name.text.trim().isEmpty || _phoneError(l) != null) return;
    final digits = uzSubscriber(_phone.text);
    setState(() => _sending = true);
    try {
      final org = await ref
          .read(organizationsProvider.notifier)
          .create(
            OrganizationInput(
              name: _name.text,
              phone: digits.isEmpty ? '' : normUzPhone(digits),
              inn: _inn.text,
              region: _region,
              address: _address.text,
            ),
          );
      if (!mounted) return;
      setState(() => _leaving = true);
      Navigator.of(context).pop(OrganizationFormResult(organization: org));
    } catch (e) {
      if (!mounted) return;
      if (e is ApiError && e.isForbidden && !e.isRoleDenied) {
        setState(() => _leaving = true);
        Navigator.of(context).pop(const OrganizationFormResult(denied: true));
        return;
      }
      setState(() {
        _fieldErrors = fieldErrorsOf(e, lang);
        final text = errorText(context, e);
        _error = [l.organizationCreateFailed, if (_fieldErrors.isEmpty && text.isNotEmpty) text].join('. ');
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final nameError = _tried && _name.text.trim().isEmpty ? l.organizationNameRequired : _fieldErrors['name'];
    return PopScope(
      canPop: !_sending && (_leaving || !_dirty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_sending) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.organizationCreate)),
        bottomNavigationBar: CabinetBottomBar(
          child: WideButton(
            label: l.commonSave,
            icon: AppIcons.check,
            busy: _sending,
            onPressed: _sending ? null : _save,
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            AppTextField(
              controller: _name,
              label: l.organizationName,
              errorText: nameError,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 18),
            RowsCaption(l.organizationType),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
              child: Row(
                children: [
                  Icon(AppIcons.organization, size: 20, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.organizationTypeAdvocates,
                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            PhoneField(
              controller: _phone,
              label: '${l.organizationPhone} (${l.organizationOptional})',
              errorText: _tried ? _phoneError(l) : _fieldErrors['phone'],
              simHint: false,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 18),
            AppTextField(
              controller: _inn,
              label: '${l.organizationInn} (${l.organizationOptional})',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(14)],
              errorText: _fieldErrors['inn'],
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 18),
            AppSelectField<String>(
              label: '${l.organizationRegion} (${l.organizationOptional})',
              sheetTitle: l.organizationRegion,
              prefixIcon: AppIcons.place,
              value: _region.isEmpty ? null : _region,
              fitValue: true,
              errorText: _fieldErrors['region'],
              options: [for (final k in regionKeys) SelectOption(value: k, label: regionLabel(l, k))],
              onChanged: (v) => setState(() => _region = v ?? ''),
            ),
            const SizedBox(height: 18),
            AppTextField(
              controller: _address,
              label: '${l.organizationAddress} (${l.organizationOptional})',
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              errorText: _fieldErrors['address'],
              onChanged: (_) => setState(() {}),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 16),
              StateBar(icon: AppIcons.warning, title: '', text: _error, tone: StateBarTone.danger),
            ],
          ],
        ),
      ),
    );
  }
}
