import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Suhbat boshidagi eslatma: chat Tezkor Himoya himoyasida, telefon raqam,
/// Telegram va tashqi havolalar bloklanadi. Ohangi — och ko'k (ma'lumot;
/// sariq ogohlantirish emas — ilova rangi: ko'k, to'q, kulrang).
class ChatSafetyNotice extends StatelessWidget {
  const ChatSafetyNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (bg, fg) = AppTone.info.colors(theme.colorScheme);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: DecoratedBox(
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(AppIcons.lock, size: 15, color: fg),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.chatSafetyNote, style: theme.textTheme.bodySmall?.copyWith(color: fg, height: 1.4)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
