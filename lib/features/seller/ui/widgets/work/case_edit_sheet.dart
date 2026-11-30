import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/case_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/cases_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Holat va bosqichni yangilash" natijasi.
enum CaseEditResult {
  /// Saqlandi.
  saved,

  /// Ruxsat yo'q (403) — ish endi faqat o'qish uchun.
  denied,
}

/// "Holat va bosqichni yangilash" pastki oynasini ochadi ([CaseEditSheet]).
/// Natija: saqlandi yoki ruxsat yo'q (xabar matni bilan); "Orqaga" — null.
Future<(CaseEditResult, String)?> showCaseEditSheet(BuildContext context, {required SellerCase item}) =>
    showActionSheet<(CaseEditResult, String)>(context, enableDrag: false, builder: (_) => CaseEditSheet(item: item));

/// Ishni boshqarish pastki oynasi (2026-11-21, advokat v3 "A"; avvalgi
/// sahifadagi tahrir kartasi o'rnida): holat — [ChoicePills] (tanlangani och
/// ko'k, "✓" bilan), bosqich va keyingi qadam (erkin matn) →
/// `PATCH /cases/{id} {status, stage?, next_action?}`.
///
/// Xatolar: 403 — oyna yopiladi (ish faqat o'qish uchun bo'ladi), 422 —
/// maydonlar ostida (`status`, `stage`, `next_action`), boshqasi — oynada.
/// So'rov ketayotganda oynani yopib bo'lmaydi.
///
/// Web: `components/portal/CaseManageModal.tsx`.
class CaseEditSheet extends ConsumerStatefulWidget {
  const CaseEditSheet({super.key, required this.item});

  final SellerCase item;

  @override
  ConsumerState<CaseEditSheet> createState() => _CaseEditSheetState();
}

class _CaseEditSheetState extends ConsumerState<CaseEditSheet> {
  late String _status = widget.item.status.isNotEmpty ? widget.item.status : 'active';
  late final _stage = TextEditingController(text: widget.item.stage);
  late final _next = TextEditingController(text: widget.item.nextAction);
  bool _busy = false;
  Map<String, String> _fieldErrors = const {};
  String _error = '';

  @override
  void dispose() {
    _stage.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _fieldErrors = const {};
      _error = '';
    });
    try {
      await ref
          .read(casesProvider.notifier)
          .save(widget.item.id, status: _status, stage: _stage.text, nextAction: _next.text);
      if (mounted) Navigator.of(context).pop((CaseEditResult.saved, l.sellerWorkCaseSaved));
    } catch (e) {
      if (!mounted) return;
      final msg = errorText(context, e);
      if (e is ApiError && e.isForbidden) {
        Navigator.of(context).pop((CaseEditResult.denied, msg.isNotEmpty ? msg : l.sellerWorkCaseSaveFailed));
        return;
      }
      final fields = fieldErrorsOf(e, lang);
      setState(() {
        _busy = false;
        _fieldErrors = fields;
        _error = fields.isNotEmpty ? '' : (msg.isNotEmpty ? msg : l.sellerWorkCaseSaveFailed);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final statuses = {...CaseRules.statuses, if (_status.isNotEmpty) _status}.toList();
    final statusError = _fieldErrors['status'];
    return ActionSheet(
      icon: AppIcons.duoGavel,
      title: l.sellerWorkV3CaseUpdate,
      busy: _busy,
      canPop: !_busy,
      error: _error,
      confirmLabel: _busy ? l.sellerWorkV3Saving : l.commonSave,
      onConfirm: _save,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        Text(l.sellerWorkCaseStatus, style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        ChoicePills<String>(
          options: [for (final s in statuses) ChoiceOption(value: s, label: WorkLabels.status(l, s))],
          value: _status,
          onChanged: _busy ? null : (s) => setState(() => _status = s),
        ),
        if (statusError != null) ...[
          const SizedBox(height: 6),
          Text(statusError, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ],
        const SizedBox(height: 18),
        AppTextField(
          controller: _stage,
          enabled: !_busy,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          label: l.sellerWorkCaseStage,
          hint: l.sellerWorkCaseStagePh,
          errorText: _fieldErrors['stage'],
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _next,
          enabled: !_busy,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          label: l.sellerWorkV3NextStep,
          hint: l.sellerWorkCaseNextActionPh,
          errorText: _fieldErrors['next_action'],
        ),
      ],
    );
  }
}
