import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Sahifa sarlavhasi (`AppBar.title`) — "…" bilan kesilmaydi: kerak bo'lsa
/// ikki qatorga o'raladi, panelga sig'masa shrift kichrayadi (tor ekran,
/// katta matn; matn kattaligi ×1,3 gacha). Uslub — panelning o'z uslubi.
class NotificationsPageTitle extends StatelessWidget {
  const NotificationsPageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: kToolbarHeight - 8),
      child: DefaultTextStyle.merge(
        softWrap: true,
        overflow: TextOverflow.clip,
        child: FitText(text, minScale: 0.5, fitHeight: true, style: const TextStyle(height: 1.15)),
      ),
    ),
  );
}
