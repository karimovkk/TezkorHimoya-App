import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// `AppBar` sarlavhasi ("Huquqiy hujjatlar", "Foydalanish shartlari"):
/// `AppBar` nomni bir qatorda "…" bilan kesadi — bu yerda tor ekran va katta
/// matnda ikki qatorga o'raladi, kerak bo'lsa shrift biroz kichrayadi
/// (panel balandligiga sig'adi). Hech qachon kesilmaydi.
class LegalBarTitle extends StatelessWidget {
  const LegalBarTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge!.copyWith(fontSize: 20);
    return Semantics(
      header: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: kToolbarHeight - 6),
          child: DefaultTextStyle.merge(
            softWrap: true,
            overflow: TextOverflow.clip,
            child: FitText(text, minScale: 0.5, fitHeight: true, style: style.copyWith(height: 1.15)),
          ),
        ),
      ),
    );
  }
}
