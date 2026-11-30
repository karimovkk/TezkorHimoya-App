import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';

/// "Versiyani saqlash": ixtiyoriy izoh va "Saqlash". So'rov oynaning o'zida
/// (ketayotganda yopilmaydi, xato — oyna ichida, izoh saqlanadi). true — saqlandi.
Future<bool> showWsVersionSheet(BuildContext context, {required Future<void> Function(String note) onSave}) async =>
    await showActionSheet<bool>(context, enableDrag: false, builder: (_) => WsVersionSheet(onSave: onSave)) ?? false;

/// [showWsVersionSheet] tarkibi (testlar uchun ochiq).
class WsVersionSheet extends StatefulWidget {
  const WsVersionSheet({super.key, required this.onSave});

  final Future<void> Function(String note) onSave;

  @override
  State<WsVersionSheet> createState() => _WsVersionSheetState();
}

class _WsVersionSheetState extends State<WsVersionSheet> {
  final _note = TextEditingController();
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.onSave(_note.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ActionSheet(
      icon: AppIcons.history,
      title: l.workspaceVersionAdd,
      lead: l.workspaceVersionAddLead,
      error: _error,
      busy: _busy,
      canPop: !_busy,
      confirmLabel: l.commonSave,
      onConfirm: _save,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(false),
      children: [
        AppTextField(
          controller: _note,
          label: l.workspaceVersionNote,
          enabled: !_busy,
          minLines: 2,
          maxLines: 4,
          inputFormatters: [LengthLimitingTextInputFormatter(500)],
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}
