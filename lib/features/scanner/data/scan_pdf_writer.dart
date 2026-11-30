import 'dart:convert' show latin1;
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/features/scanner/data/jpeg_info.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_options.dart';
import 'package:tezkor_himoya_app/features/scanner/pdf_tools/data/pdf_crypto.dart';

/// PDF'ning bitta sahifasi: tik JPEG ([path]) va soat yo'nalishidagi chorak
/// burilishlar ([turns], 0…3).
class ScanPdfPage {
  const ScanPdfPage({required this.path, this.turns = 0});

  final String path;
  final int turns;
}

/// Sahifani PDF'ga yozib bo'lmadi: [page] — sahifa tartib raqami (0 dan;
/// fayl o'qilmadi yoki JPEG emas), -1 — natija fayliga yozib bo'lmadi.
class ScanPdfException implements Exception {
  const ScanPdfException(this.page);

  final int page;

  @override
  String toString() => 'ScanPdfException($page)';
}

/// Varaqdagi joylashuv (pt, PDF koordinatalari — chap pastdan): varaq o'lchami
/// va rasm qutisi.
typedef ScanPdfLayout = ({double pageWidth, double pageHeight, double x, double y, double width, double height});

/// Skanerlangan sahifalardan PDF (2026-11-21, "Hujjatni skanerlash"; 2026-11-24 — sozlamalar):
///
/// - varaq ([ScanPdfOptions.pageSize]): A4 yoki Letter — rasm yotiq bo'lsa,
///   varaq ham yotiq; rasm nisbati saqlanib, varaqqa sig'diriladi va o'rtaga
///   qo'yiladi; «Avto» — varaq rasmning o'z nisbatida (uzun tomoni A4 niki);
///   hoshiya ([ScanPdfOptions.marginPt]) har uchalasida;
/// - sifat ([ScanPdfOptions.quality]): «Yuqori» — JPEG qayta siqilmaydi,
///   PDF'ga o'zi joylanadi (`/DCTDecode`), fayl hajmi ≈ sahifalar hajmi
///   ([estimateBytes]); «O'rta» / «Kichik» — kichraytirib qayta siqiladi
///   ([recompress]; kichraymasa — asli qoladi);
/// - sahifa raqamlari: har varaq pastida o'rtada "1 / N" (PDF'ning o'z
///   Helvetica shrifti — shrift faylini joylash shart emas; raqam uchun pastda
///   joy qoldiriladi, rasm uning ustida);
/// - parol: standart PDF shifrlash — AES-128 (`/V 4 /R 4`, AESV2),
///   ochish paroli va tasodifiy egasi paroli ([PdfStandardSecurity]); parol
///   faylga yozilmaydi;
/// - burish rasmni o'zgartirmaydi — varaqdagi joylash matritsasi bilan;
///   EXIF yo'nalishi ham hisobga olinadi (skaner tik yozadi, lekin har ehtimolga);
/// - fayl avval `<yo'l>.part` ga yoziladi, oxirida nomi almashtiriladi (yarim
///   yozilgan PDF qolmaydi); sahifalar bittadan o'qiladi (xotirada bitta JPEG).
///
/// Standart sozlamalar bilan natija 2026-11-21 dagi bilan bayt-baayt bir xil.
/// Nomi (`/Title`) UTF-16 bilan — kirill va yangi lotin harflari to'g'ri
/// chiqadi. Tarmoqqa hech narsa ketmaydi.
abstract final class ScanPdfWriter {
  /// A4 (pt): qisqa va uzun tomoni.
  static const a4Short = 595.28;
  static const a4Long = 841.89;

  /// Sahifa raqami uchun pastdagi joy (pt), shrift o'lchami va tayanch chizig'i.
  static const numberBand = 24.0;
  static const numberSize = 10.0;
  static const numberBaseline = 8.0;

  /// Hoshiya chegarasi (pt).
  static const maxMargin = 72.0;

  /// Fon isolate'da yozadi (asosiy oqim qotmaydi); natija — PDF hajmi (bayt).
  static Future<int> writeInBackground({
    required List<ScanPdfPage> pages,
    required String outPath,
    String title = '',
    DateTime? created,
    ScanPdfOptions options = const ScanPdfOptions(),
  }) {
    final when = created ?? DateTime.now();
    final list = List<ScanPdfPage>.of(pages);
    return Isolate.run(() => write(pages: list, outPath: outPath, title: title, created: when, options: options));
  }

  /// PDF hajmini oldindan baholash: JPEG'lar o'zi + har sahifa obyektlari.
  static int estimateBytes(Iterable<int> jpegBytes) {
    var total = 720;
    for (final b in jpegBytes) {
      total += b + 560;
    }
    return total;
  }

  /// Sinxron yozuvchi (isolate ichida). Sahifa o'qilmasa — [ScanPdfException].
  /// [random] — faqat testlar uchun (shifrlashdagi tasodifiy baytlar).
  static int write({
    required List<ScanPdfPage> pages,
    required String outPath,
    String title = '',
    required DateTime created,
    ScanPdfOptions options = const ScanPdfOptions(),
    @visibleForTesting math.Random? random,
  }) {
    if (pages.isEmpty) throw ArgumentError.value(pages, 'pages', 'empty');
    final n = pages.length;
    final numbers = options.pageNumbers;
    final fontObj = 4 + 3 * n;
    final encryptObj = 4 + 3 * n + (numbers ? 1 : 0);
    final rnd = options.encrypted ? (random ?? math.Random.secure()) : null;
    final fileId = rnd == null ? null : Uint8List.fromList(List.generate(16, (_) => rnd.nextInt(256)));
    final sec = rnd == null || fileId == null
        ? null
        : PdfStandardSecurity.create(userPassword: options.password, id: fileId, random: rnd);
    List<int> iv() => List.generate(16, (_) => rnd!.nextInt(256));

    final part = File('$outPath.part');
    final RandomAccessFile raf;
    try {
      raf = part.openSync(mode: FileMode.write);
    } on FileSystemException {
      throw const ScanPdfException(-1);
    }
    var offset = 0;
    final offsets = <int>[];
    void put(List<int> data) {
      raf.writeFromSync(data);
      offset += data.length;
    }

    void text(String s) => put(latin1.encode(s));
    void begin(int obj) {
      while (offsets.length < obj) {
        offsets.add(0);
      }
      offsets[obj - 1] = offset;
      text('$obj 0 obj\n');
    }

    // Shifrlangan satr: `<hex>` (ochiq — chaqiruvchi o'zi yozadi).
    String secret(int obj, List<int> plain) => '<${_hex(sec!.encrypt(obj, 0, plain, iv: iv()))}>';

    // Oqim: lug'at (uzunligi bilan) va ma'lumot (shifrlangan bo'lsa — shifrlangani).
    void stream(int obj, String dict, List<int> data) {
      final body = sec == null ? data : sec.encrypt(obj, 0, data, iv: iv());
      text('<< $dict/Length ${body.length} >>\nstream\n');
      put(body);
      text('\nendstream\nendobj\n');
    }

    int pageObj(int i) => 4 + 3 * i;
    try {
      // Sarlavha va "ikkilik fayl" belgisi (to'rtta 128 dan katta bayt). AESV2 — PDF 1.6.
      put([...(sec == null ? '%PDF-1.4\n' : '%PDF-1.6\n').codeUnits, 0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
      begin(1);
      text('<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');
      begin(2);
      final kids = [for (var i = 0; i < n; i++) '${pageObj(i)} 0 R'].join(' ');
      text('<< /Type /Pages /Count $n /Kids [$kids] >>\nendobj\n');
      begin(3);
      final name = title.trim();
      if (sec == null) {
        final t = name.isEmpty ? '' : ' /Title ${_utf16(name)}';
        text('<< /Producer (Tezkor Himoya) /Creator (Tezkor Himoya) /CreationDate (${_date(created)})$t >>\nendobj\n');
      } else {
        final producer = secret(3, latin1.encode('Tezkor Himoya'));
        final creator = secret(3, latin1.encode('Tezkor Himoya'));
        final date = secret(3, latin1.encode(_date(created)));
        final t = name.isEmpty ? '' : ' /Title ${secret(3, _utf16Bytes(name))}';
        text('<< /Producer $producer /Creator $creator /CreationDate $date$t >>\nendobj\n');
      }
      for (var i = 0; i < n; i++) {
        Uint8List bytes;
        try {
          bytes = File(pages[i].path).readAsBytesSync();
        } on FileSystemException {
          throw ScanPdfException(i);
        }
        var info = JpegInfo.parse(bytes);
        if (info == null) throw ScanPdfException(i);
        if (options.quality != ScanQuality.high) {
          // Qayta siqilgan rasmda EXIF yo'q — yo'nalishi piksellarga "pishirilgan".
          final smaller = recompress(bytes, options.quality);
          final smallerInfo = smaller == null ? null : JpegInfo.parse(smaller);
          if (smaller != null && smallerInfo != null) {
            bytes = smaller;
            info = smallerInfo;
          }
        }
        final turns = ((pages[i].turns % 4) + info.exifTurns) % 4;
        final sideways = turns.isOdd;
        final dw = (sideways ? info.height : info.width).toDouble();
        final dh = (sideways ? info.width : info.height).toDouble();
        final box = layout(dw, dh, options);
        final m = placement(turns, box.width, box.height, box.x, box.y);
        var content = 'q\n${m.map(_num).join(' ')} cm\n/Im0 Do\nQ';
        if (numbers) content += _numberOps(i + 1, n, box, options);
        final obj = pageObj(i);
        begin(obj);
        final font = numbers ? ' /Font << /F1 $fontObj 0 R >>' : '';
        final procSet = numbers ? '/PDF /Text /ImageB /ImageC' : '/PDF /ImageB /ImageC';
        text(
          '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${_num(box.pageWidth)} ${_num(box.pageHeight)}] '
          '/Resources << /XObject << /Im0 ${obj + 1} 0 R >>$font /ProcSet [$procSet] >> '
          '/Contents ${obj + 2} 0 R >>\nendobj\n',
        );
        begin(obj + 1);
        final space = switch (info.components) {
          1 => '/DeviceGray',
          4 => '/DeviceCMYK',
          _ => '/DeviceRGB',
        };
        final decode = info.components == 4 && info.adobe ? ' /Decode [1 0 1 0 1 0 1 0]' : '';
        stream(
          obj + 1,
          '/Type /XObject /Subtype /Image /Width ${info.width} /Height ${info.height} '
          '/ColorSpace $space /BitsPerComponent 8$decode /Filter /DCTDecode ',
          bytes,
        );
        begin(obj + 2);
        stream(obj + 2, '', latin1.encode(content));
      }
      if (numbers) {
        begin(fontObj);
        text('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>\nendobj\n');
      }
      if (sec != null) {
        begin(encryptObj);
        text(
          '<< /Filter /Standard /V 4 /R 4 /Length 128 '
          '/CF << /StdCF << /Type /CryptFilter /CFM /AESV2 /AuthEvent /DocOpen /Length 16 >> >> '
          '/StmF /StdCF /StrF /StdCF /O <${_hex(sec.o)}> /U <${_hex(sec.u)}> /P ${sec.p} /EncryptMetadata true >>\n'
          'endobj\n',
        );
      }
      final xref = offset;
      final size = offsets.length + 1;
      final table = StringBuffer('xref\n0 $size\n0000000000 65535 f \n');
      for (final o in offsets) {
        table.write('${o.toString().padLeft(10, '0')} 00000 n \n');
      }
      final lock = sec == null ? '' : ' /Encrypt $encryptObj 0 R /ID [<${_hex(fileId!)}> <${_hex(fileId)}>]';
      table.write('trailer\n<< /Size $size /Root 1 0 R /Info 3 0 R$lock >>\nstartxref\n$xref\n%%EOF\n');
      text(table.toString());
      raf.flushSync();
      raf.closeSync();
    } catch (e) {
      try {
        raf.closeSync();
      } catch (_) {}
      try {
        part.deleteSync();
      } catch (_) {}
      if (e is ScanPdfException) rethrow;
      throw const ScanPdfException(-1);
    }
    try {
      part.renameSync(outPath);
      return File(outPath).lengthSync();
    } on FileSystemException {
      try {
        part.deleteSync();
      } catch (_) {}
      throw const ScanPdfException(-1);
    }
  }

  /// Varaq va rasm qutisi: [dw]×[dh] — rasmning ko'rinadigan o'lchami (burilishdan keyin).
  static ScanPdfLayout layout(double dw, double dh, ScanPdfOptions o) {
    final m = o.marginPt.isFinite ? o.marginPt.clamp(0.0, maxMargin) : 0.0;
    final band = o.pageNumbers ? numberBand : 0.0;
    final landscape = dw > dh;
    if (o.pageSize == ScanPageSize.auto) {
      // Varaq rasmning o'zi: uzun tomoni A4 niki, hoshiya va raqam joyi bilan.
      if (dw >= dh) {
        final bw = a4Long - 2 * m;
        final bh = bw * dh / dw;
        return (pageWidth: a4Long, pageHeight: bh + 2 * m + band, x: m, y: m + band, width: bw, height: bh);
      }
      final bh = a4Long - 2 * m - band;
      final bw = bh * dw / dh;
      return (pageWidth: bw + 2 * m, pageHeight: a4Long, x: m, y: m + band, width: bw, height: bh);
    }
    final (short, long) = o.pageSize.sidesPt;
    final pw = landscape ? long : short;
    final ph = landscape ? short : long;
    final aw = pw - 2 * m;
    final ah = ph - 2 * m - band;
    final s = math.min(aw / dw, ah / dh);
    final bw = dw * s;
    final bh = dh * s;
    return (pageWidth: pw, pageHeight: ph, x: m + (aw - bw) / 2, y: m + band + (ah - bh) / 2, width: bw, height: bh);
  }

  /// Rasmni (birlik kvadrat) varaqdagi [bw]×[bh] qutiga ([ox], [oy] — chap pastki
  /// burchagi) [turns] chorak burab joylaydigan matritsa `[a b c d e f]`.
  /// PDF'da rasmning chap yuqori burchagi — (0, 1), o'ng pastkisi — (1, 0).
  static List<double> placement(int turns, double bw, double bh, double ox, double oy) => switch (turns % 4) {
    1 => [0, -bh, bw, 0, ox, oy + bh],
    2 => [-bw, 0, 0, -bh, ox + bw, oy + bh],
    3 => [0, bh, -bw, 0, ox + bw, oy],
    _ => [bw, 0, 0, bh, ox, oy],
  };

  /// "3 / 12" — varaq pastida o'rtada, kulrang Helvetica.
  static String _numberOps(int page, int total, ScanPdfLayout box, ScanPdfOptions o) {
    final label = '$page / $total';
    final m = o.marginPt.isFinite ? o.marginPt.clamp(0.0, maxMargin) : 0.0;
    final width = helveticaWidth(label) * numberSize / 1000;
    final x = (box.pageWidth - width) / 2;
    return '\nq\nBT\n/F1 ${_num(numberSize)} Tf\n0.4 g\n${_num(x)} ${_num(m + numberBaseline)} Td\n($label) Tj\nET\nQ';
  }

  /// Helvetica (WinAnsi) kengligi, 1000 birlikda: raqamlar 556, bo'shliq va "/" 278.
  static int helveticaWidth(String s) {
    var w = 0;
    for (final c in s.codeUnits) {
      w += c >= 0x30 && c <= 0x39 ? 556 : 278;
    }
    return w;
  }

  /// «O'rta» / «Kichik» sifat: uzun tomoni [ScanQuality.maxSide] gacha
  /// kichraytirib, [ScanQuality.jpegQuality] bilan qayta siqadi (EXIF yo'nalishi
  /// piksellarga "pishiriladi"). Kichraymasa, o'qib bo'lmasa yoki «Yuqori» — null
  /// (asli qoladi). Xotirada bitta varaq.
  static Uint8List? recompress(Uint8List jpeg, ScanQuality quality) {
    if (quality == ScanQuality.high) return null;
    final px = _pixels(jpeg);
    if (px == null) return null;
    final out = _encode(ScanImageOps.downscale(px, quality.maxSide), quality.jpegQuality);
    return out.length < jpeg.length ? out : null;
  }

  /// Bitta varaq uchun «O'rta» va «Kichik» sifatdagi hajmlar (bir marta o'qib):
  /// hajmni oldindan baholash uchun. Kichraymasa — asli hajmi; o'qib bo'lmasa — null.
  static Map<ScanQuality, int>? recompressedSizes(Uint8List jpeg) {
    final px = _pixels(jpeg);
    if (px == null) return null;
    final out = <ScanQuality, int>{ScanQuality.high: jpeg.length};
    for (final q in const [ScanQuality.medium, ScanQuality.small]) {
      out[q] = math.min(jpeg.length, _encode(ScanImageOps.downscale(px, q.maxSide), q.jpegQuality).length);
    }
    return out;
  }

  static ScanPixels? _pixels(Uint8List jpeg) {
    img.Image? d;
    try {
      d = img.decodeJpg(jpeg);
    } catch (_) {
      d = null;
    }
    if (d == null || d.width <= 0 || d.height <= 0) return null;
    if (d.exif.imageIfd.hasOrientation && d.exif.imageIfd.orientation != 1) d = img.bakeOrientation(d);
    if (d.numChannels != 3) d = d.convert(numChannels: 3);
    return ScanPixels(d.width, d.height, 3, d.getBytes(order: img.ChannelOrder.rgb));
  }

  static Uint8List _encode(ScanPixels px, int quality) => img.encodeJpg(
    img.Image.fromBytes(
      width: px.width,
      height: px.height,
      bytes: px.data.buffer,
      bytesOffset: px.data.offsetInBytes,
      numChannels: 3,
    ),
    quality: quality.clamp(1, 100),
    chroma: img.JpegChroma.yuv420,
  );

  /// PDF soni: butun bo'lsa — butun, aks holda 3 xonagacha (`-0` yo'q).
  static String _num(double v) {
    if (v.abs() < 0.0005) return '0';
    final r = (v * 1000).round() / 1000;
    if (r == r.roundToDouble()) return r.toInt().toString();
    return r.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
  }

  static String _hex(List<int> bytes) {
    final b = StringBuffer();
    for (final v in bytes) {
      b.write(v.toRadixString(16).toUpperCase().padLeft(2, '0'));
    }
    return b.toString();
  }

  /// `<FEFF…>` — UTF-16BE matn (har qanday harf).
  static String _utf16(String s) {
    final b = StringBuffer('<FEFF');
    for (final u in s.codeUnits) {
      b.write(u.toRadixString(16).toUpperCase().padLeft(4, '0'));
    }
    b.write('>');
    return b.toString();
  }

  /// UTF-16BE baytlari (BOM bilan) — shifrlanadigan nom uchun.
  static List<int> _utf16Bytes(String s) => [
    0xFE,
    0xFF,
    for (final u in s.codeUnits) ...[u >> 8, u & 0xFF],
  ];

  /// `D:20261121173000+05'00'` (mahalliy vaqt va uning farqi).
  static String _date(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final o = d.timeZoneOffset;
    final sign = o.isNegative ? '-' : '+';
    final mins = o.inMinutes.abs();
    return 'D:${d.year.toString().padLeft(4, '0')}${two(d.month)}${two(d.day)}${two(d.hour)}${two(d.minute)}'
        "${two(d.second)}$sign${two(mins ~/ 60)}'${two(mins % 60)}'";
  }
}
