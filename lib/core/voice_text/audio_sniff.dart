/// Audio fayl konteyneri — faqat faylning boshidagi belgilar ("sehrli
/// baytlar") bo'yicha. Kengaytma va MIME turiga ishonilmaydi: Chrome'ning
/// `.webm` ovozli xabari ham, `video/webm` deb kelgan fayl ham shu yerda
/// to'g'ri taniladi.
enum AudioContainer {
  /// WebM / Matroska (`1A 45 DF A3`) — Chrome, Edge, Firefox (ba'zan) yozadi; iPhone o'zi o'qimaydi.
  webm('webm'),

  /// Ogg (`OggS`) — Firefox.
  ogg('ogg'),

  /// MP4 / M4A (`ftyp` 4-baytdan) — Safari.
  mp4('m4a'),

  /// Apple CAF (`caff`).
  caf('caf'),

  /// WAV (`RIFF` … `WAVE`).
  wav('wav'),

  /// MP3 (`ID3` yoki kadr sinxroni `FF Ex`).
  mp3('mp3'),

  /// AAC ADTS oqimi (`FF F1` / `FF F9` — sinxron, "layer" bitlari 0).
  aac('aac'),

  /// AIFF / AIFC (`FORM` … `AIFF`/`AIFC`).
  aiff('aiff'),

  /// FLAC (`fLaC`).
  flac('flac'),

  /// AMR (`#!AMR`).
  amr('amr'),

  /// Tanilmadi.
  unknown('');

  const AudioContainer(this.extension);

  /// Vaqtinchalik fayl kengaytmasi (Apple audio fayl turini shundan ham taxmin qiladi).
  final String extension;

  /// Telefon o'qishi uchun avval CAF'ga ko'chirish kerak (Opus — WebM yoki Ogg ichida).
  bool get needsRemux => this == webm || this == ogg;
}

/// Baytlar boshidan konteynerni aniqlaydi. Bo'sh yoki qisqa — [AudioContainer.unknown].
AudioContainer sniffAudio(List<int> bytes) {
  bool at(int offset, List<int> magic) {
    if (bytes.length < offset + magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[offset + i] != magic[i]) return false;
    }
    return true;
  }

  if (at(0, const [0x1A, 0x45, 0xDF, 0xA3])) return AudioContainer.webm;
  if (at(0, const [0x4F, 0x67, 0x67, 0x53])) return AudioContainer.ogg; // OggS
  if (at(4, const [0x66, 0x74, 0x79, 0x70])) return AudioContainer.mp4; // ftyp
  if (at(0, const [0x63, 0x61, 0x66, 0x66])) return AudioContainer.caf; // caff
  if (at(0, const [0x52, 0x49, 0x46, 0x46]) && at(8, const [0x57, 0x41, 0x56, 0x45])) return AudioContainer.wav;
  if (at(0, const [0x46, 0x4F, 0x52, 0x4D]) &&
      (at(8, const [0x41, 0x49, 0x46, 0x46]) || at(8, const [0x41, 0x49, 0x46, 0x43]))) {
    return AudioContainer.aiff; // FORM … AIFF / AIFC
  }
  if (at(0, const [0x66, 0x4C, 0x61, 0x43])) return AudioContainer.flac; // fLaC
  if (at(0, const [0x23, 0x21, 0x41, 0x4D, 0x52])) return AudioContainer.amr; // #!AMR
  if (at(0, const [0x49, 0x44, 0x33])) return AudioContainer.mp3; // ID3
  if (bytes.length >= 2 && bytes[0] == 0xFF) {
    // ADTS'da "layer" bitlari doim 0; MP3'da 0 bo'lmaydi.
    if ((bytes[1] & 0xF6) == 0xF0) return AudioContainer.aac;
    if ((bytes[1] & 0xE0) == 0xE0) return AudioContainer.mp3;
  }
  return AudioContainer.unknown;
}
