import 'package:material_ui/material_ui.dart';

/// Bo'sh / xato holatini ekran bo'yicha cho'zib, aylantiriladigan qiladi —
/// shunda `RefreshIndicator` (pastga tortib yangilash) unda ham ishlaydi.
class ScrollableFill extends StatelessWidget {
  const ScrollableFill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(constraints: BoxConstraints(minHeight: c.maxHeight), child: child),
      ),
    );
  }
}
