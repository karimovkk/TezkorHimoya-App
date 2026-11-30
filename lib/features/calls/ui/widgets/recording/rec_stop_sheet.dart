import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';

/// "Yozuvni to'xtatasizmi?" — qo'ng'iroqning suzuvchi qorong'i oynasi
/// ([CallFloatingSheet]). true — to'xtatish va saqlash.
Future<bool> showRecStopSheet(BuildContext context, {ValueSetter<Route<Object?>>? onRoute}) async {
  final ok = await showCallFloatingSheet<bool>(
    context,
    builder: (sheet) {
      final route = ModalRoute.of(sheet);
      if (route != null) onRoute?.call(route);
      return RecStopSheet(
        onConfirm: () => Navigator.of(sheet).pop(true),
        onCancel: () => Navigator.of(sheet).pop(false),
      );
    },
  );
  return ok ?? false;
}

/// To'xtatish oynasi: jild belgisi (yozuv saqlanadi), izoh, "To'xtatish va
/// saqlash" va "Davom ettirish".
class RecStopSheet extends StatelessWidget {
  const RecStopSheet({super.key, required this.onConfirm, required this.onCancel});

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CallFloatingSheet(
      child: CallSheetBody(
        icon: AppIcons.duoFolder,
        title: l.callRecordingStopTitle,
        lead: l.callRecordingStopLead,
        confirmLabel: l.callRecordingStopConfirm,
        onConfirm: onConfirm,
        cancelLabel: l.callRecordingKeep,
        onCancel: onCancel,
      ),
    );
  }
}
