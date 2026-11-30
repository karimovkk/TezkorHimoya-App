import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';

import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';

/// "«Nom» o'chirilsinmi?" — qizil tasdiq oynasi. Papkada: ichidagilari bilan
/// o'chishi va nechta papka/fayl borligi aytiladi. So'rov oynaning o'zida
/// (ketayotganda yopilmaydi, xato — oyna ichida). true — o'chirildi.
Future<bool> showWsDeleteSheet(
  BuildContext context, {
  required String name,
  required bool folder,
  int innerFolders = 0,
  int innerFiles = 0,
  required Future<void> Function() onConfirm,
}) async =>
    await showActionSheet<bool>(
      context,
      builder: (_) => WsDeleteSheet(
        name: name,
        folder: folder,
        innerFolders: innerFolders,
        innerFiles: innerFiles,
        onConfirm: onConfirm,
      ),
    ) ??
    false;

/// [showWsDeleteSheet] tarkibi (testlar uchun ochiq).
class WsDeleteSheet extends StatefulWidget {
  const WsDeleteSheet({
    super.key,
    required this.name,
    required this.folder,
    this.innerFolders = 0,
    this.innerFiles = 0,
    required this.onConfirm,
  });

  final String name;
  final bool folder;
  final int innerFolders;
  final int innerFiles;
  final Future<void> Function() onConfirm;

  @override
  State<WsDeleteSheet> createState() => _WsDeleteSheetState();
}

class _WsDeleteSheetState extends State<WsDeleteSheet> {
  bool _busy = false;
  String _error = '';

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.onConfirm();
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
    final theme = Theme.of(context);
    final inside = [
      if (widget.innerFolders > 0) l.workspaceFoldersCount(widget.innerFolders),
      if (widget.innerFiles > 0) l.workspaceFilesCount(widget.innerFiles),
    ];
    return ActionSheet(
      icon: AppIcons.delete,
      danger: true,
      title: l.workspaceDeleteTitle(WorkspaceNames.breakable(widget.name)),
      lead: widget.folder ? l.workspaceDeleteFolderLead : l.workspaceDeleteFileLead,
      error: _error,
      busy: _busy,
      canPop: !_busy,
      confirmLabel: l.commonDelete,
      onConfirm: _confirm,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(false),
      children: [
        if (widget.folder && inside.isNotEmpty)
          Text(
            l.workspaceDeleteInside(inside.join(', ')),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
      ],
    );
  }
}
