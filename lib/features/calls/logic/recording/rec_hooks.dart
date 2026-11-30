import 'dart:async';

import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/features/calls/logic/recording/call_recording.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_server_event.dart';

/// `CallController` ga ulash uchun tayyor qismlar (B bosqichi, hook'lar):
/// controllerdagi o'zgarish bir necha qatordan iborat bo'lsin va tartib
/// qoidalari (yozuv — uzishdan OLDIN) testlangan joyda tursin.
abstract final class RecHooks {
  /// H3. LiveKit hodisalarini yozib olishga uzatadi: HAR ma'lumot paketi
  /// (mavzu filtrisiz), kirdi/chiqdi, treklar, mikrofon, qayta ulanish va
  /// metama'lumot (rol). [rec] — joriy yozib olish (null — hali yo'q).
  static void wire(lk.EventsListener<lk.RoomEvent> events, CallRecording? Function() rec) {
    void changed(Object _) => rec()?.onRoomChanged();
    events
      ..on<lk.DataReceivedEvent>((e) => rec()?.onData(e.participant?.identity, e.data))
      ..on<lk.ParticipantConnectedEvent>((e) => rec()?.onJoined(e.participant.identity))
      ..on<lk.ParticipantDisconnectedEvent>((e) => rec()?.onLeft(e.participant.identity))
      ..on<lk.TrackSubscribedEvent>(changed)
      ..on<lk.TrackUnsubscribedEvent>(changed)
      ..on<lk.TrackMutedEvent>(changed)
      ..on<lk.TrackUnmutedEvent>(changed)
      ..on<lk.LocalTrackPublishedEvent>(changed)
      ..on<lk.LocalTrackUnpublishedEvent>(changed)
      ..on<lk.RoomReconnectedEvent>(changed)
      ..on<lk.ParticipantMetadataUpdatedEvent>(changed)
      ..on<lk.ParticipantNameUpdatedEvent>(changed);
  }

  /// H5. Signal socketi yoki `/ws/users/me` kadri yozib olishniki.
  static bool isRecordingEvent(String event) => event.startsWith('call.recording_');

  /// `chat_call_events.dart` ruxsat ro'yxatiga qo'shiladiganlar.
  static const serverEvents = RecServerEvent.events;

  /// H8. Avval yozuv to'xtatilib saqlanadi (ko'pi bilan
  /// [CallRecording.endStopLimit]), KEYIN xona uziladi — aks holda oxirgi
  /// soniyalar va `rec off` xabari yo'qoladi.
  static Future<void> endThenDisconnect(CallRecording? rec, Future<void> Function() disconnect) async {
    if (rec != null) {
      try {
        await rec.end();
      } catch (_) {
        // Yozuvchi o'zi saqlaydi.
      }
    }
    await disconnect();
  }
}
