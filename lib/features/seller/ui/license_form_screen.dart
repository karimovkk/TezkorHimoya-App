import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_rules.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_evidence.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_fields.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/license_flow_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/license_flow_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/practice_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/date_field.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/evidence_chip.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/pick_upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// Guvohnoma formasini alohida sahifada ochadi (2026-11-21 — to'liq ekranli
/// Material oyna o'rniga, ildiz navigatorida). [sourceId] — qayta yuborishda
/// oxirgi tekshiruv. Natija — yuborildi.
Future<bool?> openLicenseForm(BuildContext context, {String? sourceId}) =>
    Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: LicenseFormScreen.routeName),
        builder: (_) => LicenseFormScreen(sourceId: sourceId),
      ),
    );

/// Guvohnoma oqimi (web `AdvocatePracticePanel`): GUVOHNOMA FAYLI — fayl
/// tanlanadi va yuklanadi, dastur o'qiydi (holat va fayl); GUVOHNOMA
/// MA'LUMOTLARI — dastur taklif qilgan qiymatlar ("AI taklifi — tekshiring")
/// va maqom sanasi (ilova uslubidagi sana oynasi, bugundan kech emas). Pastda
/// "Tekshiruvga yuborish" — fayl yuklanib, dastur o'qib bo'lgach.
///
/// Xato kodlari maydonga yoki formaga (web bilan bir xil); "dastur hali
/// o'qiyapti" bo'lsa holat qayta so'raladi. Saqlanmagan ma'lumot bilan
/// chiqishda pastdan tasdiq so'raladi; yuborilayotganda chiqib bo'lmaydi.
class LicenseFormScreen extends ConsumerStatefulWidget {
  const LicenseFormScreen({super.key, this.sourceId});

  static const routeName = 'seller-license-form';

  /// Qayta yuborishda oxirgi tekshiruv id si.
  final String? sourceId;

  @override
  ConsumerState<LicenseFormScreen> createState() => _LicenseFormScreenState();
}

class _LicenseFormScreenState extends ConsumerState<LicenseFormScreen> {
  final _ctrl = {for (final k in LicenseFields.keys) k: TextEditingController()};
  bool _tried = false;
  bool _leaving = false;
  String? _fieldKey;
  String? _fieldError;
  String? _formError;

  static const _date = 'advocate_status_started_at';

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _today() => DateField.format(DateTime.now());

  Future<void> _pick(EvidenceRules? rules) async {
    final file = await pickUploadFile(extensions: rules?.extensions ?? const []);
    if (file == null || !mounted) return;
    setState(() {
      _fieldKey = null;
      _fieldError = null;
      _formError = null;
    });
    await ref.read(licenseFlowProvider.notifier).upload(file, rules);
  }

  String _issueText(AppLocalizations l, String issue) => switch (issue) {
    'evidence' => l.sellerCabinetLicIssueEvidence,
    'processing' => l.sellerCabinetLicIssueProcessing,
    'holder_name' => l.sellerCabinetLicIssueHolder,
    'certificate_number' => l.sellerCabinetLicIssueCertificate,
    'issuing_authority' => l.sellerCabinetLicIssueAuthority,
    _ => l.sellerCabinetLicIssueDate,
  };

  Future<void> _submit(LicenseFlowState s) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _tried = true;
      _fieldKey = null;
      _fieldError = null;
      _formError = null;
    });
    final issue = s.evidence == null ? 'evidence' : (s.reading ? 'processing' : s.fields.issue(_today()));
    if (issue.isNotEmpty) {
      if (issue == 'evidence' || issue == 'processing') setState(() => _formError = _issueText(l, issue));
      return;
    }
    try {
      await ref.read(licenseFlowProvider.notifier).submit(sourceId: widget.sourceId);
      if (!mounted) return;
      setState(() => _leaving = true);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final code = e is ApiError ? e.errorCode : '';
      final (field, text) = switch (code) {
        'advocate_status_future_date' => (_date, l.sellerCabinetLicErrFutureDate),
        'advocate_license_evidence_invalid' => (null, l.sellerCabinetLicErrEvidenceInvalid),
        'advocate_license_evidence_too_large' => (null, l.sellerCabinetFileTooBig),
        'advocate_license_evidence_type_not_allowed' => (null, l.sellerCabinetFileTypeBad),
        'advocate_license_ai_analysis_pending' => (null, l.sellerCabinetLicErrAiPending),
        'advocate_license_verification_pending' => (null, l.sellerCabinetLicErrVerificationPending),
        _ => (null, errorText(context, e)),
      };
      setState(() {
        _fieldKey = field;
        _fieldError = field == null ? null : text;
        _formError = field == null ? text : null;
      });
    }
  }

  String _evidenceState(AppLocalizations l, LicenseEvidence ev) => switch (ev.state) {
    LicenseEvidence.processing => l.sellerCabinetEvProcessing,
    LicenseEvidence.analyzed => l.sellerCabinetEvAnalyzed,
    LicenseEvidence.manualReview => l.sellerCabinetEvManual,
    _ => l.sellerCabinetEvUploaded,
  };

  String? _fileErrorText(AppLocalizations l, LicenseFlowState s, EvidenceRules? rules) {
    if (s.fileIssue == 'type') return l.sellerCabinetFileTypeBad;
    if (s.fileIssue == 'size') {
      final mb = (rules?.maxBytes ?? 0) / (1024 * 1024);
      return mb > 0 ? l.sellerCabinetFileTooBigMb(mb.toStringAsFixed(mb % 1 == 0 ? 0 : 1)) : l.sellerCabinetFileTooBig;
    }
    final e = s.fileError;
    if (e == null) return null;
    final code = e is ApiError ? e.errorCode : '';
    return switch (code) {
      'advocate_license_evidence_invalid' => l.sellerCabinetLicErrEvidenceInvalid,
      'advocate_license_evidence_too_large' => l.sellerCabinetFileTooBig,
      'advocate_license_evidence_type_not_allowed' => l.sellerCabinetFileTypeBad,
      _ => errorText(context, e),
    };
  }

  /// Fayl yuklangan yoki biror maydon to'ldirilgan — chiqishda tasdiq kerak.
  bool _dirty(LicenseFlowState s) =>
      s.evidence != null || s.uploading || LicenseFields.keys.any((k) => s.fields.valueOf(k).trim().isNotEmpty);

  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Widget _field(AppLocalizations l, LicenseFlowState s, String key, String label, {bool optional = false}) {
    final suggested = s.suggested.contains(key);
    final local = _tried && s.evidence != null && !s.reading && s.fields.issue(_today()) == key;
    // Yorliq qisqa (bir qatorli — kesilmasin), "ixtiyoriy" va dastur taklifi — izohda.
    final helper = [if (optional) l.sellerCabinetOptional, if (suggested) l.sellerCabinetAiSuggestion].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LabeledField(
        controller: _ctrl[key]!,
        label: label,
        helperText: helper.isEmpty ? null : helper,
        errorText: _fieldKey == key ? _fieldError : (local ? _issueText(l, key) : null),
        onChanged: (v) => ref.read(licenseFlowProvider.notifier).setField(key, v),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = ref.watch(licenseFlowProvider);
    final rules = ref.watch(licenseConfigProvider).value;
    // Dastur takliflari kelganda matn maydonlari yangilanadi.
    ref.listen<int>(licenseFlowProvider.select((x) => x.revision), (prev, next) {
      final fields = ref.read(licenseFlowProvider).fields;
      for (final k in LicenseFields.keys) {
        final v = fields.valueOf(k);
        if (_ctrl[k]!.text != v && k != _date) _ctrl[k]!.text = v;
      }
    });
    final ev = s.evidence;
    final fileError = _fileErrorText(l, s, rules);
    final dateLocal = _tried && ev != null && !s.reading && s.fields.issue(_today()) == _date;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final formError = _formError;

    return PopScope(
      canPop: !s.submitting && (_leaving || !_dirty(s)),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !s.submitting) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerCabinetLicFlowTitle)),
        bottomNavigationBar: CabinetBottomBar(
          child: WideButton(
            label: l.sellerCabinetSendToReview,
            icon: AppIcons.send,
            busy: s.submitting,
            onPressed: ev == null || s.reading || s.uploading || s.submitting ? null : () => _submit(s),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
              child: Text(l.sellerCabinetLicFlowNote, style: muted),
            ),
            RowsCaption(l.sellerCabinetLicSecFile),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (s.uploading) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(value: s.progress > 0 ? s.progress : null, minHeight: 5),
                    ),
                    const SizedBox(height: 6),
                    Text(l.sellerCabinetUploadingPct((s.progress * 100).round()), style: muted),
                    const SizedBox(height: 12),
                  ] else if (ev != null) ...[
                    Row(
                      children: [
                        if (ev.reading)
                          const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        else
                          Icon(
                            ev.state == LicenseEvidence.manualReview ? AppIcons.info : AppIcons.success,
                            size: 18,
                            color: ev.state == LicenseEvidence.manualReview ? cs.onSurfaceVariant : cs.primary,
                          ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_evidenceState(l, ev), style: theme.textTheme.bodyMedium)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: EvidenceChip(name: ev.fileName, url: '', fallbackPath: ev.downloadPath),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    Text(l.sellerCabinetLicSecFileHint, style: muted),
                    const SizedBox(height: 12),
                  ],
                  if (fileError != null) ...[
                    StateBar(icon: AppIcons.warning, title: '', text: fileError, tone: StateBarTone.danger),
                    const SizedBox(height: 12),
                  ],
                  InlineAction(
                    label: ev == null ? l.sellerCabinetPickFile : l.sellerCabinetReplaceFile,
                    icon: AppIcons.upload,
                    chevron: false,
                    expand: true,
                    onPressed: s.uploading || s.submitting ? null : () => _pick(rules),
                  ),
                ],
              ),
            ),
            if (ev != null) ...[
              const SizedBox(height: 22),
              RowsCaption(l.sellerCabinetLicSecData),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(ev.reading ? l.sellerCabinetLicSecDataWait : l.sellerCabinetLicSecDataHint, style: muted),
              ),
              _field(l, s, 'holder_name', l.sellerCabinetLicHolderName),
              _field(l, s, 'certificate_number', l.sellerCabinetLicCertificateNumber),
              _field(l, s, 'license_number', l.sellerCabinetLicLicenseNumber, optional: true),
              _field(l, s, 'issuing_authority', l.sellerCabinetLicIssuingAuthority),
              DateField(
                label: l.sellerCabinetPracticeStartedAt,
                value: s.fields.statusStartedAt,
                lastDate: DateTime.now(),
                errorText: _fieldKey == _date ? _fieldError : (dateLocal ? _issueText(l, _date) : null),
                onChanged: (v) => ref.read(licenseFlowProvider.notifier).setField(_date, v),
              ),
              if (s.suggested.contains(_date))
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(l.sellerCabinetAiSuggestion, style: muted),
                ),
            ],
            if (formError != null) ...[
              const SizedBox(height: 16),
              StateBar(icon: AppIcons.warning, title: '', text: formError, tone: StateBarTone.danger),
            ],
          ],
        ),
      ),
    );
  }
}
