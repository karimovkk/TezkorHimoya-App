import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/model_helpers.dart';

/// Doira shaklidagi rasm: `data:image/...;base64` yoki https havola.
/// Rasm bo'lmasa (yoki ochilmasa) — ko'k gradient ustida bosh harflar.
class AvatarView extends StatefulWidget {
  const AvatarView({super.key, required this.url, required this.name, this.radius = 32});

  final String url;
  final String name;
  final double radius;

  @override
  State<AvatarView> createState() => _AvatarViewState();
}

class _AvatarViewState extends State<AvatarView> {
  ImageProvider? _image;

  @override
  void initState() {
    super.initState();
    _image = _resolve(widget.url);
  }

  @override
  void didUpdateWidget(AvatarView old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _image = _resolve(widget.url);
  }

  /// Rasmni bir marta o'qiymiz (har chizishda base64 qayta ochilmasin).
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
    if (Links.isHttps(u)) return NetworkImage(u);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.radius * 2;
    final initials = _Initials(name: widget.name, size: size);
    final image = _image;
    return SizedBox.square(
      dimension: size,
      child: image == null
          ? initials
          : ClipOval(
              child: Image(
                image: image,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => initials,
              ),
            ),
    );
  }
}

/// Bosh harflar (yoki odam belgisi) ko'k gradient doira ichida.
class _Initials extends StatelessWidget {
  const _Initials({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = initialsOf(name);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.avatarGradient(cs),
        ),
      ),
      child: Center(
        child: text.isEmpty
            ? Icon(AppIcons.person, size: size * 0.46, color: cs.onPrimary)
            : Text(
                text,
                maxLines: 1,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: cs.onPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: size * 0.32,
                  height: 1,
                ),
              ),
      ),
    );
  }
}
