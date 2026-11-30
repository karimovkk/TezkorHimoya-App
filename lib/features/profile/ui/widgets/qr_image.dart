import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/links.dart';

import 'package:tezkor_himoya_app/features/profile/logic/qr_image_controller.dart';

/// QR rasm: `data:image/...` (PNG/JPEG yoki SVG), `https://` yoki backendning
/// nisbiy yo'li (Bearer bilan yuklanadi; SVG bo'lsa ham ko'rsatiladi).
/// Ko'rsatib bo'lmasa [fallback].
class QrImage extends ConsumerStatefulWidget {
  const QrImage({
    super.key,
    required this.source,
    required this.fallback,
    this.size = 180,
    this.semanticLabel,
    this.caption,
    this.frame,
  });

  final String source;
  final Widget fallback;
  final double size;
  final String? semanticLabel;

  /// Rasm ostidagi izoh — faqat rasm muvaffaqiyatli chizilganda (web: QR
  /// buzilsa izoh ham ko'rinmaydi).
  final Widget? caption;

  /// Chizilgan rasmni o'rab turuvchi ramka (masalan, oq fon) — faqat rasm
  /// muvaffaqiyatli chizilganda.
  final Widget Function(Widget qr)? frame;

  @override
  ConsumerState<QrImage> createState() => _QrImageState();
}

class _QrImageState extends ConsumerState<QrImage> {
  Uint8List? _inline;
  String? _decodedFor;

  /// `data:` URL bir marta ochiladi (har chizishda emas): base64 ham,
  /// foiz bilan kodlangan SVG matni ham.
  Uint8List? _inlineBytes(String s) {
    if (_decodedFor != s) {
      _decodedFor = s;
      try {
        _inline = UriData.parse(s).contentAsBytes();
      } catch (_) {
        _inline = null;
      }
    }
    return _inline;
  }

  /// SVG matnimi (bo'sh joy yoki BOM dan keyin `<` bilan boshlanadi)?
  static bool _isSvg(Uint8List b) {
    for (var i = 0; i < b.length && i < 64; i++) {
      final c = b[i];
      if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0xEF || c == 0xBB || c == 0xBF) continue;
      return c == 0x3C;
    }
    return false;
  }

  Widget _withCaption(Widget image) {
    final framed = widget.frame?.call(image) ?? image;
    final c = widget.caption;
    return c == null ? framed : Column(mainAxisSize: MainAxisSize.min, children: [framed, c]);
  }

  /// Bitmap ochilgach izoh qo'shiladi; xato bo'lsa `errorBuilder` ishlaydi.
  Widget _frame(BuildContext context, Widget child, int? frame, bool sync) =>
      frame == null && !sync ? child : _withCaption(child);

  Widget _bytes(Uint8List bytes) {
    if (_isSvg(bytes)) {
      return SvgPicture.memory(
        bytes,
        width: widget.size,
        height: widget.size,
        semanticsLabel: widget.semanticLabel,
        errorBuilder: (_, _, _) => widget.fallback,
        imageBuilder: (_, child) => _withCaption(child),
      );
    }
    return Image.memory(
      bytes,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      semanticLabel: widget.semanticLabel,
      frameBuilder: _frame,
      errorBuilder: (_, _, _) => widget.fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.source.trim();
    if (s.isEmpty) return widget.fallback;
    if (s.toLowerCase().startsWith('data:image/')) {
      final bytes = _inlineBytes(s);
      return bytes == null || bytes.isEmpty ? widget.fallback : _bytes(bytes);
    }
    if (Links.isHttps(s)) {
      return Image.network(
        s,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        semanticLabel: widget.semanticLabel,
        frameBuilder: _frame,
        errorBuilder: (_, _, _) => widget.fallback,
      );
    }
    if (s.startsWith('/')) {
      return ref.watch(protectedImageProvider(s)).when(
            data: (bytes) => bytes == null ? widget.fallback : _bytes(bytes),
            loading: () => SizedBox(
              width: widget.size,
              height: widget.size,
              child: const Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => widget.fallback,
          );
    }
    return widget.fallback;
  }
}
