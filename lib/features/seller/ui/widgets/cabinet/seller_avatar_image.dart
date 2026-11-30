import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

/// Doira profil rasmi: `data:image/…` (SVG emas) yoki https; bo'lmasa yoki
/// ochilmasa — ism bosh harflari ([PersonAvatar], `ProfilePanel` dagi bilan
/// bir xil qoida). Rasm bir marta o'qiladi (har chizishda base64 qayta
/// ochilmasin).
class SellerAvatarImage extends StatefulWidget {
  const SellerAvatarImage({super.key, required this.url, required this.name, required this.size});

  final String url;
  final String name;
  final double size;

  @override
  State<SellerAvatarImage> createState() => _SellerAvatarImageState();
}

class _SellerAvatarImageState extends State<SellerAvatarImage> {
  late ImageProvider? _image = _resolve(widget.url);

  @override
  void didUpdateWidget(SellerAvatarImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _image = _resolve(widget.url);
  }

  static ImageProvider? _resolve(String url) {
    final u = url.trim();
    if (u.isEmpty) return null;
    final lower = u.toLowerCase();
    if (lower.startsWith('data:image/') && !lower.startsWith('data:image/svg')) {
      try {
        return MemoryImage(UriData.parse(u).contentAsBytes());
      } catch (_) {
        return null;
      }
    }
    return Links.isHttps(u) ? NetworkImage(u) : null;
  }

  @override
  Widget build(BuildContext context) {
    // Ism bo'lmasa ham bosh harflar (bu egasining o'z profili).
    final initials = PersonAvatar(name: widget.name.trim().isEmpty ? 'Tezkor Himoya' : widget.name, size: widget.size);
    final image = _image;
    if (image == null) return initials;
    return ClipOval(
      child: Image(
        image: image,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => initials,
      ),
    );
  }
}
