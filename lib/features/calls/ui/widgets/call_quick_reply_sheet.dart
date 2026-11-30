import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';

/// "Xabar bilan javob berish" natijasi: tayyor javob matni yoki "Boshqa
/// xabar…" ([custom] — chat ochiladi, matnni o'zi yozadi).
@immutable
class CallQuickReply {
  const CallQuickReply.text(this.text) : custom = false;
  const CallQuickReply.custom() : text = '', custom = true;

  final String text;
  final bool custom;
}

/// Jiringlash sahifasidagi "Xabar" (tasdiqlangan prototip `call_v1`, 17 —
/// iPhone'dagi "Respond with Text"): qo'ng'iroqning suzuvchi qorong'i oynasi
/// ([CallFloatingSheet]) — sarlavha, izoh ("Qo'ng'iroq rad etiladi, xabar
/// chatga boradi"), uchta tayyor javob va ko'k "Boshqa xabar…". null — oyna
/// yopildi (qo'ng'iroq jiringlayveradi).
Future<CallQuickReply?> showCallQuickReplies(BuildContext context) => showCallFloatingSheet<CallQuickReply>(
  context,
  builder: (sheet) => CallQuickReplySheet(onSelect: (r) => Navigator.of(sheet).pop(r)),
);

/// [showCallQuickReplies] oynasining o'zi (suzib turadi — chetlardan joy).
/// Qatorlar ≥ 56 pt, matn kesilmaydi (katta matnda ikki qatorga o'tadi).
class CallQuickReplySheet extends StatelessWidget {
  const CallQuickReplySheet({super.key, required this.onSelect});

  final ValueChanged<CallQuickReply> onSelect;

  /// Tayyor javoblar (ilova tilida).
  static List<String> replies(AppLocalizations l) => [l.callsReplyBusy, l.callsReplyLater, l.callsReplyWrite];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = [
      for (final text in replies(l)) (CallQuickReply.text(text), text, false),
      (const CallQuickReply.custom(), l.callsReplyCustom, true),
    ];
    return CallFloatingSheet(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: CallSheetHeader(l.callsReplyTitle)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(l.callsReplyHint, textAlign: TextAlign.center, style: CallSheetText.small()),
            ),
            for (final (reply, text, accent) in rows) ...[
              const CallSheetDivider(indent: 16),
              Semantics(
                button: true,
                child: InkWell(
                  onTap: () => onSelect(reply),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 56),
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Text(
                      text,
                      style: CallSheetText.row(
                        weight: accent ? FontWeight.w600 : FontWeight.w400,
                        color: accent ? AppColors.callBlueOnDark : AppColors.callOnDark,
                      ).copyWith(fontSize: 16.5),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
