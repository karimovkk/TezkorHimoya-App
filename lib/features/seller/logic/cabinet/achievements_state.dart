import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_group.dart';

/// Yutuqlar ro'yxati holati.
class AchievementsState {
  const AchievementsState({
    required this.groups,
    required this.total,
    required this.totalRecords,
    required this.hasMore,
    required this.status,
    this.loadingMore = false,
  });

  final List<AchievementGroup> groups;

  /// Ildizlar soni.
  final int total;

  /// Barcha versiyalar soni.
  final int totalRecords;
  final bool hasMore;

  /// Holat filtri ('' — hammasi).
  final String status;
  final bool loadingMore;

  int get approvedCount => groups.where((g) => g.current != null).length;
  int get pendingCount => groups.where((g) => g.pending != null).length;

  AchievementsState copyWith({
    List<AchievementGroup>? groups,
    int? total,
    int? totalRecords,
    bool? hasMore,
    bool? loadingMore,
  }) => AchievementsState(
    groups: groups ?? this.groups,
    total: total ?? this.total,
    totalRecords: totalRecords ?? this.totalRecords,
    hasMore: hasMore ?? this.hasMore,
    status: status,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}
