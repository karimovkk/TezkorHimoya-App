import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Advokat ishlari belgilari: ish turi, Tezkor xizmat turi, fayl turi va
/// buyurtma bosqichi.
abstract final class WorkIcons {
  /// Ish turi (oddiy belgi — qator va tugmalar uchun).
  static IconData kind(WorkSection s) => switch (s) {
    WorkSection.offers => AppIcons.handshake,
    WorkSection.orders => AppIcons.ordersNav,
    WorkSection.urgent => AppIcons.bolt,
    WorkSection.documents => AppIcons.document,
  };

  /// Tezkor advokat xizmati turi (ikki ohangli).
  static IconData urgentKind(String kind) => switch (kind) {
    'video_consultation' => AppIcons.duoVideo,
    'express_video_consultation' => AppIcons.duoBolt,
    'traffic_accident_consultation' => AppIcons.duoCar,
    'chat_consultation' => AppIcons.duoChatText,
    'second_opinion_single' => AppIcons.duoScales,
    'second_opinion_group' => AppIcons.duoUsers,
    _ => AppIcons.duoSupport,
  };

  /// Fayl nomiga qarab belgi (PDF, Word, rasm, ovoz yoki oddiy fayl).
  static IconData file(String name, {bool voice = false}) {
    if (voice) return AppIcons.mic;
    final n = name.toLowerCase();
    if (n.endsWith('.pdf')) return AppIcons.filePdf;
    if (RegExp(r'\.(docx?|rtf|odt)$').hasMatch(n)) return AppIcons.fileDoc;
    if (RegExp(r'\.(png|jpe?g|webp|heic|gif)$').hasMatch(n)) return AppIcons.image;
    return AppIcons.file;
  }

  /// Buyurtma bosqichi.
  static IconData phase(MarketPhase p, {bool awaiting = false}) => switch (p) {
    MarketPhase.pending => awaiting ? AppIcons.notificationsActive : AppIcons.hourglass,
    MarketPhase.ready => AppIcons.hourglass,
    // Portfel: [AppIcons.work] bilan bitta kod nuqtasidagi [AppIcons.roleLawyer]
    // glif jadvalida advokat rasmini olib kelardi (0xe0ee to'qnashuvi).
    MarketPhase.inProgress => AppIcons.experience,
    MarketPhase.review => AppIcons.warning,
    MarketPhase.completed => AppIcons.success,
    MarketPhase.rated => AppIcons.starFill,
    MarketPhase.cancelled => AppIcons.cancel,
  };
}
