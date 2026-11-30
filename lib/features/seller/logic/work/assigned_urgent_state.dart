import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';

/// Biriktirilgan Tezkor advokat so'rovlari.
class AssignedUrgentState {
  const AssignedUrgentState({required this.items, this.missing = false});

  /// Mavjud emas: rol uchun yopiq (401/403) yoki eski backend (404/405/501).
  const AssignedUrgentState.missing() : items = const [], missing = true;

  /// Diqqat tartibida.
  final List<AssignedUrgent> items;
  final bool missing;
}
