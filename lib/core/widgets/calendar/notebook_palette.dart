import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

/// Daftar-kalendar ranglari (advokat bosh sahifasi va "Kalendar" sahifasi;
/// 2026-11-23, egasi namunalari `design/references/image copy 52–53.png` —
/// "rangini mosla", "realroq"): varaq — logo qora-kulrangi, nur va bugungi
/// kun — brend ko'ki, halqalar — kumushrang metall. Ikkala temada bir xil
/// (to'q varaq).
abstract final class NotebookPalette {
  /// Varaq foni.
  static const page = AppColors.brandInk;

  /// Varaq tepasidagi nur va bugungi kun doirasi.
  static const glow = AppColors.brandBlue;

  /// Bugungi kun doirasining yuqori (ochroq) ohangi.
  static const todayTop = Color(0xFF2B74FF);

  /// Voqea nuqtasi va bugun halqasi — to'q varaqda o'qiladigan ko'k.
  static const dot = Color(0xFF5B95FF);

  /// Bayram kuni raqami (och ko'k; kontrast to'q varaqda ≥ 4.5:1).
  static const holiday = Color(0xFF9CC0FF);

  /// Varaq ostidagi varaqlar cheti (yaqini va uzog'i).
  static const sheetEdge = Color(0xFF2C2D33);
  static const sheetEdgeFar = Color(0xFF3A3B42);

  /// Halqa teshigi (tepa va past).
  static const holeTop = Color(0xFF050506);
  static const holeBottom = Color(0xFF26262C);

  /// Metall sim: chetlari qorong'i, o'rtasi yorug'.
  static const metal = [Color(0xFF6E737B), Color(0xFFF4F6F8), Color(0xFFB4B9C0), Color(0xFF5D6168)];
  static const metalStops = [0.0, 0.38, 0.62, 1.0];
}
