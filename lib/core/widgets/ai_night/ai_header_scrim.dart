import 'package:material_ui/material_ui.dart';

/// AI sahifasi sarlavhasining "fon"i (2026-11-21): ro'yxat surilganda shaffof
/// sarlavha (`AppBar`) va tizim paneli ostiga kirgan qum halqasi, salom va
/// kartalar matnga xalaqit bermasin — sahifa fonining aynan o'zi bilan
/// yopiladi, pastida [fade] pt yumshoq so'nish.
///
/// Ro'yxat surilmagan bo'lsa hech narsa chizilmaydi — sahifa avvalgidek
/// (halqa nuri sarlavha ortida ham ko'rinadi). Shaffofligi surilish bilan
/// birga (birinchi [fade] pt da) oshadi: vaqtga bog'liq animatsiya va
/// ticker yo'q. Bosishlarni o'tkazib yuboradi.
class AiHeaderScrim extends StatelessWidget {
  const AiHeaderScrim({super.key, required this.scroll, required this.height, required this.colors});

  /// Sahifa ro'yxati.
  final ScrollController scroll;

  /// Sarlavha balandligi (tizim paneli bilan).
  final double height;

  /// Sahifa fonining gradienti: tepadan pastga, to'xtashlari teng oraliqda
  /// (`LinearGradient` standarti).
  final List<Color> colors;

  /// So'nish balandligi va shaffoflik to'liq bo'ladigan surilish (pt).
  static const fade = 24.0;

  /// [page] balandlikdagi sahifa fonining [y] dagi rangi.
  @visibleForTesting
  static Color backgroundAt(List<Color> colors, double page, double y) {
    if (colors.length == 1 || page <= 0) return colors.first;
    final p = (y / page).clamp(0.0, 1.0) * (colors.length - 1);
    final i = p.floor().clamp(0, colors.length - 2);
    return Color.lerp(colors[i], colors[i + 1], p - i)!;
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: scroll,
        builder: (context, _) {
          final offset = scroll.hasClients && scroll.positions.length == 1 ? scroll.position.pixels : 0.0;
          final k = (offset / fade).clamp(0.0, 1.0);
          if (k <= 0) return const SizedBox.shrink();
          final page = box.maxHeight;
          final total = height + fade;
          Color at(double y) => backgroundAt(colors, page, y);
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: double.infinity,
              height: total,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      at(0).withValues(alpha: k),
                      at(height).withValues(alpha: k),
                      at(total).withValues(alpha: 0),
                    ],
                    stops: [0, height / total, 1],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
