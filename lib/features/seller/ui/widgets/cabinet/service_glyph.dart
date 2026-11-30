import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_glyph_keys.dart';

/// Xizmat belgisi (2026-11-21): mijozning "Xizmatlar" sahifasidagi kategoriya
/// belgisi — fonsiz, bir rangli, tema ko'kiga bo'yaladi (5:4 joyda); toifasi
/// topilmasa — do'kon belgisi. [muted] — kulrang (tanlab bo'lmaydi /
/// katalogda to'xtatilgan). Ekran o'quvchidan yashirin — yonidagi nom o'qiladi.
class ServiceGlyph extends ConsumerWidget {
  const ServiceGlyph({super.key, required this.service, this.width = 44, this.muted = false});

  final CatalogService service;

  /// Joy eni; balandligi — 4/5 qismi.
  final double width;
  final bool muted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final color = muted ? cs.onSurfaceVariant : cs.primary;
    final height = width * 0.8;
    final key = ServiceGlyphKeys.ofService(service, ref.watch(serviceGlyphKeysProvider));
    final fallback = Center(
      child: TintedGlyph(icon: AppIcons.store, size: height, color: color),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: key == null
            ? fallback
            : Image.asset(
                ServiceGlyphKeys.asset(key),
                width: width,
                height: height,
                fit: BoxFit.contain,
                color: color,
                colorBlendMode: BlendMode.srcIn,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
