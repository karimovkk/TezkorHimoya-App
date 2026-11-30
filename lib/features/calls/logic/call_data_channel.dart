import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/core/calls/call_session.dart';

/// LiveKit data kanalidagi xabar: UTF-8 JSON obyekt, `t` — turi.
///
/// Web (`components/chat/CallRoom.tsx`) turlari: `chat` (`{t, text, at}` —
/// qo'ng'iroq ichidagi chat, saqlanmaydi), `rec` (`{t, on, at}` — yozib
/// olmoqda), `role` (`{t, approver}`), `recask` / `recans` (yozish roziligi
/// zaxira yo'li), `extans` (`{t, allowed}` — mijozning pullik uzaytirishga
/// javobi; HTTP yo'li yo'q), `guard` (`{t, why}`). Ilovaning o'z turlari `th.`
/// bilan boshlanadi (web noma'lum turni e'tiborsiz qoldiradi).
@immutable
class CallDataMessage {
  const CallDataMessage({required this.type, required this.data, this.from = '', this.topic = ''});

  /// `t` maydoni.
  final String type;

  /// Butun xabar (`t` bilan).
  final Map<String, dynamic> data;

  /// Yuboruvchi — LiveKit identity = backend `user_id` ('' — server).
  final String from;
  final String topic;

  /// Xabar hajmi chegarasi (begona katta paketlarga qarshi).
  static const maxBytes = 64 * 1024;

  /// Hech qachon xato tashlamaydi: buzilgan, obyekt bo'lmagan, `t` siz yoki
  /// juda katta paket — null.
  static CallDataMessage? decode(List<int> bytes, {String from = '', String topic = ''}) {
    if (bytes.isEmpty || bytes.length > maxBytes) return null;
    try {
      final v = jsonDecode(utf8.decode(bytes, allowMalformed: true));
      if (v is! Map) return null;
      final data = v.map((k, x) => MapEntry('$k', x));
      final t = data['t'];
      if (t is! String || t.trim().isEmpty) return null;
      return CallDataMessage(type: t.trim(), data: data, from: from, topic: topic);
    } catch (_) {
      return null;
    }
  }

  /// Yuborish uchun baytlar (`JSON.stringify` kabi — kalitlar tartibi
  /// saqlanadi). `t` siz yoki juda katta xabar — null.
  static List<int>? encode(Map<String, Object?> message) {
    final t = message['t'];
    if (t is! String || t.trim().isEmpty) return null;
    try {
      final bytes = utf8.encode(jsonEncode(message));
      return bytes.length > maxBytes ? null : bytes;
    } catch (_) {
      return null;
    }
  }
}

/// Qo'ng'iroqning LiveKit data kanali ([callDataProvider]): kelgan xabarlar
/// ([messages]) va yuborish ([send], doim `reliable`; [send] ning `to` —
/// faqat shu identity'larga, bo'sh — hammaga).
///
/// Xonani qo'ng'iroq boshqaruvchisi ulaydi ([attach] — har yangi LiveKit xonasi,
/// "Qayta urinish"da ham; [detach] — yopilganda). Xona yo'q yoki ulanmagan
/// bo'lsa [send] false qaytaradi.
class CallDataChannel {
  final _messages = StreamController<CallDataMessage>.broadcast();
  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;

  /// Kelgan xabarlar (har xonadan).
  Stream<CallDataMessage> get messages => _messages.stream;

  /// Yuborsa bo'ladi (xona ulangan).
  bool get ready => _room?.localParticipant != null;

  /// Mening identity'm ('' — ulanmagan).
  String get myIdentity => _room?.localParticipant?.identity ?? '';

  /// Xonani ulaydi (oldingisi uziladi).
  void attach(lk.Room room) {
    if (identical(room, _room)) return;
    detach();
    _room = room;
    _listener = room.createListener()..on<lk.DataReceivedEvent>(_onData);
  }

  /// Xona uzildi (yangisi hali yo'q).
  void detach() {
    final listener = _listener;
    _listener = null;
    _room = null;
    if (listener != null) unawaited(listener.dispose());
  }

  void _onData(lk.DataReceivedEvent e) {
    final m = CallDataMessage.decode(e.data, from: e.participant?.identity ?? '', topic: e.topic ?? '');
    if (m != null && !_messages.isClosed) _messages.add(m);
  }

  /// Xabar yuboradi (ishonchli). true — LiveKit qabul qildi.
  Future<bool> send(Map<String, Object?> message, {List<String> to = const []}) async {
    final lp = _room?.localParticipant;
    final bytes = CallDataMessage.encode(message);
    if (lp == null || bytes == null) return false;
    final targets = [
      for (final id in to)
        if (id.trim().isNotEmpty) id.trim(),
    ];
    try {
      await lp.publishData(bytes, reliable: true, destinationIdentities: targets.isEmpty ? null : targets);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> dispose() async {
    detach();
    await _messages.close();
  }
}

/// Qo'ng'iroqning data kanali. Argument — o'sha [CallSession] obyekti.
/// Qo'ng'iroq boshqaruvchisi uni qo'ng'iroq davomida tirik ushlaydi; modullar
/// `ref.watch` qiladi (boshqaruvchini yaratmaydi).
final callDataProvider = Provider.autoDispose.family<CallDataChannel, CallSession>((ref, session) {
  final channel = CallDataChannel();
  ref.onDispose(() => unawaited(channel.dispose()));
  return channel;
});
