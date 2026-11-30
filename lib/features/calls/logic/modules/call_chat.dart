import 'dart:async';

import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_data_channel.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';

/// Chat qatorining turi.
enum CallChatKind {
  /// Ishtirokchi yozgan xabar.
  text,

  /// "X qo'shildi".
  joined,

  /// "X chiqdi".
  left,
}

/// Qo'ng'iroq ichidagi chat xabari (saqlanmaydi — faqat shu qo'ng'iroq davomida).
@immutable
class CallChatMessage {
  const CallChatMessage({
    required this.id,
    required this.from,
    required this.name,
    required this.at,
    this.text = '',
    this.mine = false,
    this.kind = CallChatKind.text,
  });

  final String id;

  /// Yuboruvchi — LiveKit identity = backend `user_id`.
  final String from;

  /// Ism ('' — noma'lum, ekranda "Kimdir").
  final String name;
  final DateTime at;

  /// Matn (boshqalarniki — kontaktlar `•••` bilan yashirilgan).
  final String text;
  final bool mine;
  final CallChatKind kind;

  bool get system => kind != CallChatKind.text;

  @override
  bool operator ==(Object other) =>
      other is CallChatMessage &&
      other.id == id &&
      other.from == from &&
      other.name == name &&
      other.at == at &&
      other.text == text &&
      other.mine == mine &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(id, from, name, at, text, mine, kind);
}

/// Chat holati: xabarlar, o'qilmaganlar soni, oyna ochiqmi.
@immutable
class CallChatState {
  const CallChatState({this.messages = const [], this.unread = 0, this.open = false});

  final List<CallChatMessage> messages;
  final int unread;
  final bool open;

  CallChatState copyWith({List<CallChatMessage>? messages, int? unread, bool? open}) =>
      CallChatState(messages: messages ?? this.messages, unread: unread ?? this.unread, open: open ?? this.open);

  @override
  bool operator ==(Object other) =>
      other is CallChatState && listEquals(other.messages, messages) && other.unread == unread && other.open == open;

  @override
  int get hashCode => Object.hash(Object.hashAll(messages), unread, open);
}

/// Xabar yuborish natijasi.
enum CallChatSend {
  sent,

  /// Bo'sh matn.
  empty,

  /// Telefon, e-pochta, havola yoki @username bor — yuborilmaydi.
  contacts,

  /// Data kanali yopiq (hali ulanmagan yoki uzilgan).
  failed,
}

/// Qo'ng'iroq ichidagi chat (web `CallRoom.tsx`: `sendChat`, `{t:'chat'}`).
///
/// - LiveKit data kanalida `{t: 'chat', text, at}` (ishonchli, saqlanmaydi) —
///   xona a'zosi bo'lmagan taklif qilingan qatnashchida ham ishlaydi.
/// - Kontakt filtri ([chatContacts]): telefon, e-pochta, havola va @username
///   yuborilmaydi; boshqalarnikida ham `•••` bilan yashiriladi.
/// - "X qo'shildi / chiqdi" qatorlari (qayta ulanish paytida va undan keyin
///   [quietAfterReconnect] — jim).
/// - Oyna yopiq turganda kelgan xabarlar — o'qilmaganlar soni (tugmada "9+").
final callChatProvider = NotifierProvider.autoDispose.family<CallChatController, CallChatState, CallSession>(
  CallChatController.new,
);

class CallChatController extends Notifier<CallChatState> {
  CallChatController(this.session);

  final CallSession session;

  static const wireType = 'chat';

  /// Ko'pi bilan shuncha xabar saqlanadi (eskisi tushib qoladi).
  static const maxMessages = 200;

  /// Bitta xabar uzunligi chegarasi (yuborish va qabul).
  static const maxLength = 2000;

  /// Qayta ulangandan keyin shuncha vaqt "qo'shildi/chiqdi" yozilmaydi
  /// (LiveKit suhbatdoshlarni qayta "kiritadi").
  static const quietAfterReconnect = Duration(seconds: 3);

  StreamSubscription<CallDataMessage>? _sub;
  DateTime? _quietUntil;
  int _seq = 0;

  DateTime _now() => ref.read(callRoomNowProvider)();

  @override
  CallChatState build() {
    ref.listen(callDataProvider(session), (_, _) {});
    _sub = ref.read(callDataProvider(session)).messages.listen(_onData);
    ref.onDispose(() => unawaited(_sub?.cancel()));
    ref.listen<CallViewState>(callControllerProvider(session), _onCall);
    return const CallChatState();
  }

  String get _me => ref.read(sessionProvider).user?.id ?? '';

  /// Ism: qo'ng'iroq ro'yxati → LiveKit nomi → ''.
  String nameOf(String identity) {
    final p = ref.read(callMetaProvider(session))?.participant(identity);
    if (p != null && p.name.isNotEmpty) return p.name;
    for (final peer in ref.read(callControllerProvider(session)).peers) {
      if (peer.identity == identity && peer.name.trim().isNotEmpty) return peer.name.trim();
    }
    return '';
  }

  void _onData(CallDataMessage m) {
    if (!ref.mounted || m.type != wireType) return;
    final raw = m.data['text'];
    if (raw is! String) return;
    var text = raw.trim();
    if (text.isEmpty || m.from == _me) return;
    if (text.length > maxLength) text = text.substring(0, maxLength);
    final atMs = m.data['at'];
    final at = atMs is num ? DateTime.fromMillisecondsSinceEpoch(atMs.toInt()) : _now();
    final id = '${m.from}-${atMs is num ? atMs.toInt() : at.millisecondsSinceEpoch}';
    if (state.messages.any((x) => x.id == id)) return;
    _add(
      CallChatMessage(id: id, from: m.from, name: nameOf(m.from), at: at, text: maskContacts(text)),
      unread: !state.open,
    );
  }

  void _onCall(CallViewState? prev, CallViewState next) {
    if (!ref.mounted || prev == null) return;
    if (prev.phase == CallPhase.reconnecting && next.phase != CallPhase.reconnecting) {
      _quietUntil = _now().add(quietAfterReconnect);
    }
    if (!next.isActive || next.phase == CallPhase.reconnecting) return;
    final quiet = _quietUntil;
    if (quiet != null && _now().isBefore(quiet)) return;
    final before = {for (final p in prev.peers) p.identity: p.name};
    final after = {for (final p in next.peers) p.identity: p.name};
    String name(String id, String lk) {
      final n = nameOf(id);
      return n.isNotEmpty ? n : lk.trim();
    }

    for (final e in after.entries) {
      if (!before.containsKey(e.key)) _system(CallChatKind.joined, e.key, name(e.key, e.value));
    }
    for (final e in before.entries) {
      if (!after.containsKey(e.key)) _system(CallChatKind.left, e.key, name(e.key, e.value));
    }
  }

  void _system(CallChatKind kind, String from, String name) {
    final at = _now();
    _add(CallChatMessage(id: 'sys-${_seq++}-$from', from: from, name: name, at: at, kind: kind), unread: false);
  }

  void _add(CallChatMessage m, {required bool unread}) {
    var list = [...state.messages, m];
    if (list.length > maxMessages) list = list.sublist(list.length - maxMessages);
    state = state.copyWith(messages: list, unread: unread ? state.unread + 1 : state.unread);
  }

  /// Matnni tekshiradi: yuborib bo'ladimi.
  static CallChatSend check(String text) {
    final t = text.trim();
    if (t.isEmpty) return CallChatSend.empty;
    return chatContacts(t).isNotEmpty ? CallChatSend.contacts : CallChatSend.sent;
  }

  /// Xabar yuborish (data kanalida, ishonchli).
  Future<CallChatSend> send(String text) async {
    var t = text.trim();
    final ok = check(t);
    if (ok != CallChatSend.sent) return ok;
    if (t.length > maxLength) t = t.substring(0, maxLength);
    final at = _now();
    final sent = await ref.read(callDataProvider(session)).send({
      't': wireType,
      'text': t,
      'at': at.millisecondsSinceEpoch,
    });
    if (!sent) return CallChatSend.failed;
    if (!ref.mounted) return CallChatSend.sent;
    _add(
      CallChatMessage(
        id: 'me-${at.millisecondsSinceEpoch}-${_seq++}',
        from: _me,
        name: '',
        at: at,
        text: t,
        mine: true,
      ),
      unread: false,
    );
    return CallChatSend.sent;
  }

  /// Oyna ochildi (o'qilmaganlar nolga) yoki yopildi.
  void setOpen(bool open) {
    if (!ref.mounted) return;
    state = state.copyWith(open: open, unread: open ? 0 : state.unread);
  }
}
