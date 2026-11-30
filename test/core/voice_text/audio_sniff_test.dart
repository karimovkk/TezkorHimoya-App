import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/voice_text/audio_sniff.dart';

import 'voice_media.dart';

// Konteyner faqat boshidagi belgilar bo'yicha (kengaytma va MIME emas).

void main() {
  List<int> bytes(String ascii, {int pad = 16}) => [...ascii.codeUnits, ...List.filled(pad, 0)];

  test('every supported magic', () {
    final cases = <List<int>, AudioContainer>{
      [0x1A, 0x45, 0xDF, 0xA3, 0x9F, 0x42]: AudioContainer.webm,
      bytes('OggS'): AudioContainer.ogg,
      [0, 0, 0, 0x20, ...'ftypM4A '.codeUnits, 0, 0]: AudioContainer.mp4,
      bytes('caff'): AudioContainer.caf,
      [...'RIFF'.codeUnits, 1, 2, 3, 4, ...'WAVE'.codeUnits, 0]: AudioContainer.wav,
      [...'FORM'.codeUnits, 1, 2, 3, 4, ...'AIFF'.codeUnits, 0]: AudioContainer.aiff,
      [...'FORM'.codeUnits, 1, 2, 3, 4, ...'AIFC'.codeUnits, 0]: AudioContainer.aiff,
      bytes('fLaC'): AudioContainer.flac,
      bytes('#!AMR\n'): AudioContainer.amr,
      bytes('ID3'): AudioContainer.mp3,
      [0xFF, 0xFB, 0x90, 0x44]: AudioContainer.mp3,
      [0xFF, 0xF1, 0x50, 0x80]: AudioContainer.aac,
      [0xFF, 0xF9, 0x50, 0x80]: AudioContainer.aac,
    };
    for (final MapEntry(key: input, value: expected) in cases.entries) {
      expect(sniffAudio(input), expected, reason: input.take(8).toList().toString());
    }
  });

  test('real fixtures', () {
    expect(sniffAudio(fixture('ru.webm')), AudioContainer.webm);
    expect(sniffAudio(fixture('en.ogg')), AudioContainer.ogg);
    expect(sniffAudio(fixture('ru.m4a')), AudioContainer.mp4);
    expect(sniffAudio(fixture('ru.opus.caf')), AudioContainer.caf);
  });

  test('truncated, empty and unknown input', () {
    expect(sniffAudio(const []), AudioContainer.unknown);
    expect(sniffAudio(const [0x1A, 0x45, 0xDF]), AudioContainer.unknown);
    expect(sniffAudio('Ogg'.codeUnits), AudioContainer.unknown);
    expect(sniffAudio([0, 0, 0, 0x20, ...'fty'.codeUnits]), AudioContainer.unknown);
    expect(sniffAudio([...'RIFF'.codeUnits, 1, 2, 3, 4, ...'AVI '.codeUnits]), AudioContainer.unknown);
    expect(sniffAudio([...'FORM'.codeUnits, 1, 2, 3, 4, ...'ILBM'.codeUnits]), AudioContainer.unknown);
    expect(sniffAudio(const [0xFF]), AudioContainer.unknown);
    expect(sniffAudio(const [0xFF, 0x00, 0x00]), AudioContainer.unknown);
    expect(sniffAudio('%PDF-1.7'.codeUnits), AudioContainer.unknown);
    expect(sniffAudio(const [0x89, 0x50, 0x4E, 0x47]), AudioContainer.unknown);
  });

  test('only WebM and Ogg need the remux', () {
    expect(
      [
        for (final c in AudioContainer.values)
          if (c.needsRemux) c,
      ],
      [AudioContainer.webm, AudioContainer.ogg],
    );
    expect(AudioContainer.mp4.extension, 'm4a');
    expect(AudioContainer.unknown.extension, '');
  });
}
