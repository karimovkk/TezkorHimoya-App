import 'package:material_ui/material_ui.dart';

/// Mijoz kartasidagi bo'lim sarlavhasi: oddiy yozuv (16 w600, to'q — kulrang
/// KATTA HARF emas) va ixtiyoriy son ("Faol buyurtmalar · 2"; son oxirgi so'zga
/// bo'linmas bo'shliq bilan yopishadi — yolg'iz "· 2" qolmaydi).
class ClientSectionTitle extends StatelessWidget {
  const ClientSectionTitle(this.text, {super.key, this.count});

  final String text;

  /// null — son yo'q.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final n = count;
    final style = theme.textTheme.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: text),
              if (n != null)
                TextSpan(
                  text: ' · $n',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          style: style,
        ),
      ),
    );
  }
}
