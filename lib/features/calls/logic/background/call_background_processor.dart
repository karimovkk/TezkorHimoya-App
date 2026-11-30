import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/core/platform/call_background.dart';

/// LiveKit kamera trekiga fon effektini ulaydi. Trek yaratilganda ([init]) va qayta yaratilganda ([restart] —
/// kamera almashishi, o'chirib-yoqish, sifat pog'onasi) native ishlovchi yangi trek suhbatdoshga
/// jo'natilishidan OLDIN qo'shiladi: haqiqiy fon bir kadr ham ketmaydi. Kadrlar o'sha trekning o'zida
/// ishlanadi ([processedTrack] — yo'q). Har kamera treki — o'z nusxasi.
class CallBackgroundTrackProcessor implements lk.TrackProcessor<lk.VideoProcessorOptions> {
  CallBackgroundTrackProcessor(this._channel);

  final CallBackgroundChannel _channel;
  String? _trackId;

  /// Hozir ulangan trek (testlar uchun).
  String? get trackId => _trackId;

  @override
  String get name => 'tezkor-call-background';

  @override
  Future<void> init(lk.VideoProcessorOptions options) => attachTrack(options.track.id);

  @override
  Future<void> restart(lk.VideoProcessorOptions options) => attachTrack(options.track.id);

  @override
  Future<void> destroy() async {
    final id = _trackId;
    _trackId = null;
    if (id != null) await _channel.detach(id);
  }

  @override
  Future<void> onPublish(lk.Room room) async {}

  @override
  Future<void> onUnpublish() async {}

  @override
  get processedTrack => null;

  /// Ishlovchini [id] trekiga o'tkazadi (eskisidan uziladi). [init] va [restart] shuni chaqiradi.
  Future<void> attachTrack(String? id) async {
    final old = _trackId;
    if (old != null && old != id) await _channel.detach(old);
    if (id == null || id.isEmpty) {
      _trackId = null;
      return;
    }
    _trackId = id;
    await _channel.attach(id);
  }
}
