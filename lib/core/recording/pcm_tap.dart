import 'dart:async';
import 'dart:typed_data';

import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/core/recording/pcm_normalizer.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';

/// Bitta trekdan PCM oqimi: ulash va uzish.
abstract interface class PcmTap {
  /// Kadrlarni [onPcm] ga (mono 16 kHz PCM16) yubora boshlaydi. Bir marta.
  void attach(void Function(Int16List pcm) onPcm);

  /// To'xtatadi. Platformadagi bekor qilish AYNAN bir marta kutiladi
  /// (takroriy chaqiruv — o'sha Future).
  Future<void> detach();
}

/// Yozuvga ovoz beradigan manba: mening mikrofonim (`local`) yoki
/// suhbatdoshning bitta ovoz treki (`r:<identity>:<trackSid>`).
///
/// [trackRef] va [mediaId] — trek obyekti va uning `MediaStreamTrack.id` si:
/// LiveKit mikrofonni o'chirib-yoqqanda O'SHA obyektda YANGI media trek
/// yaratadi — shunda manba qayta ulanadi (avval eskisi uziladi).
class PcmSource {
  const PcmSource({
    required this.key,
    required this.local,
    required this.trackRef,
    required this.mediaId,
    required this.createTap,
  });

  final String key;
  final bool local;
  final Object trackRef;
  final String mediaId;

  /// Har ulanish uchun yangi [PcmTap].
  final PcmTap Function() createTap;

  /// Shu manbaning o'zimi (trek obyekti va media trek bir xil).
  bool sameTrack(PcmSource other) => identical(trackRef, other.trackRef) && mediaId == other.mediaId;

  /// LiveKit treki uchun manba.
  factory PcmSource.livekit({required String key, required bool local, required lk.AudioTrack track}) => PcmSource(
    key: key,
    local: local,
    trackRef: track,
    mediaId: track.mediaStreamTrack.id ?? '',
    createTap: () => LiveKitPcmTap(track),
  );
}

/// LiveKit'ning `addAudioRenderer` (lokal va masofaviy treklarda bir xil)
/// orqali PCM — ovoz qo'ng'iroq uchun allaqachon olinayotgan oqimdan, yangi
/// ruxsatsiz. Format — [RecordingFormat.rendererOptions] (16 kHz mono Int16).
///
/// Diqqat (livekit_client 2.13.2, `local.dart:82-98`): bekor qilish
/// funksiyasi `_captureGroups[options]` ni o'chiradi. Mikrofon qayta
/// yoqilgandan keyin shu kalitda YANGI guruh bo'ladi — kech chaqirilgan
/// eski bekor qilish yangisini yetim qoldiradi. Shuning uchun yozuvchi
/// eskisini [detach] qilib (kutib), keyin yangisini ulaydi.
class LiveKitPcmTap implements PcmTap {
  LiveKitPcmTap(this.track);

  final lk.AudioTrack track;
  lk.CancelListenFunc? _cancel;
  Future<void>? _detached;

  @override
  void attach(void Function(Int16List pcm) onPcm) {
    if (_cancel != null || _detached != null) return;
    _cancel = track.addAudioRenderer(
      options: RecordingFormat.rendererOptions,
      onFrame: (f) {
        final pcm = PcmNormalizer.normalize(
          sampleRate: f.sampleRate,
          channels: f.channels,
          data: f.data,
          float32: f.format == lk.AudioFormat.Float32,
        );
        if (pcm != null) onPcm(pcm);
      },
    );
  }

  @override
  Future<void> detach() => _detached ??= _run();

  Future<void> _run() async {
    final cancel = _cancel;
    _cancel = null;
    if (cancel == null) return;
    try {
      await cancel();
    } catch (_) {
      // Trek allaqachon to'xtagan.
    }
  }
}
