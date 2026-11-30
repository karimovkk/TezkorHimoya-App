import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_checklist.dart';

/// Izohi majburiy bandni bajarildi deb belgilash oynasi: tepada glif, band
/// nomi, qisqa izoh, bitta maydon va bitta asosiy tugma. Natija — yozilgan
/// izoh (null — bekor qilindi). Sudrab yopilmaydi (yozilgan matn yo'qolmasin).
Future<String?> showClientCheckCommentSheet(BuildContext context, {required ClientCheckItem item}) =>
    showActionSheet<String>(context, enableDrag: false, builder: (_) => _CommentSheet(item: item));

class _CommentSheet extends StatefulWidget {
  const _CommentSheet({required this.item});

  final ClientCheckItem item;

  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  late final _text = TextEditingController(text: widget.item.comment);
  var _tried = false;

  /// Izoh uzunligi chegarasi.
  static const maxLength = 1000;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _text.text.trim();
    if (value.isEmpty) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final empty = _tried && _text.text.trim().isEmpty;
    return ActionSheet(
      icon: AppIcons.duoCheckCircle,
      title: serverText(context, widget.item.title),
      lead: l.sellerClientsCheckCommentLead,
      confirmLabel: l.sellerClientsCheckMarkDone,
      onConfirm: _submit,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: empty ? theme.colorScheme.error : theme.colorScheme.outlineVariant),
          ),
          child: FormTextRow(
            key: const ValueKey('client-check-comment'),
            icon: AppIcons.editNote,
            label: l.sellerClientsNotes,
            hint: l.sellerClientsCheckCommentHint,
            controller: _text,
            maxLines: null,
            minLines: 2,
            maxLength: maxLength,
            autofocus: true,
            error: empty ? l.sellerClientsCheckCommentEmpty : null,
            onChanged: (_) {
              if (_tried) setState(() {});
            },
          ),
        ),
      ],
    );
  }
}
