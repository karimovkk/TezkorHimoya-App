import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart' show ScanAdjust;
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';

/// Rasm piksellari: [channels] = 3 (RGB) yoki 4 (RGBA), satrma-satr, oraliqsiz.
/// Sof Dart (Flutter'siz) — fon isolate'da ham, testda ham ishlaydi.
final class ScanPixels {
  ScanPixels(this.width, this.height, this.channels, this.data)
    : assert(channels == 3 || channels == 4),
      assert(data.length >= width * height * channels);

  ScanPixels.blank(this.width, this.height, {this.channels = 3}) : data = Uint8List(width * height * channels);

  final int width;
  final int height;
  final int channels;
  final Uint8List data;
}

/// Birlik kvadratdan to'rtburchakka proyektiv akslantirish (gomografiya):
/// `x = (a·u + b·v + c) / (g·u + h·v + 1)`, `y = (d·u + e·v + f) / (…)`.
/// (0,0) — chap yuqori, (1,0) — o'ng yuqori, (1,1) — o'ng past, (0,1) — chap past.
final class ScanHomography {
  const ScanHomography(this.a, this.b, this.c, this.d, this.e, this.f, this.g, this.h);

  /// [q] — `[tlx, tly, trx, try, brx, bry, blx, bly]` (Heckbert, 1989).
  factory ScanHomography.fromQuad(List<double> q) {
    final x0 = q[0], y0 = q[1], x1 = q[2], y1 = q[3], x2 = q[4], y2 = q[5], x3 = q[6], y3 = q[7];
    final sx = x0 - x1 + x2 - x3;
    final sy = y0 - y1 + y2 - y3;
    if (sx.abs() < 1e-9 && sy.abs() < 1e-9) {
      // Parallelogramm — oddiy affin akslantirish.
      return ScanHomography(x1 - x0, x3 - x0, x0, y1 - y0, y3 - y0, y0, 0, 0);
    }
    final dx1 = x1 - x2, dx2 = x3 - x2, dy1 = y1 - y2, dy2 = y3 - y2;
    final det = dx1 * dy2 - dx2 * dy1;
    final g = det.abs() < 1e-12 ? 0.0 : (sx * dy2 - dx2 * sy) / det;
    final h = det.abs() < 1e-12 ? 0.0 : (dx1 * sy - sx * dy1) / det;
    return ScanHomography(x1 - x0 + g * x1, x3 - x0 + h * x3, x0, y1 - y0 + g * y1, y3 - y0 + h * y3, y0, g, h);
  }

  final double a, b, c, d, e, f, g, h;

  /// (u, v) → to'rtburchakdagi nuqta.
  (double, double) map(double u, double v) {
    final w = g * u + h * v + 1;
    return ((a * u + b * v + c) / w, (d * u + e * v + f) / w);
  }
}

/// Skan sahifasi bilan piksel amallari (CamScanner'dagidek tahrirlash,
/// 2026-11-24): perspektivani to'g'rilab kesish, kichraytirish, burish va
/// filtrlar ([ScanFilter]). Hammasi baytlar ustida, piksel uchun obyekt
/// yaratilmaydi; 2500 px varaq ham bir necha yuz millisekundda.
abstract final class ScanImageOps {
  /// Kesilgan sahifa o'lchami: qarama-qarshi tomonlarning kattasi (to'g'rilangan
  /// varaq nisbati), uzun tomoni ≤ [maxSide]. [quad] — manba piksellarida.
  static ({int width, int height}) warpSize(List<double> quad, {int maxSide = 2500}) {
    double dist(int i, int j) => math.sqrt(math.pow(quad[i] - quad[j], 2) + math.pow(quad[i + 1] - quad[j + 1], 2));
    final w = math.max(dist(0, 2), dist(6, 4));
    final h = math.max(dist(0, 6), dist(2, 4));
    final longest = math.max(w, h);
    final k = longest > maxSide ? maxSide / longest : 1.0;
    return (width: math.max(1, (w * k).round()), height: math.max(1, (h * k).round()));
  }

  /// [quad] (manba piksellarida, chap yuqori → o'ng yuqori → o'ng past → chap
  /// past) ichidagi joyni [outW]×[outH] varaqqa yoyadi: perspektiva to'g'rilanadi,
  /// ikki chiziqli (bilinear) o'qish; chetdan tashqarisi — chetdagi piksel.
  static ScanPixels warp(ScanPixels src, List<double> quad, int outW, int outH) {
    final hm = ScanHomography.fromQuad(quad);
    final ch = src.channels;
    final out = ScanPixels.blank(outW, outH, channels: ch);
    final s = src.data;
    final o = out.data;
    final stride = src.width * ch;
    final maxX = src.width - 1;
    final maxY = src.height - 1;
    final du = 1 / outW;
    final stepX = hm.a * du, stepY = hm.d * du, stepW = hm.g * du;
    var q = 0;
    for (var y = 0; y < outH; y++) {
      final v = (y + 0.5) / outH;
      final u0 = 0.5 * du;
      var nx = hm.a * u0 + hm.b * v + hm.c;
      var ny = hm.d * u0 + hm.e * v + hm.f;
      var nw = hm.g * u0 + hm.h * v + 1;
      for (var x = 0; x < outW; x++) {
        final inv = 1 / nw;
        var fx = nx * inv - 0.5;
        var fy = ny * inv - 0.5;
        if (fx < 0) {
          fx = 0;
        } else if (fx > maxX) {
          fx = maxX.toDouble();
        }
        if (fy < 0) {
          fy = 0;
        } else if (fy > maxY) {
          fy = maxY.toDouble();
        }
        final x0 = fx.toInt();
        final y0 = fy.toInt();
        final wx = ((fx - x0) * 256).toInt();
        final wy = ((fy - y0) * 256).toInt();
        final dx = x0 < maxX ? ch : 0;
        final dy = y0 < maxY ? stride : 0;
        final p = y0 * stride + x0 * ch;
        final ix = 256 - wx, iy = 256 - wy;
        final w00 = ix * iy, w01 = wx * iy, w10 = ix * wy, w11 = wx * wy;
        final p1 = p + dx, p2 = p + dy, p3 = p + dy + dx;
        o[q] = (s[p] * w00 + s[p1] * w01 + s[p2] * w10 + s[p3] * w11 + 32768) >> 16;
        o[q + 1] = (s[p + 1] * w00 + s[p1 + 1] * w01 + s[p2 + 1] * w10 + s[p3 + 1] * w11 + 32768) >> 16;
        o[q + 2] = (s[p + 2] * w00 + s[p1 + 2] * w01 + s[p2 + 2] * w10 + s[p3 + 2] * w11 + 32768) >> 16;
        if (ch == 4) o[q + 3] = 255;
        q += ch;
        nx += stepX;
        ny += stepY;
        nw += stepW;
      }
    }
    return out;
  }

  /// Uzun tomoni [maxSide] dan katta bo'lsa — maydon bo'yicha o'rtacha bilan
  /// kichraytiradi (eskiz va oldindan ko'rish uchun); aks holda [src] o'zi.
  static ScanPixels downscale(ScanPixels src, int maxSide) {
    final w = src.width, h = src.height, ch = src.channels;
    final longest = math.max(w, h);
    if (longest <= maxSide || maxSide <= 0) return src;
    final k = maxSide / longest;
    final ow = math.max(1, (w * k).round());
    final oh = math.max(1, (h * k).round());
    final out = ScanPixels.blank(ow, oh, channels: ch);
    final s = src.data;
    final o = out.data;
    // Har chiqish ustuni uchun manba oralig'i.
    final xs = Int32List(ow + 1);
    for (var i = 0; i <= ow; i++) {
      xs[i] = math.min(w, (i * w / ow).floor());
    }
    final acc = Int32List(ow * 3);
    for (var oy = 0; oy < oh; oy++) {
      final y0 = (oy * h / oh).floor();
      final y1 = math.max(y0 + 1, math.min(h, ((oy + 1) * h / oh).floor()));
      acc.fillRange(0, acc.length, 0);
      for (var y = y0; y < y1; y++) {
        final row = y * w * ch;
        for (var ox = 0; ox < ow; ox++) {
          final a = xs[ox];
          final b = math.max(a + 1, xs[ox + 1]);
          var r = 0, g = 0, bl = 0;
          for (var x = a; x < b; x++) {
            final i = row + x * ch;
            r += s[i];
            g += s[i + 1];
            bl += s[i + 2];
          }
          final j = ox * 3;
          acc[j] += r;
          acc[j + 1] += g;
          acc[j + 2] += bl;
        }
      }
      final rows = y1 - y0;
      for (var ox = 0; ox < ow; ox++) {
        final a = xs[ox];
        final n = (math.max(a + 1, xs[ox + 1]) - a) * rows;
        final j = ox * 3;
        final q = (oy * ow + ox) * ch;
        o[q] = acc[j] ~/ n;
        o[q + 1] = acc[j + 1] ~/ n;
        o[q + 2] = acc[j + 2] ~/ n;
        if (ch == 4) o[q + 3] = 255;
      }
    }
    return out;
  }

  /// Soat yo'nalishida [turns] chorak buradi (JPG sifatida ulashish uchun —
  /// PDF'da burish joylash matritsasi bilan, piksellarga tegilmaydi).
  static ScanPixels rotate(ScanPixels src, int turns) {
    final t = turns % 4;
    if (t == 0) return src;
    final w = src.width, h = src.height, ch = src.channels;
    final ow = t.isOdd ? h : w;
    final oh = t.isOdd ? w : h;
    final out = ScanPixels.blank(ow, oh, channels: ch);
    final s = src.data;
    final o = out.data;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final int nx, ny;
        switch (t) {
          case 1:
            nx = h - 1 - y;
            ny = x;
          case 2:
            nx = w - 1 - x;
            ny = h - 1 - y;
          default:
            nx = y;
            ny = w - 1 - x;
        }
        final i = (y * w + x) * ch;
        final j = (ny * ow + nx) * ch;
        for (var c = 0; c < ch; c++) {
          o[j + c] = s[i + c];
        }
      }
    }
    return out;
  }

  /// «Sozlash» (filtrdan keyin, 2026-11-24): avval tiniqlik (keskinlashtirish —
  /// yumshoq 3×3 xiralashtirilgandan farqi qo'shiladi), keyin yorqinlik va
  /// kontrast (har kanal uchun bitta jadval — ekrandagi rang matritsasi bilan
  /// bir xil). Joyida; [ScanAdjust.none] — hech narsa.
  static void adjust(ScanPixels p, ScanAdjust a) {
    if (p.width <= 0 || p.height <= 0 || a.isNone) return;
    if (a.detail > 0) _sharpen(p, a.detail.clamp(0.0, 1.0) * 1.6);
    if (a.hasTone) {
      final lut = Uint8List(256);
      for (var v = 0; v < 256; v++) {
        lut[v] = a.tone(v);
      }
      final d = p.data;
      final ch = p.channels;
      final n = p.width * p.height * ch;
      for (var i = 0; i < n; i += ch) {
        d[i] = lut[d[i]];
        d[i + 1] = lut[d[i + 1]];
        d[i + 2] = lut[d[i + 2]];
      }
    }
  }

  /// Keskinlashtirish: `x + k·(x − xira)`; xiralashtirish — [1 2 1]⊗[1 2 1]/16.
  /// Xotira: faqat uchta satr nusxasi (to'liq o'lchamli varaq ikki marta
  /// saqlanmaydi — iPhone 11 Pro).
  static void _sharpen(ScanPixels p, double amount) {
    final w = p.width, h = p.height, ch = p.channels;
    final stride = w * ch;
    final d = p.data;
    var prev = Uint8List.fromList(d.sublist(0, stride));
    var cur = Uint8List.fromList(d.sublist(0, stride));
    var next = Uint8List(stride);
    final k = (amount * 256).round();
    for (var y = 0; y < h; y++) {
      final ny = y + 1 < h ? y + 1 : y;
      next.setRange(0, stride, d, ny * stride);
      final row = y * stride;
      for (var x = 0; x < w; x++) {
        final m = x * ch;
        final l = x > 0 ? m - ch : m;
        final r = x < w - 1 ? m + ch : m;
        for (var c = 0; c < 3; c++) {
          final blur =
              prev[l + c] +
              2 * prev[m + c] +
              prev[r + c] +
              2 * (cur[l + c] + 2 * cur[m + c] + cur[r + c]) +
              next[l + c] +
              2 * next[m + c] +
              next[r + c];
          final v = cur[m + c] + (((cur[m + c] * 16 - blur) * k) >> 12);
          d[row + m + c] = v < 0 ? 0 : (v > 255 ? 255 : v);
        }
      }
      final t = prev;
      prev = cur;
      cur = next;
      next = t;
    }
  }

  /// [filter] ni joyida qo'llaydi ([ScanFilter.original] — hech narsa).
  static void apply(ScanPixels p, ScanFilter filter) {
    if (p.width <= 0 || p.height <= 0) return;
    switch (filter) {
      case ScanFilter.original:
        return;
      case ScanFilter.auto:
        _auto(p);
      case ScanFilter.bright:
        _bright(p);
      case ScanFilter.gray:
        _gray(p);
      case ScanFilter.bw:
        _bw(p);
    }
  }

  // ── Filtrlar ──

  static int _lum(int r, int g, int b) => (r * 77 + g * 150 + b * 29) >> 8;

  static void _saturate(ScanPixels p, int k256) {
    final d = p.data;
    final ch = p.channels;
    final n = p.width * p.height * ch;
    for (var i = 0; i < n; i += ch) {
      final r = d[i], g = d[i + 1], b = d[i + 2];
      final l = _lum(r, g, b);
      d[i] = _clamp(l + (((r - l) * k256) >> 8));
      d[i + 1] = _clamp(l + (((g - l) * k256) >> 8));
      d[i + 2] = _clamp(l + (((b - l) * k256) >> 8));
    }
  }

  static int _clamp(int v) => v < 0 ? 0 : (v > 255 ? 255 : v);

  /// «Avto» (yangi skanlarda standart): har joy o'z qog'ozi yorug'ligiga
  /// nisbatan — qog'oz oq va bir tekis (sarg'ishlik, soya va notekis yorug'lik
  /// ketadi), yozuv o'z rangida, kontrast yengil, ranglar +10 %. Allaqachon
  /// toza skan deyarli o'zgarmaydi.
  ///
  /// 2026-11-25 (egasi: "Asl bilan Avto ning umuman farqi sezilmayapti" — iPhone skaneri suratni o'zi ham
  /// biroz tozalaydi): CamScanner'dagi "Magic" kabi kuchliroq — qog'oz to'liq oq (0,86 dan ochi), yozuv to'q
  /// va qalin (0,16 dan to'qi qora, gamma 1,6 — harf chetlari to'q), ranglar +35 %.
  static void _auto(ScanPixels p) {
    _normalize(p, _paper(p, luminance: false), _curve(0.16, 0.86, 1.6), gray: false);
    _saturate(p, 346);
  }

  /// «Kulrang»: yorug'lik o'z joyidagi qog'ozga nisbatan (soya ketadi), yumshoq kontrast.
  static void _gray(ScanPixels p) => _normalize(p, _paper(p, luminance: true), _curve(0.05, 0.95, 1.15), gray: true);

  /// `n·512` (0…1023; n — qog'ozga nisbat) → 0…255: [black] dan to'qi qora,
  /// [white] dan ochi oq, oralig'i [gamma] bilan (> 1 — yozuv to'qroq).
  static Uint8List _curve(double black, double white, double gamma) {
    final lut = Uint8List(1024);
    for (var i = 0; i < 1024; i++) {
      final x = (i / 512 - black) / (white - black);
      final c = x <= 0 ? 0.0 : (x >= 1 ? 1.0 : x);
      lut[i] = (math.pow(c, gamma) * 255).round();
    }
    return lut;
  }

  /// «Yorqin» (sehrli rang): har joy o'z qog'ozi yorug'ligiga bo'linadi —
  /// qog'oz bir tekis oq, soya va notekis yorug'lik ketadi; yozuv to'qroq,
  /// ranglar +60 % (muhr va ko'k siyoh yorqin). Qog'ozdan ancha to'q joylar
  /// (surat) "oqartirilmaydi".
  static void _bright(ScanPixels p) {
    _normalize(p, _paper(p, luminance: false), _curve(0.14, 0.9, 1.4), gray: false);
    _saturate(p, 410);
  }

  /// «Oq-qora»: yorug'lik o'z joyidagi qog'ozga nisbatan (moslashuvchan
  /// chegara) — 0,78 dan to'qi qora, och joy oq; chegarada yumshoq o'tish
  /// (harflar chetlari arra bo'lmasin).
  static void _bw(ScanPixels p) {
    final lut = Uint8List(1024);
    for (var i = 0; i < 1024; i++) {
      final x = (i / 512 - 0.71) / 0.14;
      final c = x <= 0 ? 0.0 : (x >= 1 ? 1.0 : x);
      lut[i] = (c * c * (3 - 2 * c) * 255).round();
    }
    _normalize(p, _paper(p, luminance: true), lut, gray: true);
  }

  /// Har piksel (kanal) qiymatini qog'oz yorug'ligiga bo'lib, `n·512` (0…1023)
  /// ni [lut] orqali yangi qiymatga aylantiradi. [gray] — yorug'lik bo'yicha,
  /// natija uchala kanalga.
  static void _normalize(ScanPixels p, _Paper paper, Uint8List lut, {required bool gray}) {
    final w = p.width, h = p.height, ch = p.channels;
    final d = p.data;
    final pc = paper.channels;
    final gw = paper.gw, gh = paper.gh;
    final block = paper.block;
    // Ustunlar: qaysi ikki katak orasida va ulushi (0…256).
    final cx0 = Int32List(w), cx1 = Int32List(w), ctx = Int32List(w);
    for (var x = 0; x < w; x++) {
      final f = (x + 0.5) / block - 0.5;
      var i0 = f.floor();
      var t = f - i0;
      if (i0 < 0) {
        i0 = 0;
        t = 0;
      }
      if (i0 >= gw - 1) {
        i0 = gw - 1;
        t = 0;
      }
      cx0[x] = i0;
      cx1[x] = math.min(i0 + 1, gw - 1);
      ctx[x] = (t * 256).round();
    }
    // Qatordagi kataklarning teskari qiymati: (512 << 16) / qog'oz.
    final rec = Float64List(gw * pc);
    final cells = paper.recip;
    for (var y = 0; y < h; y++) {
      final f = (y + 0.5) / block - 0.5;
      var j0 = f.floor();
      var t = f - j0;
      if (j0 < 0) {
        j0 = 0;
        t = 0;
      }
      if (j0 >= gh - 1) {
        j0 = gh - 1;
        t = 0;
      }
      final j1 = math.min(j0 + 1, gh - 1);
      final a = j0 * gw * pc, b = j1 * gw * pc;
      for (var k = 0; k < gw * pc; k++) {
        rec[k] = cells[a + k] + (cells[b + k] - cells[a + k]) * t;
      }
      var i = y * w * ch;
      for (var x = 0; x < w; x++, i += ch) {
        final k0 = cx0[x] * pc, k1 = cx1[x] * pc;
        final tx = ctx[x] / 256;
        if (gray) {
          final r = rec[k0] + (rec[k1] - rec[k0]) * tx;
          var idx = (_lum(d[i], d[i + 1], d[i + 2]) * r).toInt() >> 16;
          if (idx > 1023) idx = 1023;
          final v = lut[idx];
          d[i] = v;
          d[i + 1] = v;
          d[i + 2] = v;
        } else {
          for (var c = 0; c < 3; c++) {
            final r = rec[k0 + c] + (rec[k1 + c] - rec[k0 + c]) * tx;
            var idx = (d[i + c] * r).toInt() >> 16;
            if (idx > 1023) idx = 1023;
            d[i + c] = lut[idx];
          }
        }
      }
    }
  }

  /// Qog'oz yorug'ligi to'ri: har katakda 90-foiz qiymat (yozuv hisobga
  /// olinmaydi), 3×3 qo'shnilar bilan kengaytirilgan va silliqlangan; umumiy
  /// qog'ozning yarmidan past emas (to'q surat va muhr oqarmasin, soya esa —
  /// qog'ozdan 2 baravargacha to'q — ketadi).
  static _Paper _paper(ScanPixels p, {required bool luminance}) {
    final w = p.width, h = p.height, ch = p.channels;
    final d = p.data;
    final block = math.max(8, (math.max(w, h) / 56).ceil());
    final gw = (w + block - 1) ~/ block;
    final gh = (h + block - 1) ~/ block;
    final pc = luminance ? 1 : 3;
    final v = Float64List(gw * gh * pc);
    final hist = Int32List(64 * pc);
    final step = block >= 24 ? 2 : 1;
    for (var gy = 0; gy < gh; gy++) {
      final y1 = math.min(h, (gy + 1) * block);
      for (var gx = 0; gx < gw; gx++) {
        hist.fillRange(0, hist.length, 0);
        final x1 = math.min(w, (gx + 1) * block);
        var n = 0;
        for (var y = gy * block; y < y1; y += step) {
          var i = (y * w + gx * block) * ch;
          for (var x = gx * block; x < x1; x += step, i += ch * step) {
            if (luminance) {
              hist[_lum(d[i], d[i + 1], d[i + 2]) >> 2]++;
            } else {
              hist[d[i] >> 2]++;
              hist[64 + (d[i + 1] >> 2)]++;
              hist[128 + (d[i + 2] >> 2)]++;
            }
            n++;
          }
        }
        final target = math.max(1, (n * 0.9).ceil());
        for (var c = 0; c < pc; c++) {
          var cum = 0;
          var bin = 63;
          for (var k = 0; k < 64; k++) {
            cum += hist[c * 64 + k];
            if (cum >= target) {
              bin = k;
              break;
            }
          }
          v[(gy * gw + gx) * pc + c] = bin * 4 + 2;
        }
      }
    }
    // Kengaytirish (3×3 eng kattasi), keyin silliqlash (3×3 o'rtachasi).
    final grown = Float64List(v.length);
    final smooth = Float64List(v.length);
    for (var pass = 0; pass < 2; pass++) {
      final from = pass == 0 ? v : grown;
      final to = pass == 0 ? grown : smooth;
      for (var gy = 0; gy < gh; gy++) {
        for (var gx = 0; gx < gw; gx++) {
          for (var c = 0; c < pc; c++) {
            var best = 0.0;
            var sum = 0.0;
            var cnt = 0;
            for (var oy = -1; oy <= 1; oy++) {
              final yy = gy + oy;
              if (yy < 0 || yy >= gh) continue;
              for (var ox = -1; ox <= 1; ox++) {
                final xx = gx + ox;
                if (xx < 0 || xx >= gw) continue;
                final s = from[(yy * gw + xx) * pc + c];
                if (s > best) best = s;
                sum += s;
                cnt++;
              }
            }
            to[(gy * gw + gx) * pc + c] = pass == 0 ? best : sum / cnt;
          }
        }
      }
    }
    // Umumiy qog'oz (kataklar 95-foizi) va pastki chegara.
    final recip = Float64List(v.length);
    for (var c = 0; c < pc; c++) {
      final vals = <double>[for (var k = c; k < smooth.length; k += pc) smooth[k]]..sort();
      final top = vals[math.min(vals.length - 1, (vals.length * 0.95).floor())];
      final floor = math.max(24.0, top * 0.5);
      for (var k = c; k < smooth.length; k += pc) {
        recip[k] = (512 << 16) / math.max(floor, smooth[k]);
      }
    }
    return _Paper(gw, gh, block, pc, recip);
  }
}

/// Qog'oz yorug'ligi to'ri: kataklar teskari qiymati `(512 << 16) / qog'oz`.
final class _Paper {
  _Paper(this.gw, this.gh, this.block, this.channels, this.recip);

  final int gw;
  final int gh;
  final int block;
  final int channels;
  final Float64List recip;
}
