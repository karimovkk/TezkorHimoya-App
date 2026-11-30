import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';

/// "Nomini o'zgartirish": pastdan oyna, nom maydoni (darhol yozish mumkin,
/// eski nom belgilangan) va "Saqlash". Natija — yangi nom (o'zgarmagan yoki
/// bekor qilingan bo'lsa — null).
Future<String?> showScanRenameSheet(BuildContext context, {required String current}) =>
    showActionSheet<String>(context, builder: (_) => ScanRenameSheet(current: current));

/// [showScanRenameSheet] tarkibi (testlar uchun ochiq).
class ScanRenameSheet extends StatefulWidget {
  const ScanRenameSheet({super.key, required this.current});

  final String current;

  @override
  State<ScanRenameSheet> createState() => _ScanRenameSheetState();
}

class _ScanRenameSheetState extends State<ScanRenameSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.current)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.current.length);
  String _error = '';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final l = AppLocalizations.of(context);
    final name = ScanNames.clean(_name.text);
    if (name.isEmpty) {
      setState(() => _error = l.scannerRenameEmpty);
      return;
    }
    Navigator.of(context).pop(name == widget.current.trim() ? null : name);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ActionSheet(
      icon: AppIcons.duoDocument,
      title: l.scannerRenameTitle,
      error: _error,
      confirmLabel: l.commonSave,
      onConfirm: _submit,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        AppTextField(
          controller: _name,
          autofocus: true,
          inputFormatters: [LengthLimitingTextInputFormatter(ScanNames.maxLength)],
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_error.isNotEmpty) setState(() => _error = '');
          },
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}
