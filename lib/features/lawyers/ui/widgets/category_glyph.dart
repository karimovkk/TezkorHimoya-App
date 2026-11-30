import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/duo_icon.dart';

/// Kategoriya (yo'nalish) belgisi: fonsiz, bir rangli PNG tema ko'kiga
/// bo'yaladi; rasm yuklanmasa — [icon] (Phosphor). Ekran o'quvchidan
/// yashirilgan — yonidagi nom o'qiladi.
class CategoryGlyph extends StatelessWidget {
  const CategoryGlyph({super.key, required this.image, required this.icon, this.width = 40, this.height = 32});

  final String image;
  final IconData icon;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: Image.asset(
        image,
        width: width,
        height: height,
        color: color,
        colorBlendMode: BlendMode.srcIn,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => SizedBox(
          width: width,
          height: height,
          child: Center(
            child: DuoIcon(icon, size: height - 2, color: color),
          ),
        ),
      ),
    );
  }
}
