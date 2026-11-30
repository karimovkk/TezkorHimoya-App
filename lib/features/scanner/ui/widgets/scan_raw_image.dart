import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// `ui.Image` ni o'z nusxasi (`clone`) bilan chizadi: egasi rasmni bo'shatsa
/// ham (jonli ko'rinish yangilandi), silliq almashish paytida chiqib
/// ketayotgan rasm buzilmaydi. Nusxa vidjet bilan birga bo'shatiladi.
class ScanRawImage extends StatefulWidget {
  const ScanRawImage({super.key, required this.image, this.fit = BoxFit.cover, this.alignment = Alignment.center});

  final ui.Image image;
  final BoxFit fit;
  final Alignment alignment;

  @override
  State<ScanRawImage> createState() => _ScanRawImageState();
}

class _ScanRawImageState extends State<ScanRawImage> {
  late ui.Image _own = widget.image.clone();

  @override
  void didUpdateWidget(ScanRawImage old) {
    super.didUpdateWidget(old);
    if (!widget.image.isCloneOf(_own)) {
      _own.dispose();
      _own = widget.image.clone();
    }
  }

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RawImage(image: _own, fit: widget.fit, alignment: widget.alignment, filterQuality: FilterQuality.medium);
}
