import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Ko'rib chiqish sahifasining pastki paneli — hujjat ko'ruvchisidagi panel
/// uslubida (tasdiqlangan): chapda kvadrat chegarali "Ko'rish" va "Ulashish"
/// (nomi — ko'rsatma va ekran o'quvchi yozuvi), o'ngda to'liq enli ko'k "PDF
/// saqlash" (nomi kesilmaydi). Asosiy tugma nomi yonida sig'masa (tor ekran,
/// katta matn) kvadratlar alohida qatorga o'tadi. Panel matni ×1,6 dan
/// oshmaydi (sahifalar uchun joy qolsin). Klaviatura ochiq bo'lsa panel
/// yashirinadi.
class ScanReviewActions extends StatelessWidget {
  const ScanReviewActions({
    super.key,
    required this.saveLabel,
    required this.viewLabel,
    required this.shareLabel,
    required this.onSave,
    required this.onView,
    required this.onShare,
    this.saving = false,
    this.viewing = false,
    this.sharing = false,
  });

  final String saveLabel;
  final String viewLabel;
  final String shareLabel;
  final VoidCallback? onSave;
  final VoidCallback? onView;
  final VoidCallback? onShare;
  final bool saving;

  /// Ko'rish / ulashish uchun PDF tayyorlanmoqda (shu kvadratda aylana).
  final bool viewing;
  final bool sharing;

  static const square = 52.0;
  static const _gap = 10.0;

  /// [WideButton] ichki chetlari va belgisi (20 + 8 + 20 + 20) bilan zaxira.
  static const _buttonPad = 72.0;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: LayoutBuilder(builder: (context, c) => _content(context, c.maxWidth)),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, double width) {
    final theme = Theme.of(context);
    final busy = saving || viewing || sharing;
    final squares = [
      _Square(label: viewLabel, icon: AppIcons.visibility, busy: viewing, onPressed: busy ? null : onView),
      _Square(label: shareLabel, icon: AppIcons.share, busy: sharing, onPressed: busy ? null : onShare),
    ];
    final save = WideButton(label: saveLabel, icon: AppIcons.filePdf, busy: saving, onPressed: busy ? null : onSave);
    // Asosiy tugma nomining eng uzun so'zi kvadratlar yonida sig'adimi.
    final style =
        theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ??
        theme.textTheme.labelLarge ??
        const TextStyle();
    final painter = TextPainter(
      text: TextSpan(text: saveLabel, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final need = painter.width;
    painter.dispose();
    final beside = width - squares.length * (square + _gap) - _buttonPad;
    if (need <= beside) {
      return Row(
        children: [
          for (final s in squares) ...[s, const SizedBox(width: _gap)],
          Expanded(child: save),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        save,
        const SizedBox(height: _gap),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            squares[0],
            const SizedBox(width: _gap),
            squares[1],
          ],
        ),
      ],
    );
  }
}

/// Kvadrat chegarali tugma: ko'k belgi, nomi — ko'rsatma (ekran o'quvchi ham
/// shuni o'qiydi: "Ko'rish, tugma").
class _Square extends StatelessWidget {
  const _Square({required this.label, required this.icon, required this.onPressed, this.busy = false});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: SizedBox.square(
        dimension: ScanReviewActions.square,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size.square(ScanReviewActions.square),
          ),
          onPressed: onPressed,
          child: busy
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2))
              : Icon(icon, size: 22, color: onPressed == null ? cs.onSurfaceVariant : cs.primary),
        ),
      ),
    );
  }
}
