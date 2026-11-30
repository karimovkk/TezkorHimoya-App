import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_host_tools.dart';

/// "Ishtirokchilar" ro'yxatidagi holat (tartib ham shu bo'yicha).
enum CallPersonState {
  /// Tashkilotchi.
  host,

  /// Qo'ng'iroqda (LiveKit'da yoki `joined`).
  live,

  /// Taklif qilingan, hali kirmagan.
  invited,

  /// Chiqib ketdi.
  left,

  /// Taklifni rad etdi.
  declined,

  /// Tashkilotchi chiqardi.
  removed;

  /// Ro'yxat oxirida, xira (chiqdi, rad etdi, chiqarilgan).
  bool get out => this == left || this == declined || this == removed;
}

/// "Ishtirokchilar" qatori.
@immutable
class CallPerson {
  const CallPerson({
    required this.userId,
    required this.name,
    required this.state,
    this.avatarUrl = '',
    this.me = false,
    this.connected = false,
    this.speaking = false,
    this.micOn = true,
    this.canMute = false,
    this.canKick = false,
    this.busy = false,
  });

  final String userId;

  /// Ism ('' — noma'lum).
  final String name;
  final CallPersonState state;
  final String avatarUrl;

  /// Men.
  final bool me;

  /// Hozir qo'ng'iroqda (LiveKit).
  final bool connected;

  /// Gapirmoqda.
  final bool speaking;

  /// Mikrofoni yoqiq (LiveKit holati, bo'lmasa ro'yxatdagisi).
  final bool micOn;

  /// Tashkilotchi bu odamni ovozsiz qila oladi / chiqara oladi.
  final bool canMute;
  final bool canKick;

  /// Amal bajarilmoqda.
  final bool busy;

  bool get hasActions => canMute || canKick;

  @override
  bool operator ==(Object other) =>
      other is CallPerson &&
      other.userId == userId &&
      other.name == name &&
      other.state == state &&
      other.avatarUrl == avatarUrl &&
      other.me == me &&
      other.connected == connected &&
      other.speaking == speaking &&
      other.micOn == micOn &&
      other.canMute == canMute &&
      other.canKick == canKick &&
      other.busy == busy;

  @override
  int get hashCode =>
      Object.hash(userId, name, state, avatarUrl, me, connected, speaking, micOn, canMute, canKick, busy);
}

/// Ro'yxat: odamlar va hozir qo'ng'iroqdagilar soni ("Ishtirokchilar · N").
@immutable
class CallPeopleView {
  const CallPeopleView({this.people = const [], this.count = 0, this.loaded = false});

  final List<CallPerson> people;

  /// Hozir qo'ng'iroqdagilar (men bilan).
  final int count;

  /// Qo'ng'iroq holati o'qilgan (taklif qilinganlar va tashkilotchi ma'lum).
  final bool loaded;

  @override
  bool operator ==(Object other) =>
      other is CallPeopleView && listEquals(other.people, people) && other.count == count && other.loaded == loaded;

  @override
  int get hashCode => Object.hash(Object.hashAll(people), count, loaded);
}

/// "Ishtirokchilar · N" (web `CallRoom.tsx`: `activeRoster`, `pstatus`).
///
/// Manba — qo'ng'iroq holati (`participants[]`: rol, holat, mikrofon) va
/// LiveKit (kim ulangan, kim gapirmoqda). Holat o'qilmagan bo'lsa (xona a'zosi
/// bo'lmagan taklif qilingan qatnashchi) — faqat LiveKit'dagilar. Tartib:
/// tashkilotchi, ulanganlar (men — ularning boshida), taklif qilinganlar,
/// oxirida chiqib ketganlar, rad etganlar va chiqarilganlar.
final callPeopleProvider = Provider.autoDispose.family<CallPeopleView, CallSession>((ref, session) {
  final info = ref.watch(callMetaProvider(session));
  final call = ref.watch(callControllerProvider(session));
  final host = ref.watch(callHostToolsProvider(session));
  final view = ref.watch(callHostViewProvider(session));
  final meId = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
  final meName = ref.watch(sessionProvider.select((s) => s.user?.name ?? ''));
  return buildCallPeople(
    participants: info?.participants,
    peers: call.peers,
    active: call.isActive,
    myMicOn: call.micOn,
    me: meId,
    myName: meName,
    canMute: view.canMute,
    canKick: view.canKick,
    busy: host.busyPeople,
    removed: host.removed,
  );
});

/// [callPeopleProvider] ning sof hisobi (testlar uchun ochiq).
CallPeopleView buildCallPeople({
  required List<CallParticipant>? participants,
  required List<CallPeer> peers,
  required bool active,
  required bool myMicOn,
  required String me,
  String myName = '',
  bool canMute = false,
  bool canKick = false,
  Set<String> busy = const {},
  Set<String> removed = const {},
}) {
  final live = {for (final p in peers) p.identity: p};
  final out = <CallPerson>[];
  final seen = <String>{};
  CallPersonState stateOf(CallParticipant p, {required bool connected}) {
    if (p.role == 'host') return CallPersonState.host;
    if (removed.contains(p.userId)) return CallPersonState.removed;
    switch (p.status) {
      case 'removed' || 'kicked':
        return CallPersonState.removed;
      case 'declined':
        return CallPersonState.declined;
      case 'left':
        return connected ? CallPersonState.live : CallPersonState.left;
      case 'invited':
        return connected ? CallPersonState.live : CallPersonState.invited;
      default:
        return CallPersonState.live;
    }
  }

  for (final p in participants ?? const <CallParticipant>[]) {
    if (p.userId.isEmpty || !seen.add(p.userId)) continue;
    final mine = p.userId == me;
    final peer = live[p.userId];
    final connected = mine ? active : peer != null;
    final st = stateOf(p, connected: connected);
    final actionable = !mine && p.role != 'host' && !st.out;
    out.add(
      CallPerson(
        userId: p.userId,
        name: p.name.isNotEmpty ? p.name : (peer?.name.trim() ?? ''),
        state: st,
        avatarUrl: p.avatarUrl,
        me: mine,
        connected: connected,
        speaking: peer?.speaking ?? false,
        micOn: mine ? myMicOn : (peer != null ? !peer.micMuted : p.micEnabled),
        canMute: actionable && canMute,
        canKick: actionable && canKick,
        busy: busy.contains(p.userId),
      ),
    );
  }
  // Ro'yxatda yo'q, lekin qo'ng'iroqdagilar (holat o'qilmagan yoki hali yangilanmagan).
  if (me.isNotEmpty && !seen.contains(me) && active) {
    seen.add(me);
    out.add(
      CallPerson(userId: me, name: myName, state: CallPersonState.live, me: true, connected: true, micOn: myMicOn),
    );
  }
  for (final p in peers) {
    if (p.identity.isEmpty || !seen.add(p.identity)) continue;
    out.add(
      CallPerson(
        userId: p.identity,
        name: p.name.trim(),
        state: CallPersonState.live,
        connected: true,
        speaking: p.speaking,
        micOn: !p.micMuted,
      ),
    );
  }
  int rank(CallPerson p) => switch (p.state) {
    CallPersonState.host => 0,
    CallPersonState.live => p.me ? 1 : 2,
    CallPersonState.invited => 3,
    CallPersonState.left => 4,
    CallPersonState.declined => 5,
    CallPersonState.removed => 6,
  };
  final indexed = out.indexed.toList()
    ..sort((a, b) {
      final r = rank(a.$2).compareTo(rank(b.$2));
      return r != 0 ? r : a.$1.compareTo(b.$1);
    });
  final people = [for (final e in indexed) e.$2];
  final count = active ? peers.length + 1 : people.where((p) => p.connected).length;
  return CallPeopleView(people: people, count: count, loaded: participants != null);
}
