import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/public_achievement.dart';

/// Yutuqlar ro'yxati holati.
class AchievementsState {
  const AchievementsState({required this.items, required this.hasMore, this.loadingMore = false});

  final List<PublicAchievement> items;
  final bool hasMore;
  final bool loadingMore;
}

/// Tasdiqlangan yutuqlar (20 tadan, "Yana ko'rsatish"). Xato yoki bo'sh — bo'lim yashirin.
final lawyerAchievementsProvider =
    AsyncNotifierProvider.autoDispose.family<LawyerAchievementsController, AchievementsState, String>(
  LawyerAchievementsController.new,
);

class LawyerAchievementsController extends AsyncNotifier<AchievementsState> {
  LawyerAchievementsController(this.userId);

  final String userId;
  static const pageSize = 20;

  @override
  Future<AchievementsState> build() async {
    final page = await ref.read(lawyersRepositoryProvider).achievements(userId, limit: pageSize);
    return AchievementsState(items: page.items, hasMore: page.hasMore);
  }

  Future<void> loadMore() async {
    final cur = state.value;
    if (cur == null || cur.loadingMore || !cur.hasMore) return;
    state = AsyncData(AchievementsState(items: cur.items, hasMore: cur.hasMore, loadingMore: true));
    try {
      final page = await ref
          .read(lawyersRepositoryProvider)
          .achievements(userId, limit: pageSize, offset: cur.items.length);
      if (!ref.mounted) return;
      state = AsyncData(AchievementsState(items: [...cur.items, ...page.items], hasMore: page.hasMore));
    } catch (_) {
      if (ref.mounted) state = AsyncData(AchievementsState(items: cur.items, hasMore: cur.hasMore));
      rethrow;
    }
  }
}
