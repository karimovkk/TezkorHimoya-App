import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/core/recording/pcm_tap.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_message.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_room.dart';

/// [RecRoom] — LiveKit xonasining o'zi (livekit_client 2.13.2).
///
/// - Xabarlar: `localParticipant.publishData(utf8 JSON, reliable: true)`,
///   mavzusiz; [RecRoom.publish] ning `to` — `destinationIdentities`.
/// - Ovoz: `local` — mikrofon e'lon qilingan va o'chirilmagan bo'lsagina
///   (o'chirilganda LiveKit trekni to'xtatadi, qayta yoqilganda yangi media
///   trek yaratadi — yozuvchi buni [PcmSource.mediaId] dan biladi);
///   `r:<identity>:<trackSid>` — har obuna bo'lingan masofaviy ovoz treki
///   (ekran ulashish ovozi ham).
class LiveKitRecRoom implements RecRoom {
  LiveKitRecRoom(this.room);

  final lk.Room room;

  static const localKey = 'local';

  static String remoteKey(String identity, String trackSid) => 'r:$identity:$trackSid';

  @override
  String get myIdentity => room.localParticipant?.identity ?? '';

  @override
  bool get connected => room.connectionState == lk.ConnectionState.connected;

  @override
  List<RecPeer> get peers => [
    for (final p in room.remoteParticipants.values)
      RecPeer(identity: p.identity, name: p.name.trim(), metadata: p.metadata),
  ];

  @override
  Future<void> publish(RecMessage message, {List<String>? to}) async {
    final lp = room.localParticipant;
    if (lp == null) throw StateError('not connected');
    await lp.publishData(message.encode(), reliable: true, destinationIdentities: to);
  }

  @override
  Map<String, PcmSource> audioSources() {
    final out = <String, PcmSource>{};
    final lp = room.localParticipant;
    if (lp != null) {
      final pub = lp.getTrackPublicationBySource(lk.TrackSource.microphone);
      final track = pub?.track;
      if (pub != null && !pub.muted && track is lk.LocalAudioTrack && !track.muted) {
        out[localKey] = PcmSource.livekit(key: localKey, local: true, track: track);
      }
    }
    for (final p in room.remoteParticipants.values) {
      for (final pub in p.audioTrackPublications) {
        final track = pub.track;
        if (track == null) continue;
        final key = remoteKey(p.identity, pub.sid);
        out[key] = PcmSource.livekit(key: key, local: false, track: track);
      }
    }
    return out;
  }
}
