import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_file_ref.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';

/// Buyurtmaning nazorat ro'yxati: faqat ish bosqichlarida yuklanadi
/// (null — ro'yxat yo'q yoki bosqich mos emas). Bandni saqlash: dalil
/// fayllari yuklanadi, keyin `PATCH`.
///
/// Web: `components/marketplace/order/OrderChecklist.tsx`,
/// `useOrderDetail.ts` (`loadChecklist`).
final orderChecklistProvider = AsyncNotifierProvider.autoDispose
    .family<OrderChecklistController, OrderChecklist?, String>(OrderChecklistController.new);

class OrderChecklistController extends AsyncNotifier<OrderChecklist?> {
  OrderChecklistController(this.orderId);

  final String orderId;

  StreamSubscription<Map<String, dynamic>>? _events;

  SellerOrdersRepository get _repo => ref.read(sellerOrdersRepositoryProvider);

  @override
  Future<OrderChecklist?> build() async {
    ref.onDispose(() => _events?.cancel());
    // Bosqich yoki ro'yxat havolasi o'zgarganda qayta yuklanadi.
    final key = await ref.watch(
      sellerOrderProvider(orderId)
          .selectAsync((o) => (workPhases.contains(marketPhaseOf(o)), o.urls.checklist, o.status)),
    );
    if (!key.$1 || !ref.mounted) return null;
    _events = ref.read(userSocketProvider).events.listen((ev) {
      if (WorkEvents.nameOf(ev).contains('checklist') && WorkEvents.concernsOrder(ev, orderId: orderId)) {
        unawaited(reload().catchError((_) {}));
      }
    });
    return _fetch();
  }

  Future<OrderChecklist?> _fetch() async {
    final order = await ref.read(sellerOrderProvider(orderId).future);
    try {
      final c = await _repo.checklist(order);
      return c.items.isEmpty ? null : c;
    } on ApiError catch (e) {
      if (e.status == 404 || e.status == 405) return null;
      rethrow;
    }
  }

  /// Qayta o'qish (ro'yxat ko'rinib turgan bo'lsa xato tashlanadi).
  Future<void> reload() async {
    try {
      final next = await _fetch();
      if (ref.mounted) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  /// Bandni saqlash. [keepFiles]/[keepImages] — avval saqlangan dalillar,
  /// [newFiles]/[newImages] — yangi tanlanganlar (faqat `done` da yuklanadi).
  Future<void> saveItem(
    ChecklistItem item, {
    required ChecklistStatus status,
    required String comment,
    required List<WorkFileRef> keepFiles,
    required List<WorkFileRef> keepImages,
    required List<WorkUpload> newFiles,
    required List<WorkUpload> newImages,
    required bool sendImages,
    required String caption,
  }) async {
    final order = await ref.read(sellerOrderProvider(orderId).future);
    final current = state.value;
    final done = status == ChecklistStatus.done;
    final files = <WorkFileRef>[if (done) ...keepFiles];
    final images = <WorkFileRef>[if (done) ...keepImages];
    if (done) {
      for (final f in newFiles) {
        files.add(await _repo.uploadEvidence(order, current?.upload, f, caption));
      }
      for (final f in newImages) {
        images.add(await _repo.uploadEvidence(order, current?.upload, f, caption));
      }
    }
    final next = await _repo.updateChecklistItem(
      orderId,
      item,
      status: status,
      comment: comment,
      files: files,
      images: sendImages ? images : null,
    );
    if (!ref.mounted) return;
    if (next != null && next.items.isNotEmpty) {
      state = AsyncData(next);
    } else {
      await reload().catchError((_) {});
    }
  }
}
