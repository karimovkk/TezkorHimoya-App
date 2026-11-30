// Fayl turini aniqlash (2026-11-20, foydalanuvchi: "hujjat to'liq original
// formatda, boshqa hujjat qilib ochilsin"): PDF va Word (DOCX) ilova ichidagi
// hujjat ko'ruvchisida ochiladi, qolganlari — avvalgidek tizim ilovasida.

/// Ko'ruvchi ocha oladigan fayl turi.
enum DocFileKind {
  /// PDF — varaqlarni tizimning o'zi rasm qilib chizadi (iOS PDFKit, Android PdfRenderer).
  pdf,

  /// Word (DOCX) — matn, jadvallar va formatlash bloklarga o'qiladi.
  docx,

  /// Boshqasi (rasm, audio, eski `.doc`, Excel …) — ko'ruvchida emas.
  other;

  bool get viewable => this != DocFileKind.other;

  /// Turini aniqlaydi. Fayl boshidagi belgi ustun turadi: `%PDF-` (birinchi
  /// 1024 baytda) — PDF; ZIP ichida `word/document…` — DOCX. Belgi
  /// tanilmasa — MIME turi yoki kengaytma (`.pdf`, `.docx`/`.docm`/`.dotx`/`.dotm`).
  /// Kengaytmasi `.docx`, lekin ichi boshqa (eski `.doc` yoki parol bilan
  /// shifrlangan OLE fayl, buzilgan ZIP) — baribir DOCX: ko'ruvchi xato holatini
  /// va "Ulashish"ni ko'rsatadi. Eski `.doc` (`.docx` deb atalmagan) — [other].
  static DocFileKind of(List<int> bytes, {String fileName = '', String? contentType}) {
    final declared = _declared(fileName, contentType);
    if (_hasPdfHeader(bytes)) return DocFileKind.pdf;
    if (_startsWith(bytes, _zip)) {
      if (_containsAscii(bytes, 'word/document')) return DocFileKind.docx;
      return declared == DocFileKind.docx ? DocFileKind.docx : DocFileKind.other;
    }
    if (_startsWith(bytes, _ole)) return declared == DocFileKind.docx ? DocFileKind.docx : DocFileKind.other;
    return declared;
  }

  /// MIME turi va kengaytma bo'yicha.
  static DocFileKind _declared(String fileName, String? contentType) {
    final mime = (contentType ?? '').split(';').first.trim().toLowerCase();
    if (mime == 'application/pdf' || mime == 'application/x-pdf') return DocFileKind.pdf;
    if (mime == 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' ||
        mime == 'application/vnd.openxmlformats-officedocument.wordprocessingml.template' ||
        mime == 'application/vnd.ms-word.document.macroenabled.12' ||
        mime == 'application/vnd.ms-word.template.macroenabled.12') {
      return DocFileKind.docx;
    }
    final name = fileName.trim().toLowerCase();
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1);
    return switch (ext) {
      'pdf' => DocFileKind.pdf,
      'docx' || 'docm' || 'dotx' || 'dotm' => DocFileKind.docx,
      _ => DocFileKind.other,
    };
  }

  static const _zip = [0x50, 0x4B, 0x03, 0x04];
  static const _ole = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
  static const _pdf = [0x25, 0x50, 0x44, 0x46, 0x2D];

  static bool _startsWith(List<int> bytes, List<int> magic) {
    if (bytes.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
  }

  /// `%PDF-` — PDF qoidasiga ko'ra birinchi 1024 bayt ichida (oldida boshqa bayt bo'lishi mumkin).
  static bool _hasPdfHeader(List<int> bytes) =>
      _indexOf(bytes, _pdf, 0, bytes.length < 1024 ? bytes.length : 1024) >= 0;

  /// ZIP fayl nomlari ochiq yoziladi: mahalliy sarlavhalar boshida, umumiy
  /// katalog — oxirida. Ikkala chet (64 KB dan) qidiriladi — butun fayl emas.
  static bool _containsAscii(List<int> bytes, String text) {
    final needle = text.codeUnits;
    const window = 64 * 1024;
    if (bytes.length <= 2 * window) return _indexOf(bytes, needle, 0, bytes.length) >= 0;
    return _indexOf(bytes, needle, 0, window) >= 0 || _indexOf(bytes, needle, bytes.length - window, bytes.length) >= 0;
  }

  static int _indexOf(List<int> bytes, List<int> needle, int from, int to) {
    final last = to - needle.length;
    outer:
    for (var i = from; i <= last; i++) {
      for (var j = 0; j < needle.length; j++) {
        if (bytes[i + j] != needle[j]) continue outer;
      }
      return i;
    }
    return -1;
  }
}
