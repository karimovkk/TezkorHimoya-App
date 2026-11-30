import 'package:material_ui/material_ui.dart';

/// Ro'yxatdagi og'ir, lekin tinch bo'lim (masalan, bosh sahifadagi "Xizmatlar"
/// to'ri yoki "Huquqiy yo'nalishlar" qatori) bir marta qurilgach tirik qoladi:
/// ekrandan uzoq surilib, qaytganda qayta qurilmaydi (2026-11-21, iPhone 11
/// Pro: tepaga qaytganda 9 kartali to'r bir kadrda qaytadan qurilib, surish
/// qotardi).
///
/// Faqat taymeri va doimiy animatsiyasi yo'q bo'limlar uchun: tirik, lekin
/// ko'rinmaydigan bo'lim kadr so'ramasligi kerak ("tinch turganda kadr yo'q").
/// Ro'yxatning `addAutomaticKeepAlives` i yoqilgan bo'lishi kerak (standart).
class KeepAliveSection extends StatefulWidget {
  const KeepAliveSection({super.key, required this.child});

  final Widget child;

  @override
  State<KeepAliveSection> createState() => _KeepAliveSectionState();
}

class _KeepAliveSectionState extends State<KeepAliveSection> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
