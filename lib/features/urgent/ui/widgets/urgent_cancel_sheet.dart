import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';

/// So'rovni bekor qilishni tasdiqlash — pastki oyna (Material `AlertDialog`
/// o'rniga, Buyurtmalardagi kabi): qizil ogohlantirish, ixtiyoriy sabab,
/// "Ha, bekor qilinsin" / "Orqaga". So'rov ketayotganda oyna yopilmaydi
/// (sudrab ham, fonni bosib ham, "orqaga" bilan ham), xato — oyna ichida.
///
/// [submit] — sabab (trim qilingan; bo'sh bo'lsa sahifa standart sababni
/// yuboradi); `true` — bekor qilindi (oyna `true` bilan yopiladi), `false` —
/// amal bajarilmadi (oyna ochiq qoladi). Xato bo'lsa — oynada ko'rsatiladi.
Future<bool?> showUrgentCancelSheet(BuildContext context, {required Future<bool> Function(String reason) submit}) =>
    showActionSheet<bool>(context, enableDrag: false, builder: (_) => UrgentCancelSheet(submit: submit));

class UrgentCancelSheet extends StatefulWidget {
  const UrgentCancelSheet({super.key, required this.submit});

  final Future<bool> Function(String reason) submit;

  static const maxReason = 500;

  @override
  State<UrgentCancelSheet> createState() => _UrgentCancelSheetState();
}

class _UrgentCancelSheetState extends State<UrgentCancelSheet> {
  final _reason = TextEditingController();
  bool _busy = false;
  String _error = '';
  String _fieldError = '';

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_busy) return;
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _error = '';
      _fieldError = '';
    });
    try {
      final done = await widget.submit(_reason.text.trim());
      if (!mounted) return;
      if (done) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _busy = false);
      }
    } catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, lang);
      setState(() {
        _busy = false;
        _fieldError = fields['reason'] ?? '';
        _error = e is ApiError && e.isAborted
            ? ''
            : errorText(
                context,
                e,
                codes: {'urgent_request_not_cancellable': AppLocalizations.of(context).urgentCancelNotAllowed},
              );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ActionSheet(
      icon: AppIcons.duoWarning,
      danger: true,
      title: l.urgentCancelTitle,
      lead: l.urgentCancelLead,
      busy: _busy,
      canPop: !_busy,
      error: _error,
      confirmLabel: _busy ? l.ordersCancelling : l.urgentCancelConfirm,
      onConfirm: _go,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(false),
      children: [
        AppTextField(
          controller: _reason,
          enabled: !_busy,
          label: l.urgentCancelReason,
          hint: l.urgentCancelDefaultReason,
          helperText: l.ordersOptional,
          minLines: 2,
          maxLines: 4,
          maxLength: UrgentCancelSheet.maxReason,
          textCapitalization: TextCapitalization.sentences,
          errorText: _fieldError.isEmpty ? null : _fieldError,
          onChanged: (_) {
            if (_fieldError.isNotEmpty) setState(() => _fieldError = '');
          },
        ),
      ],
    );
  }
}
