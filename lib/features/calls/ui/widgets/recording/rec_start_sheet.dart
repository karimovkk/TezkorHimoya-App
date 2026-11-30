import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_prompt_card.dart';

/// "Uchrashuvni yozib olasizmi?" — qo'ng'iroqning suzuvchi qorong'i oynasi
/// ([CallFloatingSheet], audit 16-band; Material dialog emas). true —
/// boshlash (rozilik/ruxsat so'rash yoki darhol). [onRoute] — ochilgan oyna
/// yo'li (qo'ng'iroq tugasa yoki holat o'zgarsa uni yopish uchun —
/// `RecSheetGuard`).
Future<bool> showRecStartSheet(
  BuildContext context, {
  required RecAudience audience,
  bool video = false,
  ValueSetter<Route<Object?>>? onRoute,
}) async {
  final ok = await showCallFloatingSheet<bool>(
    context,
    builder: (sheet) {
      final route = ModalRoute.of(sheet);
      if (route != null) onRoute?.call(route);
      return RecStartSheet(
        audience: audience,
        video: video,
        onConfirm: () => Navigator.of(sheet).pop(true),
        onCancel: () => Navigator.of(sheet).pop(false),
      );
    },
  );
  return ok ?? false;
}

/// Boshlash oynasi: yozish belgisi (oq halqa va qizil nuqta), kim bilan
/// ekanimga qarab izoh va tugma, pastda "Bekor qilish".
class RecStartSheet extends StatelessWidget {
  const RecStartSheet({
    super.key,
    required this.audience,
    required this.onConfirm,
    required this.onCancel,
    this.video = false,
  });

  final RecAudience audience;
  final bool video;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (lead, confirm) = switch (audience) {
      RecAudience.sellerWithClients => (l.callRecordingLeadSeller, l.callRecordingAskConsent),
      RecAudience.sellerAlone => (l.callRecordingLeadNoClient, l.callRecordingStartNow),
      RecAudience.client || RecAudience.clientNoApprover => (l.callRecordingLeadClient, l.callRecordingAskPermission),
    };
    final notes = [
      // Egasi qarori ("Web kabi yozilsin"): veb-saytdagi mijozdan rozilik so'ralmaydi.
      if (audience == RecAudience.sellerWithClients) l.callRecordingWebNote,
      if (video) l.callRecordingVideoNote,
    ];
    return CallFloatingSheet(
      child: CallSheetBody(
        glyph: const RecGlyph(),
        title: l.callRecordingStartTitle,
        lead: lead,
        confirmLabel: confirm,
        onConfirm: onConfirm,
        cancelLabel: l.commonCancel,
        onCancel: onCancel,
        children: [
          for (final n in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(n, textAlign: TextAlign.center, style: CallSheetText.small(alpha: 0.62)),
            ),
        ],
      ),
    );
  }
}
