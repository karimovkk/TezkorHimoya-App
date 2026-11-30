import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/assigned_urgent_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_rules.dart';

final urgentActionsProvider = Provider.autoDispose<UrgentActions>(
  (ref) => UrgentActions(ref.read(assignedUrgentRepositoryProvider)),
);

/// Ro'yxatdan ham, tafsilotdan ham ishlatiladigan amal: uchrashuvga
/// qatnashchi sifatida qo'shilish (join-token).
///
/// Web: `UrgentAssignedPanel.tsx` (join tugmasi → `CallRoom`, token xonadan).
class UrgentActions {
  UrgentActions(this._repo);

  final AssignedUrgentRepository _repo;

  Future<CallSession> join(AssignedUrgent r, {required String title}) =>
      _repo.join(roomId: r.secureChatRoomId, callId: r.callId, callType: UrgentRules.callType(r), title: title);
}
