import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_playback.dart';

import 'voice_media.dart';

// iPhone'da WebM/Ogg ovozli xabarni tinglash: o'sha ovoz CAF qutisida
// (qayta kodlanmaydi); boshqa format yoki buzilgan fayl — o'zgarishsiz.

void main() {
  Future<Uint8List> sync(Uint8List b) async => remuxOpusToCaf(b);

  test('WebM and Ogg → .caf with the same name', () async {
    final webm = await voicePlayableCopy(
      DownloadedFile(bytes: fixture('ru.webm'), fileName: 'voice-1732101112000.webm', contentType: 'audio/webm'),
      remux: sync,
    );
    expect(webm.fileName, 'voice-1732101112000.caf');
    expect(webm.contentType, 'audio/x-caf');
    expect(webm.bytes, fixture('ru_from_webm.caf'));
    final ogg = await voicePlayableCopy(
      DownloadedFile(bytes: fixture('en.ogg'), fileName: ''),
      fallbackName: 'voice.ogg',
      remux: sync,
    );
    expect(ogg.fileName, 'voice.caf');
    final unnamed = await voicePlayableCopy(
      DownloadedFile(bytes: fixture('en.ogg'), fileName: ''),
      remux: sync,
    );
    expect(unnamed.fileName, 'voice.caf');
  });

  test('m4a and a broken WebM stay as they are', () async {
    final m4a = DownloadedFile(bytes: fixture('ru.m4a'), fileName: 'voice.m4a');
    expect(identical(await voicePlayableCopy(m4a, remux: sync), m4a), isTrue);
    final broken = DownloadedFile(bytes: Uint8List.fromList([0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3]), fileName: 'v.webm');
    expect(identical(await voicePlayableCopy(broken, remux: sync), broken), isTrue);
  });

  test('off outside iOS (tests run on the host)', () async {
    final f = DownloadedFile(bytes: fixture('ru.webm'), fileName: 'v.webm');
    expect(identical(await voicePlayableOnIos(f), f), isTrue);
  });
}
