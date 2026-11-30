import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievements_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Advokat yutuqlari (`GET /marketplace/me/achievements`), holat filtri va
/// "yana ko'rsatish". Dastur tahlili, operator qarori yoki tekshiruv chati
/// (`marketplace.achievement_*`) kelganda ro'yxat qayta o'qiladi.
final achievementsProvider = AsyncNotifierProvider.autoDispose<AchievementsController, AchievementsState>(
  AchievementsController.new,
);

class AchievementsController extends AsyncNotifier<AchievementsState> {
  String _status = '';

  /// Qayta yuklashda ko'rilgan miqdor saqlanadi.
  int _shown = 0;
  Timer? _debounce;

  /// Ro'yxat avlodi: filtr o'zgarsa yoki ro'yxat qayta qurilsa oshadi. Eski
  /// "yana ko'rsatish" javobi yangi holat ustiga yozilmaydi (notifier qayta
  /// qurilganda ham `ref.mounted` true qoladi).
  int _generation = 0;

  static final _events = RegExp(r'^marketplace\.achievement_(ai_analysis_completed|reviewed|review_chat_opened)$');

  @override
  Future<AchievementsState> build() async {
    _generation++;
    final socket = ref.read(userSocketProvider);
    final events = socket.on('marketplace.achievement_').listen((e) {
      if (_events.hasMatch(str(e['event']))) _reloadSoon();
    });
    final resync = socket.reconnected.listen((_) => _reloadSoon());
    ref.onDispose(() {
      events.cancel();
      resync.cancel();
      _debounce?.cancel();
    });
    const page = AchievementsRepository.pageSize;
    final r = await ref
        .read(achievementsRepositoryProvider)
        .list(status: _status.isEmpty ? null : _status, limit: _shown > page ? _shown : page);
    _shown = r.groups.length;
    return AchievementsState(
      groups: r.groups,
      total: r.total,
      totalRecords: r.totalRecords,
      hasMore: r.hasMore,
      status: _status,
    );
  }

  void _reloadSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (ref.mounted) ref.invalidateSelf();
    });
  }

  void setStatus(String status) {
    if (status == _status) return;
    _status = status;
    _shown = 0;
    _generation++;
    ref.invalidateSelf();
  }

  /// Keyingi sahifa (takrorlar `root_id` bo'yicha tashlanadi). So'rov paytida
  /// filtr o'zgarsa yoki ro'yxat qayta o'qilsa, javob tashlanadi.
  Future<void> loadMore() async {
    final current = state.value;
    // Ro'yxat qayta o'qilayotganda eski holatdan sahifa so'ralmaydi.
    if (current == null || !current.hasMore || current.loadingMore || state.isLoading) return;
    final generation = _generation;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final r = await ref
          .read(achievementsRepositoryProvider)
          .list(status: current.status.isEmpty ? null : current.status, offset: current.groups.length);
      if (!ref.mounted || generation != _generation) return;
      final seen = current.groups.map((g) => g.rootId).toSet();
      final next = [...current.groups, ...r.groups.where((g) => !seen.contains(g.rootId))];
      _shown = next.length;
      state = AsyncData(
        current.copyWith(
          groups: next,
          total: r.total,
          totalRecords: r.totalRecords,
          hasMore: r.hasMore,
          loadingMore: false,
        ),
      );
    } catch (_) {
      // Eskirgan so'rovning xatosi endi ahamiyatsiz.
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(current.copyWith(loadingMore: false));
      rethrow;
    }
  }

  /// Bitta dalil fayl (har biri alohida so'rov).
  Future<EvidenceFile> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) =>
      ref.read(achievementsRepositoryProvider).uploadEvidence(file, onProgress: onProgress);

  /// Yutuq yoki yangi versiyani yuboradi, keyin ro'yxatni yangilaydi.
  Future<void> submit(AchievementInput input) async {
    await ref.read(achievementsRepositoryProvider).create(input);
    if (ref.mounted) ref.invalidateSelf();
  }
}
