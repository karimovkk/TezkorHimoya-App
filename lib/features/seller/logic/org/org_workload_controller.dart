import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/org/models/org_work_item.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/org_providers.dart';

/// Ish yuklamasi kaliti: tashkilot va (a'zo sahifasida) qulflangan a'zo.
typedef OrgWorkloadKey = ({String orgId, String memberId});

/// Ish yuklamasidagi holat filtri qiymatlari (web `OwnerWorkload.STATUSES`).
const orgWorkStatuses = ['pending', 'in_progress', 'completed', 'cancelled'];

/// Ish yuklamasi holati: filtrlar va yuklangan sahifalar.
class OrgWorkloadState {
  const OrgWorkloadState({
    required this.member,
    required this.status,
    required this.items,
    required this.total,
    required this.hasMore,
    this.loadingMore = false,
  });

  /// Tanlangan a'zo (bo'sh — hammasi).
  final String member;

  /// Tanlangan holat (bo'sh — hammasi).
  final String status;
  final List<OrgWorkItem> items;
  final int total;
  final bool hasMore;
  final bool loadingMore;

  OrgWorkloadState copyWith({List<OrgWorkItem>? items, int? total, bool? hasMore, bool? loadingMore}) =>
      OrgWorkloadState(
        member: member,
        status: status,
        items: items ?? this.items,
        total: total ?? this.total,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
      );
}

/// Egasining ish yuklamasi (`GET /organizations/{id}/owner/workload`, web
/// `OwnerWorkload`): a'zo va holat bo'yicha filtr, 50 tadan sahifalar.
final orgWorkloadProvider = AsyncNotifierProvider.autoDispose
    .family<OrgWorkloadController, OrgWorkloadState, OrgWorkloadKey>(OrgWorkloadController.new);

class OrgWorkloadController extends AsyncNotifier<OrgWorkloadState> {
  OrgWorkloadController(this.key);

  final OrgWorkloadKey key;

  late String _member = key.memberId;
  String _status = '';

  /// Filtr o'zgarsa oshadi — eski so'rovning sahifasi yangi natija ustiga yozilmaydi.
  int _generation = 0;

  @override
  Future<OrgWorkloadState> build() async {
    _generation++;
    final page = await ref.read(orgRepositoryProvider).workload(key.orgId, member: _member, status: _status);
    return OrgWorkloadState(
      member: _member,
      status: _status,
      items: page.items,
      total: page.total,
      hasMore: page.hasMore,
    );
  }

  /// A'zo filtri (a'zo sahifasida qulflangan — o'zgarmaydi).
  void setMember(String member) {
    if (key.memberId.isNotEmpty || member == _member) return;
    _member = member;
    ref.invalidateSelf();
  }

  void setStatus(String status) {
    if (status == _status) return;
    _status = status;
    ref.invalidateSelf();
  }

  /// Keyingi sahifa. Xato chaqiruvchiga tashlanadi; filtr o'zgarsa javob tashlanadi.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore || state.isLoading) return;
    final generation = _generation;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final page = await ref
          .read(orgRepositoryProvider)
          .workload(key.orgId, offset: current.items.length, member: current.member, status: current.status);
      if (!ref.mounted || generation != _generation) return;
      final seen = {for (final w in current.items) '${w.kind}-${w.id}'};
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...page.items.where((w) => !seen.contains('${w.kind}-${w.id}'))],
          total: page.total,
          hasMore: page.hasMore && page.items.isNotEmpty,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(current.copyWith(loadingMore: false));
      rethrow;
    }
  }
}
