import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Forma ichidagi xabar qutisi (xato yoki ma'lumot) va ixtiyoriy tugmalar.
/// Katta matnda ham so'z o'rtasidan bo'linmaydi ([FitText]).
class AuthMessage extends StatelessWidget {
  const AuthMessage({super.key, required this.text, this.error = true, this.actions = const []});

  final String text;
  final bool error;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = error ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Card(
      margin: EdgeInsets.zero,
      color: error ? scheme.errorContainer : scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(error ? AppIcons.error : AppIcons.info, size: 20, color: fg),
                const SizedBox(width: 8),
                Expanded(
                  child: FitText(text, style: TextStyle(color: fg), minScale: 0.7),
                ),
              ],
            ),
            if (actions.isNotEmpty) Wrap(spacing: 8, alignment: WrapAlignment.end, children: actions),
          ],
        ),
      ),
    );
  }
}
