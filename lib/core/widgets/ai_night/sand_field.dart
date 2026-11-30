import 'dart:math' as math;
import 'dart:typed_data';

/// AI sahifasidagi "qum" halqasining sof matematik yadrosi (2026-11-18,
/// foydalanuvchi: "juda silliq, mayda-mayda qum zarralari; bosganda sochilib
/// ketsin, keyin yana yig'ilsin — wow effekt"). Flutter'ga bog'liq emas: vaqt
/// `t` (soniya) bo'yicha har zarraning joyi, tezligi, rangi va chizish
/// ma'lumoti (`drawRawAtlas` uchun) shu yerda hisoblanadi — uzluksizlik
/// testlanadi, tezligi AOT'da o'lchanadi.
///
/// - **Halqa:** [defaultCount] ta mayda zarra (0,35–1,3 pt; kamroq bo'lsa —
///   [sizeGain], [alphaGain]): zich tasma
///   (chetlari yumshoq) va siyrak, xira chang. Har zarra o'z joyida aylanadi —
///   ichkarisi tezroq (tirik girdob); yengil "nafas", miltillash va halqa
///   bo'ylab yuradigan oq "toj".
/// - **Kirish** ([assemble]): zarralar ko'rinib turgan ekran bo'ylab paydo
///   bo'ladi (~0,2 s) va spiral yo'l bilan (qutb koordinatalarida, so'nib
///   boruvchi girdob) halqaga oqib keladi; [assembleSeconds] da tugaydi.
/// - **Bosish** ([burst]): bosilgan nuqtadan zarba to'lqini tarqaladi, har zarra
///   to'lqin yetganda turtki oladi — bosilgan nuqtadan va markazdan tashqariga,
///   ustiga silliq "shamol" maydoni (qo'shni zarralar birga uchadi, halqa ichi
///   ham to'ladi); ishqalanish bilan silliq sekinlashadi (yopiq formula),
///   girdob bo'ylab suzadi; so'ng bosilgan joydan boshlab navbat bilan halqaga —
///   aylanib turgan joyiga — bitta girdob bo'lib qaytadi.
/// - Har yangi hodisa zarralarning AYNI paytdagi joyi, tezligi va ko'rinishidan
///   (o'lchami, yorqinligi, "toj", chaqnash) boshlanadi — sakrash yo'q. Hamma
///   vaqtlar shu sinfning soatida (soniya).
///
/// Kadr ichida obyekt yaratilmaydi: hamma narsa tayyor typed massivlarda,
/// sinus/kosinus — jadvaldan, ranglar — oldindan tayyorlangan ARGB sonlar.
class SandField {
  SandField({this.count = defaultCount, this.seed = 20261118}) {
    _allocate();
    _generate();
  }

  /// Zarralar soni (standart).
  static const defaultCount = 12000;

  /// Kirish yig'ilishi davomiyligi (s).
  static const assembleSeconds = 3.0;

  /// Bosish maydoni: halqa markazidan radiusning shuncha baravarigacha.
  static const hitFactor = 1.35;

  /// Halqa tasmasiga tushadigan zarralar ulushi (qolgani — siyrak chang).
  static const _ringShare = 0.8;

  /// Asosiy aylanish: 36 s da bir marta (soat mili bo'yicha).
  static const _omega0 = 2 * math.pi / 36;

  /// Ishqalanish (1/s): har qanday turtki tezligi e^(−kτ) bilan so'nadi.
  static const _drag = 3.2;
  static const _invDrag = 1 / _drag;

  /// Ekran chetiga uchayotgan zarrani to'xtatish uchun eng kuchli
  /// ishqalanish (1/s).
  static const _maxDrag = 40.0;

  /// Zarba to'lqini: radiusi `shockReach·R·(1 − e^(−τ/shockTau))`.
  static const shockReach = 3.0;
  static const shockTau = 0.14;

  /// To'lqin yetgandagi chaqnash shuncha soniyada ko'tariladi (bir kadrda
  /// "otilmasin"), so'ng e^(−2kτ) bilan so'nadi.
  static const _flashAttack = 0.025;

  /// To'lqin yetgach halqa ko'rinishi (toj, o'lcham) shuncha soniyada so'nadi.
  static const _holdFade = 0.15;

  // ── Chizish atlasi (vidjet aynan shu o'lchamlarda yasaydi) ─────────────
  /// Bitta nuqta — atlasda 16 px.
  static const sprite = 16.0;

  /// Atlas qatorlari: 0 — nuqta, qolganlari — tez zarraning harakat izi
  /// (uzunligi nuqtadan shuncha baravar; boshi — o'ngda, aynan 0-qatordagi
  /// nuqta, orqasida ingichka, so'nib boruvchi dum). Tezlik o'zgarsa iz
  /// qo'shni ikki qator orasida silliq almashadi (sakrash yo'q).
  static const spriteAspects = [1.0, 1.35, 1.8, 2.4, 3.2, 4.3, 5.8, 8.0];

  /// Atlas qatorlari orasidagi bo'sh joy (qo'shni qator "oqib" kirmasin).
  static const spriteGap = 2.0;

  /// Atlas o'lchami.
  static double get atlasWidth => sprite * spriteAspects.last;
  static double get atlasHeight => spriteAspects.length * (sprite + spriteGap) - spriteGap;

  /// Nuqta ichidagi yorqin o'zak diametri (atlas pikselida): zarra o'lchami
  /// shunga tenglanadi, atrofidagi xira nur — o'zakdan ~2,8 baravar.
  static const spriteCore = 5.8;

  /// Iz dumi: nuqtalari radiusi (boshdagi nuqtaga nisbatan) va eng yorqin
  /// joyidagi shaffofligi (dum bo'ylab kvadrat bilan so'nadi).
  static const tailWidth = 0.55;
  static const tailAlpha = 0.22;

  /// Har qatorning yorqinligi (atlas piksellari alfasi yig'indisi) nuqtaga
  /// nisbatan — `test/features/ai/sand_field_test.dart` haqiqiy atlasdan
  /// o'lchab tekshiradi.
  static const rowEnergy = [1.0, 1.079, 1.306, 1.629, 2.082, 2.722, 3.584, 4.865];

  /// Harakat izi: zarra shuncha soniyada bosgan yo'l (kamera "ekspozitsiyasi").
  static const _exposure = 1 / 85;

  /// Iz shu yo'ldan (zarra o'lchamiga nisbatan) keyin boshlanadi — sekin
  /// (aylanayotgan) zarra toza nuqta bo'lib qoladi.
  static const _streakFrom = 0.8;

  /// Izning umumiy yorug'ligi uzunligi bilan sekin o'sadi (`A^γ`): tez qum
  /// ko'rinadi, lekin "igna" bo'lib ketmaydi.
  static const _streakGamma = 0.65;

  final int count;

  /// Tasodif urug'i (bir xil urug' — bir xil qum; testlar uchun).
  final int seed;

  // ── Joylashuv ──────────────────────────────────────────────────────────
  double _w = 0;
  double _h = 0;
  double _cx = 0;
  double _cy = 0;
  double _r = 0;

  /// Eng kichik chiziladigan o'lcham (pt): undan kichik zarra shu o'lchamda,
  /// lekin xiraroq chiziladi (yorug'ligi saqlanadi) — juda kichrayib
  /// ketgan rasm piksel orasida "miltillamasin" (~1,5 qurilma pikseli).
  double _minSize = 0.5;

  double get centerX => _cx;
  double get centerY => _cy;
  double get radius => _r;

  // ── Zarra doimiylari ───────────────────────────────────────────────────
  /// Halqadagi joyi: `θ(t) = a0 + ω·t` (hodisalarda qayta taqsimlanadi —
  /// halqa baribir bir tekis qoladi).
  late final Float64List _a0;
  late final Float32List _rk; // radius koeffitsienti
  late final Float32List _om; // burchak tezligi (rad/s)
  late final Float32List _size; // o'zak diametri (pt)
  late final Uint8List _tone;
  late final Float32List _alpha;
  late final Float32List _twF; // miltillash chastotasi
  late final Float32List _twP; // va fazasi
  late final Float32List _twA; // va kuchi
  late final Float32List _fd; // paydo bo'lish kechikishi
  late final Float32List _lnU; // ln(tasodif) — portlashdagi masofa ulushi uchun

  // ── Harakat (har hodisada yoziladi) ────────────────────────────────────
  // Sochilgan holat (k — ishqalanish, τ — hodisadan beri):
  // S(τ) = P + Vc·(1 − e^(−kc·τ))/kc + [τ ≥ δ] (W·(1 − e^(−k(τ−δ)))/k + D·(τ − δ)).
  late final Float64List _px;
  late final Float64List _py;
  late final Float64List _vcx; // hodisa paytidagi (meros) tezlik
  late final Float64List _vcy;
  late final Float64List _kc; // uning ishqalanishi (chetga yaqin bo'lsa — kuchliroq)
  late final Float64List _wx; // to'lqin yetgandagi turtki
  late final Float64List _wy;
  late final Float64List _dl; // turtki kechikishi δ (to'lqin yetib kelishi)
  late final Float64List _g; // e^(kδ) (kirishda 0 — turtki yo'q)
  late final Float64List _dx; // sekin suzish
  late final Float64List _dy;
  // Qaytish: τ ∈ [tr, te) — qutb koordinatalarida, spiral.
  late final Float64List _tr;
  late final Float64List _iu; // 1 / davomiyligi
  late final Float64List _te;
  late final Float64List _sx; // S(tr)
  late final Float64List _sy;
  late final Float64List _rs; // |S(tr) − C|
  late final Float64List _ts; // S(tr) burchagi
  late final Float64List _dth; // burchak siljishi (o'ralmagan)
  // Ko'rinish uzluksizligi: hodisa paytidagi "halqalik" (toj, o'lcham) va
  // chaqnash; [evaluate] har kadr yozadi, hodisa o'zlashtiradi.
  late final Float32List _w0;
  late final Float32List _fl0;
  late final Float32List _wNow;
  late final Float32List _flNow;
  // Hodisa tayyorlashdagi yordamchilar (har safar yangidan ajratilmaydi).
  late final Float64List _key;
  late final Int32List _bin;
  final _binStart = Int32List(_bins + 1);

  // ── Natija ─────────────────────────────────────────────────────────────
  /// Oxirgi [evaluate] dagi joy va tezlik (pt, pt/s).
  late final Float64List x;
  late final Float64List y;
  late final Float64List vx;
  late final Float64List vy;

  /// `drawRawAtlas` uchun: RSTransform, atlas to'rtburchagi, rang (ARGB).
  /// Birinchi [count] tasi — har zarraning o'zi (i-zarra — i-o'rinda), qolgani
  /// — iz almashayotgan tez zarralarning ikkinchi qatori. Jami — [spriteCount].
  late final Float32List transforms;
  late final Float32List rects;
  late final Int32List colors;

  /// Oxirgi chizish [evaluate] idagi rasmlar soni (`count`..`2·count`).
  int get spriteCount => _sprites;
  int _sprites = 0;

  // ── Hodisa ─────────────────────────────────────────────────────────────
  bool _live = false;
  double _t0 = 0;

  /// Qaytishda radius burchakdan qanchalik oldin yetadi (0 — birga): kirishda
  /// zarra avval halqaga yaqinlashib, so'ng uning oqimiga qo'shiladi.
  double _lead = 0;
  bool _entryPending = false;
  double _spawnTop = 0;
  int _events = 0;
  double _settledAt = double.infinity;
  double _fadeT0 = double.negativeInfinity;

  // Halqa "borligi" (nur va yozuv uchun): hodisadan oldingi qiymat so'nadi,
  // qaytish oxirida qayta ko'tariladi.
  double _p0 = 0;
  double _riseA = double.infinity;
  double _riseB = double.infinity;

  // Yig'ilgandagi bir zumlik "yonish": eng yorqin payti va hodisa paytidagi
  // qiymati (u so'nib boradi — keyingi bosishda nur sakramaydi).
  double _igniteT = double.negativeInfinity;
  double _igniteHold = 0;

  double _burstX = 0;
  double _burstY = 0;
  double _burstT = double.negativeInfinity;

  /// Oxirgi portlash nuqtasi va vaqti (zarba halqasini chizish uchun).
  double get burstX => _burstX;
  double get burstY => _burstY;
  double get burstT => _burstT;

  /// Hamma zarra halqaga joylashadigan vaqt (hodisa hali tugamagan bo'lsa —
  /// kelajakda; kirish tayyorlanmagan bo'lsa ham ma'lum).
  double get settledAt => _settledAt;

  /// Shu vaqtdan keyin faqat sokin aylanish qoladi (yonish va zarba halqasi
  /// ham tugagan) — halqa ekranda ko'rinmasa, soatni to'xtatsa bo'ladi.
  double get quietAt => math.max(_settledAt + 0.7, _burstT + 0.5);

  // Chizish keshi: vaqt va holat o'zgarmagan bo'lsa qayta hisoblanmaydi.
  int _version = 0;
  double _renderT = double.nan;
  int _renderVersion = -1;

  // ── Ranglar ────────────────────────────────────────────────────────────
  static const _levels = 16;

  /// Ohanglar soni (oqdan brend ko'kigacha). [setPalette] gacha hammasi qora —
  /// qo'shiluvchi aralashtirishda ko'rinmaydi.
  static const toneCount = 6;
  Int32List _rgb = Int32List(toneCount * _levels);

  /// Ranglar: [tones] — ARGB (shaffoflik e'tiborsiz), [white] — "toj" va
  /// chaqnash shu rangga tortiladi. Har ohang uchun 16 pog'onali jadval.
  void setPalette(List<int> tones, int white) {
    assert(tones.length == toneCount);
    final table = Int32List(toneCount * _levels);
    for (var t = 0; t < toneCount; t++) {
      for (var l = 0; l < _levels; l++) {
        final k = l / (_levels - 1);
        int ch(int shift) {
          final a = (tones[t] >> shift) & 0xFF;
          final b = (white >> shift) & 0xFF;
          return (a + (b - a) * k).round() & 0xFF;
        }

        table[t * _levels + l] = (ch(16) << 16) | (ch(8) << 8) | ch(0);
      }
    }
    _rgb = table;
    _version++;
  }

  void _allocate() {
    final n = count;
    _a0 = Float64List(n);
    _rk = Float32List(n);
    _om = Float32List(n);
    _size = Float32List(n);
    _tone = Uint8List(n);
    _alpha = Float32List(n);
    _twF = Float32List(n);
    _twP = Float32List(n);
    _twA = Float32List(n);
    _fd = Float32List(n);
    _lnU = Float32List(n);
    _px = Float64List(n);
    _py = Float64List(n);
    _vcx = Float64List(n);
    _vcy = Float64List(n);
    _kc = Float64List(n)..fillRange(0, n, _drag);
    _wx = Float64List(n);
    _wy = Float64List(n);
    _dl = Float64List(n);
    _g = Float64List(n);
    _dx = Float64List(n);
    _dy = Float64List(n);
    _tr = Float64List(n);
    _iu = Float64List(n);
    _te = Float64List(n);
    _sx = Float64List(n);
    _sy = Float64List(n);
    _rs = Float64List(n);
    _ts = Float64List(n);
    _dth = Float64List(n);
    _w0 = Float32List(n);
    _fl0 = Float32List(n);
    _wNow = Float32List(n);
    _flNow = Float32List(n);
    _key = Float64List(n);
    _bin = Int32List(n);
    x = Float64List(n);
    y = Float64List(n);
    vx = Float64List(n);
    vy = Float64List(n);
    transforms = Float32List(n * 8);
    rects = Float32List(n * 8);
    colors = Int32List(n * 2);
  }

  /// Kamroq zarrali halqa ([count] < [defaultCount], xotirasi kam qurilma —
  /// `SandBudget`, 2026-11-21) xira va siyrak ko'rinmasin: har zarra shuncha
  /// kattaroq ([sizeGain]) va yorqinroq ([alphaGain]) — umumiy yorug'lik
  /// (Σ shaffoflik × o'lcham²) 12 000 zarradagidek. 5 000 da: o'lcham ×1,25,
  /// shaffoflik ×1,55 (1 dan oshmaydi).
  double get sizeGain => count < defaultCount ? math.pow(defaultCount / count, 0.25).toDouble() : 1;
  double get alphaGain => count < defaultCount ? math.sqrt(defaultCount / count) : 1;

  /// Zarralarning doimiy xususiyatlari (bir marta).
  void _generate() {
    final rnd = math.Random(seed);
    final sg = sizeGain;
    final ag = alphaGain;
    double gauss() {
      // Box–Muller.
      final u = math.max(1e-9, rnd.nextDouble());
      return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * rnd.nextDouble());
    }

    int pick(List<double> weights) {
      var r = rnd.nextDouble();
      for (var i = 0; i < weights.length; i++) {
        r -= weights[i];
        if (r <= 0) return i;
      }
      return weights.length - 1;
    }

    final ring = (count * _ringShare).round();
    for (var i = 0; i < count; i++) {
      _a0[i] = rnd.nextDouble() * 2 * math.pi;
      final double rk;
      if (i < ring) {
        // Zich tasma: Gauss bo'yicha, chetlari yumshoq va xiraroq.
        rk = (1 + gauss() * 0.048).clamp(0.85, 1.15);
        final edge = math.min(1.0, (rk - 1).abs() / 0.15);
        final sparkle = rnd.nextDouble() < 0.035;
        _size[i] = sparkle ? 0.95 + rnd.nextDouble() * 0.35 : 0.35 + 0.8 * math.pow(rnd.nextDouble(), 2.3);
        _alpha[i] = (0.42 + 0.5 * rnd.nextDouble()) * (1 - 0.5 * edge);
        _tone[i] = pick(const [0.2, 0.22, 0.22, 0.17, 0.12, 0.07]);
      } else {
        // Siyrak chang: keng, xira, mayda, ko'proq ko'k.
        rk = (1 + gauss() * 0.24).clamp(0.5, 1.85);
        _size[i] = 0.35 + 0.45 * math.pow(rnd.nextDouble(), 2.0);
        _alpha[i] = 0.1 + 0.26 * rnd.nextDouble();
        _tone[i] = pick(const [0.05, 0.1, 0.2, 0.25, 0.25, 0.15]);
      }
      _rk[i] = rk;
      _size[i] *= sg;
      _alpha[i] = math.min(1.0, _alpha[i] * ag);
      // Tirik girdob: ichkarisi tezroq, tashqarisi sekinroq (+ozgina farq).
      final speed = (1 + 1.6 * (1 - rk)).clamp(0.35, 1.8);
      _om[i] = _omega0 * speed * (0.96 + 0.08 * rnd.nextDouble());
      final strong = rnd.nextDouble() < 0.18;
      _twA[i] = strong ? 0.45 + 0.4 * rnd.nextDouble() : 0.08 + 0.18 * rnd.nextDouble();
      _twF[i] = 0.9 + 2.6 * rnd.nextDouble();
      _twP[i] = rnd.nextDouble() * 2 * math.pi;
      _fd[i] = rnd.nextDouble() * 0.16;
      _lnU[i] = math.log(math.max(1e-6, rnd.nextDouble()));
    }
  }

  /// Kanvas o'lchami va halqa ([cx], [cy], [r]); [pixelRatio] — qurilma
  /// pikseli (eng kichik chiziladigan o'lcham shundan). Kirish shu ma'lum
  /// bo'lganda tayyorlanadi (zarralar ekran bo'ylab sochiladi).
  void layout(double width, double height, double cx, double cy, double r, {double pixelRatio = 3}) {
    final minSize = 1.5 / (pixelRatio > 0 ? pixelRatio : 3);
    if (width != _w || height != _h || cx != _cx || cy != _cy || r != _r || minSize != _minSize) {
      _w = width;
      _h = height;
      _cx = cx;
      _cy = cy;
      _r = r;
      _minSize = minSize;
      _version++;
    }
    if (_entryPending && width > 0 && height > 0 && r > 0) _prepareEntry();
  }

  /// Bosilgan nuqta halqa maydonidami (markazdan [hitFactor]·R gacha).
  bool hits(double px, double py) {
    if (_r <= 0) return false;
    final dx = px - _cx;
    final dy = py - _cy;
    final lim = _r * hitFactor;
    return dx * dx + dy * dy <= lim * lim;
  }

  /// Halqa (va uning changi, nuri) [viewTop] dan boshlangan ko'rinadigan
  /// maydonga tushadimi. Joylashuv noma'lum bo'lsa — ha.
  bool ringVisible(double viewTop) {
    if (_r <= 0 || _h <= 0) return true;
    final ext = _r * 1.9 + 4;
    return _cy + ext >= viewTop && _cy - ext <= viewTop + _h;
  }

  /// Hamma zarra darhol halqada ("Harakatni kamaytirish" va boshlang'ich holat).
  void settle(double t) {
    _live = true;
    _entryPending = false;
    _t0 = t;
    _settledAt = t;
    _fadeT0 = double.negativeInfinity;
    _p0 = 1;
    _riseA = t - 1;
    _riseB = t;
    _igniteT = double.negativeInfinity;
    _igniteHold = 0;
    _burstT = double.negativeInfinity;
    _te.fillRange(0, count, double.negativeInfinity);
    _version++;
  }

  /// Kirish: zarralar ko'rinadigan maydon bo'ylab (yuqorisi — [viewTop],
  /// ro'yxat surilgan bo'lsa) paydo bo'ladi va [t] dan boshlab
  /// [assembleSeconds] da halqaga yig'iladi. Eski halqa va uning nuri shu
  /// zahoti yo'qoladi (qum bilan birga).
  void assemble(double t, {double viewTop = 0}) {
    _p0 = 0;
    _live = true;
    _t0 = t;
    _fadeT0 = t;
    _lead = 0.45;
    _events++;
    _settledAt = t + assembleSeconds;
    _riseA = t + assembleSeconds - 1.4;
    _riseB = t + assembleSeconds;
    _igniteT = _settledAt;
    _igniteHold = 0;
    _burstT = double.negativeInfinity;
    _spawnTop = viewTop;
    _entryPending = true;
    _version++;
    if (_w > 0 && _h > 0 && _r > 0) _prepareEntry();
  }

  /// Kirish zarralari: boshlanish joyi (ekran bo'ylab), kechikish, uchish
  /// vaqti va spiral yo'l.
  void _prepareEntry() {
    _entryPending = false;
    _version++;
    final n = count;
    final rnd = _Rng(seed * 31 + _events);
    final t0 = _t0;
    final w = _w;
    final h = _h;
    final cx = _cx;
    final cy = _cy;
    final top = _spawnTop;
    // Uzoqroq zarra kechroq yetadi (aralash tasodif bilan).
    final far = math.sqrt(w * w + h * h);
    for (var i = 0; i < n; i++) {
      final px = (-0.05 + 1.1 * rnd.next()) * w;
      final py = top + (-0.04 + 1.08 * rnd.next()) * h;
      final ox = px - cx;
      final oy = py - cy;
      final d = math.sqrt(ox * ox + oy * oy);
      // Sekin suzish (girdob yo'nalishida) — uchishdan oldin chang tirik.
      final drift = 3 + 7 * rnd.next();
      final inv = d > 1e-6 ? 1 / d : 0.0;
      _px[i] = px;
      _py[i] = py;
      _vcx[i] = 0;
      _vcy[i] = 0;
      _kc[i] = _drag;
      _wx[i] = 0;
      _wy[i] = 0;
      _dl[i] = 0;
      _g[i] = 0;
      _w0[i] = 0;
      _fl0[i] = 0;
      _dx[i] = -oy * inv * drift + (rnd.next() - 0.5) * 4;
      _dy[i] = ox * inv * drift + (rnd.next() - 0.5) * 4;
      // Harakat birinchi kadrlardanoq boshlanadi; oxirgilari aynan
      // [assembleSeconds] da joylashadi.
      final delay = 0.25 * rnd.next();
      final q = (0.55 * math.min(1.0, d / (far * 0.75)) + 0.45 * rnd.next()).clamp(0.0, 1.0);
      final arrive = 1.9 + (assembleSeconds - 1.9) * q;
      _tr[i] = delay;
      _iu[i] = 1 / (arrive - delay);
      _te[i] = arrive;
      final sx = px + _dx[i] * delay;
      final sy = py + _dy[i] * delay;
      _sx[i] = sx;
      _sy[i] = sy;
      _rs[i] = math.sqrt((sx - cx) * (sx - cx) + (sy - cy) * (sy - cy));
      _ts[i] = math.atan2(sy - cy, sx - cx);
      _key[i] = _ts[i] + math.pi;
    }
    // Spiral: zarralar boshlang'ich burchagi tartibida halqaga bir tekis
    // taqsimlanadi va hammasi bir tomonga ~110° buriladi (girdob) — halqa
    // zichligi bir tekis qoladi.
    _rank(2 * math.pi);
    final start = _binStart;
    final bin = _bin;
    const swirl = 1.9;
    for (var i = 0; i < n; i++) {
      final k = start[bin[i]]++;
      final slot = -math.pi + 2 * math.pi * (k + 0.5) / n + swirl + (rnd.next() - 0.5) * 0.24;
      final total = _wrap(slot - _ts[i] - swirl) + swirl;
      final dur = _te[i] - _tr[i];
      // Yetib kelganda (t0 + te) halqadagi joyi aynan `slot`.
      _a0[i] = _ts[i] + total - _om[i] * (t0 + _te[i]);
      _dth[i] = total - _om[i] * dur;
    }
  }

  /// Zarralarni [_key] (0..[span]) bo'yicha tartiblaydi — burchak bo'laklari
  /// bilan sanab (O(n), saralashsiz; bo'lak ichidagi farq tasodifdan ancha
  /// kichik). Natija: [_binStart] dan har zarraning tartib raqami olinadi.
  void _rank(double span) {
    final n = count;
    final start = _binStart..fillRange(0, _bins + 1, 0);
    final bin = _bin;
    final key = _key;
    final scale = _bins / span;
    for (var i = 0; i < n; i++) {
      var b = (key[i] * scale).toInt();
      if (b < 0) b = 0;
      if (b > _bins - 1) b = _bins - 1;
      bin[i] = b;
      start[b + 1]++;
    }
    for (var b = 0; b < _bins; b++) {
      start[b + 1] += start[b];
    }
  }

  static const _bins = 2048;

  /// Bosish: [px], [py] nuqtadan portlash. Zarralar ayni paytdagi joyi,
  /// tezligi va ko'rinishidan davom etadi. Halqa maydonidan tashqarida — `false`.
  ///
  /// Zarra yo'nalishi bo'yicha ko'rinib turgan maydon chetigacha bo'lgan
  /// masofaning bir qismiga uchadi — qum butun ekranni to'ldiradi (halqa
  /// atrofida zichroq). Ko'rinadigan maydon: eni [layout] dagi, yuqorisi
  /// [viewTop] (ro'yxat surilgan bo'lsa), balandligi [layout] dagi.
  bool burst(double px, double py, double t, {double viewTop = 0}) {
    if (!_live || _entryPending || !hits(px, py)) return false;
    final p0 = presenceAt(t);
    final ignite = igniteAt(t);
    evaluate(t, render: false);
    _events++;
    _version++;
    final rnd = _Rng(seed * 31 + _events);
    final n = count;
    final cx = _cx;
    final cy = _cy;
    final r = _r;
    final w = _w;
    final top = viewTop;
    final bottom = viewTop + _h;
    final tapAngle = math.atan2(py - cy, px - cx);
    final reach = shockReach * r;
    final hitMax = reach * 0.9;
    final ringCount = (count * _ringShare).round();
    final minRoom = 0.12 * r;
    final maxRoom = 5 * r;
    final edgeBand = 0.9 * r;
    // Silliq "shamol": yo'nalish joyga qarab sekin o'zgaradi (~400 pt to'lqin)
    // — qo'shni zarralar birga uchadi; har portlashda boshqacha.
    final f1 = rnd.next() * 2 * math.pi;
    final f2 = rnd.next() * 2 * math.pi;
    final f3 = rnd.next() * 2 * math.pi;
    final f4 = 1.7 * f1;
    final xs = x;
    final ys = y;
    final vxs = vx;
    final vys = vy;
    final lnU = _lnU;
    for (var i = 0; i < n; i++) {
      final gx = xs[i];
      final gy = ys[i];
      var ivx = vxs[i];
      var ivy = vys[i];
      _w0[i] = _wNow[i];
      _fl0[i] = _flNow[i];
      // Oldingi harakat tezligi saqlanib, ishqalanish bilan so'nadi — lekin
      // ekran chetidan oshib ketmasin: kerak bo'lsa shu zarra kuchliroq
      // to'xtatiladi (tez-tez bosilganda energiya to'planmaydi, tezlik
      // sakramaydi).
      var kc = _drag;
      final isp2 = ivx * ivx + ivy * ivy;
      if (isp2 > 1e-12) {
        final isp = math.sqrt(isp2);
        final room = 0.9 * _roomAlong(gx, gy, ivx / isp, ivy / isp, w, top, bottom);
        if (isp > _drag * room) kc = room > isp / _maxDrag ? isp / room : _maxDrag;
      }
      // Meros harakat to'xtaydigan nuqta — yangi turtki joyi shundan o'lchanadi.
      final gx2 = gx + ivx / kc;
      final gy2 = gy + ivy / kc;
      // Yo'nalish: bosilgan nuqtadan va markazdan tashqariga, aralash.
      var ax = gx - px;
      var ay = gy - py;
      final dist = math.sqrt(ax * ax + ay * ay);
      if (dist > 1e-3) {
        ax /= dist;
        ay /= dist;
      } else {
        final a = rnd.next() * 2 * math.pi;
        ax = _cosT(a);
        ay = _sinT(a);
      }
      var ox = gx - cx;
      var oy = gy - cy;
      final od = math.sqrt(ox * ox + oy * oy);
      if (od > 1e-3) {
        ox /= od;
        oy /= od;
      } else {
        ox = ax;
        oy = ay;
      }
      // Ustiga silliq shamol — qum hamma tomonga (halqa ichiga ham) sochiladi,
      // lekin qo'shnilar birga: "igna" emas, oqim.
      final ra = f1 + 2.2 * _sinT(gx * 0.017 + f2) + 2.2 * _sinT(gy * 0.015 + f3) + 1.3 * _sinT((gx - gy) * 0.011 + f4);
      var dx = 0.55 * ax + 0.12 * ox + _cosT(ra);
      var dy = 0.55 * ay + 0.12 * oy + _sinT(ra) + 0.2;
      // Ekran chetiga yaqin zarra ichkariga og'adi (chetda qum to'planib
      // qolmasin) — silliq, qo'shnilar birga.
      if (gx2 < edgeBand) dx += 1.2 * math.min(1.5, 1 - gx2 / edgeBand);
      if (w - gx2 < edgeBand) dx -= 1.2 * math.min(1.5, 1 - (w - gx2) / edgeBand);
      if (gy2 - top < edgeBand) dy += 1.2 * math.min(1.5, 1 - (gy2 - top) / edgeBand);
      if (bottom - gy2 < edgeBand) dy -= 1.2 * math.min(1.5, 1 - (bottom - gy2) / edgeBand);
      var dn = math.sqrt(dx * dx + dy * dy);
      if (dn < 0.2) {
        dx = ox;
        dy = oy;
        dn = 1;
      }
      dx /= dn;
      dy /= dn;
      // Ozgina yoyilish (±6°).
      final spread = (rnd.next() - 0.5) * 0.2;
      final cs = _cosT(spread);
      final sn = _sinT(spread);
      final rx = dx * cs - dy * sn;
      final ry = dx * sn + dy * cs;
      // Masofa: shu yo'nalishda ekran chetigacha bo'lgan joyning bir qismi
      // (halqa atrofida zichroq); bosilgan joyga yaqinlari uzoqroq. Pastga
      // (ro'yxat ustiga) ko'proq joy — u yerga ham qum yetsin.
      var room = _roomAlong(gx2, gy2, rx, ry, w, top, bottom);
      if (room > maxRoom) room = maxRoom;
      if (room < minRoom) room = minRoom;
      final boost = 1 + 0.6 * math.exp(-dist / (0.7 * r));
      final q = math.exp(lnU[i] * (ry > 0 ? 0.85 : 1.6) / boost);
      final d = room * (0.08 + 0.92 * q) * (i < ringCount ? 1 : 0.85);
      final v = d * _drag;
      // Girdob: urinma yo'nalishda (aylanish tomoniga).
      final sw = v * (0.08 + 0.14 * rnd.next());
      final ix = rx * v - ry * sw;
      final iy = ry * v + rx * sw;
      // Zarba to'lqini yetib kelishi (eng uzog'i ~0,32 s).
      final hit = dist < hitMax ? dist : hitMax;
      final delay = -shockTau * math.log(1 - hit / reach);
      // Sekin suzish: markaz atrofida aylanish tomoniga (bulut tirik).
      final drift = 18 + 14 * rnd.next();
      final ddx = -oy * drift + (rnd.next() - 0.5) * 4;
      final ddy = ox * drift + (rnd.next() - 0.5) * 4;
      _px[i] = gx;
      _py[i] = gy;
      _vcx[i] = ivx;
      _vcy[i] = ivy;
      _kc[i] = kc;
      _wx[i] = ix;
      _wy[i] = iy;
      _dl[i] = delay;
      _g[i] = math.exp(_drag * delay);
      _dx[i] = ddx;
      _dy[i] = ddy;
      // Qayerda to'xtashi (taxminan) — halqadagi yangi joyni tanlash uchun.
      _key[i] = _diamond(gx2 + ix * _invDrag + ddx * 0.6 - cx, gy2 + iy * _invDrag + ddy * 0.6 - cy);
    }
    // Qaytish: zarralar to'xtagan joyining burchagi tartibida halqaga bir
    // tekis taqsimlanadi va hammasi aylanish tomoniga buriladi — kirishdagidek
    // bitta girdob (hech biri teskari aylanmaydi, oqimlar kesishmaydi).
    _rank(4);
    final start = _binStart;
    final bin = _bin;
    const swirl = 1.0;
    var latest = 0.0;
    for (var i = 0; i < n; i++) {
      final k = start[bin[i]]++;
      final slot = 2 * math.pi * (k + 0.5) / n + swirl + (rnd.next() - 0.5) * 0.2;
      // Bosilgan tomondagilar birinchi, qarama-qarshi tomon oxirida — halqa
      // ikki tomondan "chok"dek yopiladi.
      final angDist = _wrap(slot - tapAngle).abs() / math.pi;
      final tr = 0.5 + 0.4 * angDist + 0.12 * rnd.next();
      final dur = 1.45 + 0.5 * rnd.next();
      final te = tr + dur;
      // S(tr) — [evaluate] dagi aynan shu qonun bilan.
      final eT = math.exp(-_drag * tr);
      final kc = _kc[i];
      final mc = kc == _drag ? (1 - eT) * _invDrag : (1 - math.exp(-kc * tr)) / kc;
      var sx = _px[i] + _vcx[i] * mc;
      var sy = _py[i] + _vcy[i] * mc;
      final delay = _dl[i];
      if (tr > delay) {
        final m = (1 - eT * _g[i]) * _invDrag;
        sx += _wx[i] * m + _dx[i] * (tr - delay);
        sy += _wy[i] * m + _dy[i] * (tr - delay);
      }
      final ts = math.atan2(sy - cy, sx - cx);
      final total = _wrap(slot - ts - swirl) + swirl;
      _a0[i] = ts + total - _om[i] * (t + te);
      _tr[i] = tr;
      _iu[i] = 1 / dur;
      _te[i] = te;
      _sx[i] = sx;
      _sy[i] = sy;
      _rs[i] = math.sqrt((sx - cx) * (sx - cx) + (sy - cy) * (sy - cy));
      _ts[i] = ts;
      _dth[i] = total - _om[i] * dur;
      if (te > latest) latest = te;
    }
    _t0 = t;
    _lead = 0;
    _p0 = p0;
    _settledAt = t + latest;
    _riseA = _settledAt - 1.6;
    _riseB = _settledAt;
    _igniteHold = ignite;
    _igniteT = _settledAt;
    _burstX = px;
    _burstY = py;
    _burstT = t;
    return true;
  }

  /// ([x], [y]) dan ([ux], [uy]) yo'nalishida ko'rinadigan maydon chetigacha
  /// masofa (maydondan tashqarida bo'lsa — 0).
  static double _roomAlong(double x, double y, double ux, double uy, double w, double top, double bottom) {
    var room = double.infinity;
    if (ux > 1e-6) room = math.min(room, (w - x) / ux);
    if (ux < -1e-6) room = math.min(room, -x / ux);
    if (uy > 1e-6) room = math.min(room, (bottom - y) / uy);
    if (uy < -1e-6) room = math.min(room, (top - y) / uy);
    return room.isFinite && room > 0 ? room : 0;
  }

  /// Burchakning arzon, monoton o'rnini bosuvchisi (0..4, +x o'qidan aylanish
  /// tomoniga) — tartiblash uchun `atan2` shart emas.
  static double _diamond(double dx, double dy) {
    if (dy >= 0) return dx >= 0 ? (dx + dy > 0 ? dy / (dx + dy) : 0) : 1 - dx / (dy - dx);
    return dx < 0 ? 2 - dy / (-dx - dy) : 3 + dx / (dx - dy);
  }

  /// Halqa qanchalik "bor" (0..1): nur va halqa ichidagi yozuv uchun.
  /// Hodisada oldingi qiymat 0,35 s da so'nadi, qaytish oxirida qayta
  /// ko'tariladi. Uzluksiz.
  double presenceAt(double t) {
    if (!_live) return 0;
    final fade = _p0 * (1 - _smooth((t - _t0) / 0.35));
    final rise = _riseB > _riseA ? _smooth((t - _riseA) / (_riseB - _riseA)) : (t >= _riseB ? 1.0 : 0.0);
    return fade > rise ? fade : rise;
  }

  /// Halqa yig'ilgan zahoti nur bir zum yorqinroq "yonadi" (0..1). Yangi
  /// bosishda eski qiymat sakramaydi — 0,35 s da so'nadi. "Harakatni
  /// kamaytirish"da ([settle]) — yo'q.
  double igniteAt(double t) {
    final u = (t - _igniteT) / 0.7;
    final cur = u > -1 && u < 1 ? (1 - u * u) * (1 - u * u) : 0.0;
    if (_igniteHold <= 0) return cur;
    final hold = _igniteHold * (1 - _smooth((t - _t0) / 0.35));
    return hold > cur ? hold : cur;
  }

  /// [i]-zarraning [t] paytdagi halqadagi (tirik) joyi.
  (double, double) targetOf(int i, double t) {
    final th = _a0[i] + _om[i] * t;
    final c = math.cos(th);
    final s = math.sin(th);
    final r = _r * _rk[i] * _breath(t, c, s);
    return (_cx + r * c, _cy + r * s);
  }

  /// Nafas: uch bo'lakli sekin to'lqin va umumiy (≈1 %).
  static double _breath(double t, double c, double s) {
    final p = 0.7 * t;
    return 1 +
        _breathLobes * (math.sin(p) * c * (4 * c * c - 3) + math.cos(p) * s * (3 - 4 * s * s)) +
        _breathAll * math.sin(0.45 * t);
  }

  static const _breathLobes = 0.011;
  static const _breathAll = 0.006;

  /// "Toj" tezligi (rad/s) — halqadan tezroq.
  static const _crestSpeed = 2 * math.pi / 7.5;

  /// Toj kuchi `k ≤ w`: halqaga hali deyarli qo'shilmagan zarrada (w shundan
  /// kichik) u sezilmaydi — burchagini hisoblamaymiz.
  static const _crestMin = 0.005;

  /// [t] paytdagi holat: [x], [y], [vx], [vy]; [render] bo'lsa — chizish
  /// massivlari ham ([transforms], [rects], [colors], [spriteCount]). Vaqt va
  /// holat o'zgarmagan bo'lsa chizish massivlari qayta hisoblanmaydi.
  void evaluate(double t, {bool render = true}) {
    if (render) {
      if (t == _renderT && _version == _renderVersion) return;
      _renderT = t;
      _renderVersion = _version;
    } else {
      _renderT = double.nan;
    }
    final n = count;
    final lut = _lut;
    final tau = t - _t0;
    final ek = math.exp(-_drag * tau);
    final m0 = (1 - ek) * _invDrag;
    final ek2 = ek * ek;
    final cx = _cx;
    final cy = _cy;
    final rr = _r;
    final p = 0.7 * t;
    final b1s = _breathLobes * math.sin(p);
    final b1c = _breathLobes * math.cos(p);
    final b0 = 1 + _breathAll * math.sin(0.45 * t);
    final crest = _crestSpeed * t;
    final cc = math.cos(crest);
    final cs = math.sin(crest);
    final fadeAge = t - _fadeT0;
    final fading = fadeAge < 0.5;
    final lead = _lead;
    final minSize = _minSize;
    final rgb = _rgb;
    // Massivlar — mahalliy o'zgaruvchilarda (siklda maydon qayta o'qilmasin).
    final a0 = _a0;
    final rkL = _rk;
    final omL = _om;
    final sizeL = _size;
    final toneL = _tone;
    final alphaL = _alpha;
    final twF = _twF;
    final twP = _twP;
    final twA = _twA;
    final fdL = _fd;
    final pxL = _px;
    final pyL = _py;
    final vcx = _vcx;
    final vcy = _vcy;
    final kcL = _kc;
    final wxL = _wx;
    final wyL = _wy;
    final dlL = _dl;
    final gL = _g;
    final dxL = _dx;
    final dyL = _dy;
    final trL = _tr;
    final iuL = _iu;
    final teL = _te;
    final sxL = _sx;
    final syL = _sy;
    final rsL = _rs;
    final tsL = _ts;
    final dthL = _dth;
    final w0L = _w0;
    final fl0L = _fl0;
    final wNow = _wNow;
    final flNow = _flNow;
    final xs = x;
    final ys = y;
    final vxs = vx;
    final vys = vy;
    final rst = transforms;
    final rc = rects;
    final col = colors;
    final aspects = _aspects;
    final gains = _rowGain;
    final invGap = _invGap;
    final headX = _headX;
    final rowTop = _rowTop;
    final rowW = _rowW;
    const lastRow = _rowCount - 1;
    var extra = n;
    for (var i = 0; i < n; i++) {
      final om = omL[i];
      final rk = rkL[i];
      double px;
      double py;
      double pvx;
      double pvy;
      double w;
      double fl = 0;
      double c = 0;
      double s = 0;
      var crestOn = false;
      if (tau >= teL[i]) {
        // Halqada.
        final f = (a0[i] + om * t) * _lutScale + _lutBias;
        final k0 = f.toInt();
        final fr = f - k0;
        final j = k0 & _lutMask;
        final jc = (j + _lutQuarter) & _lutMask;
        s = lut[j] + (lut[j + 1] - lut[j]) * fr;
        c = lut[jc] + (lut[jc + 1] - lut[jc]) * fr;
        final r = rr * rk * (b0 + b1s * c * (4 * c * c - 3) + b1c * s * (3 - 4 * s * s));
        px = cx + r * c;
        py = cy + r * s;
        pvx = -r * om * s;
        pvy = r * om * c;
        w = 1;
        crestOn = true;
      } else {
        // Sochilgan harakat — bitta qonun: meros tezlik hodisadan boshlab
        // so'nadi, turtki to'lqin yetganda qo'shiladi (qaytishda ham uning
        // qoldig'i so'nib boradi).
        var mc = m0;
        var ec = ek;
        final kc = kcL[i];
        if (kc != _drag) {
          ec = math.exp(-kc * tau);
          mc = (1 - ec) / kc;
        }
        var qx = pxL[i] + vcx[i] * mc;
        var qy = pyL[i] + vcy[i] * mc;
        var qvx = vcx[i] * ec;
        var qvy = vcy[i] * ec;
        final dl = dlL[i];
        final since = tau - dl;
        // Oldingi hodisaning chaqnashi so'nib boradi.
        fl = fl0L[i] * ek2;
        var hold = w0L[i].toDouble();
        if (since >= 0) {
          final e = ek * gL[i];
          final m = (1 - e) * _invDrag;
          qx += wxL[i] * m + dxL[i] * since;
          qy += wyL[i] * m + dyL[i] * since;
          qvx += wxL[i] * e + dxL[i];
          qvy += wyL[i] * e + dyL[i];
          // To'lqin yetdi: chaqnash (bir zumda ko'tariladi) va halqa
          // ko'rinishi so'nadi.
          fl += e * e * (since < _flashAttack ? since * (1 / _flashAttack) : 1);
          if (hold > 0) {
            final hu = since * (1 / _holdFade);
            hold = hu >= 1 ? 0 : hold * (1 - hu * hu * (3 - 2 * hu));
          }
        }
        final tr = trL[i];
        if (tau < tr) {
          px = qx;
          py = qy;
          pvx = qvx;
          pvy = qvy;
          w = hold;
          crestOn = hold > _crestMin;
        } else {
          // Qaytish: qutb koordinatalarida spiral, silliq (smootherstep).
          final iu = iuL[i];
          final u = (tau - tr) * iu;
          final u2 = u * u;
          final et = u2 * u * (u * (6 * u - 15) + 10);
          final omu = 1 - u;
          final det = 30 * u2 * omu * omu;
          double er;
          double der;
          if (lead > 0) {
            // Radius biroz oldinroq: v = u + λ·u(1 − u) (uchlarida tezlik baribir 0).
            final v = u + lead * u * omu;
            final v2 = v * v;
            final omv = 1 - v;
            er = v2 * v * (v * (6 * v - 15) + 10);
            der = 30 * v2 * omv * omv * (1 + lead * (1 - 2 * u));
          } else {
            er = et;
            der = det;
          }
          final span = dthL[i] + om * (tau - tr);
          final f = (tsL[i] + span * et) * _lutScale + _lutBias;
          final k0 = f.toInt();
          final fr = f - k0;
          final j = k0 & _lutMask;
          final jc = (j + _lutQuarter) & _lutMask;
          final sn = lut[j] + (lut[j + 1] - lut[j]) * fr;
          final cn = lut[jc] + (lut[jc + 1] - lut[jc]) * fr;
          final rt = rr * rk * (b0 + b1s * cn * (4 * cn * cn - 3) + b1c * sn * (3 - 4 * sn * sn));
          final rs = rsL[i];
          final r = rs + (rt - rs) * er;
          final ox = qx - sxL[i];
          final oy = qy - syL[i];
          final keep = 1 - er;
          px = cx + r * cn + ox * keep;
          py = cy + r * sn + oy * keep;
          final dr = (rt - rs) * der * iu;
          final dth = om * et + span * det * iu;
          final dk = der * iu;
          pvx = dr * cn - r * sn * dth + qvx * keep - ox * dk;
          pvy = dr * sn + r * cn * dth + qvy * keep - oy * dk;
          w = er > hold ? er : hold;
          crestOn = w > _crestMin;
        }
        if (crestOn) {
          // Toj — zarraning haqiqiy burchagi bo'yicha (bosilgan paytda ham
          // halqadagi bilan bir xil — sakramaydi).
          final ex = px - cx;
          final ey = py - cy;
          final ed = ex * ex + ey * ey;
          if (ed > 1e-9) {
            final inv = 1 / math.sqrt(ed);
            c = ex * inv;
            s = ey * inv;
          } else {
            crestOn = false;
          }
        }
      }
      wNow[i] = w;
      flNow[i] = fl;
      xs[i] = px;
      ys[i] = py;
      vxs[i] = pvx;
      vys[i] = pvy;
      if (!render) continue;

      // Yorqinlik: miltillash, paydo bo'lish, toj, chaqnash.
      final tf = (twF[i] * t + twP[i]) * _lutScale + _lutBias;
      final tk = tf.toInt();
      final tj = tk & _lutMask;
      final tw = lut[tj] + (lut[tj + 1] - lut[tj]) * (tf - tk);
      // Havodagi qum biroz yorqinroq va kattaroq (yorug'ni ko'proq ushlaydi,
      // siyraklashgan bulut ham ko'rinadi).
      var a = alphaL[i] * (1 - twA[i] * (0.5 + 0.5 * tw)) * (1.05 - 0.05 * w);
      if (fading) {
        final fu = (fadeAge - fdL[i]) * 5.5;
        a *= fu <= 0 ? 0 : (fu >= 1 ? 1 : fu * fu * (3 - 2 * fu));
      }
      var k = 0.0;
      if (crestOn) {
        final q = 0.5 + 0.5 * (c * cc + s * cs);
        final q2 = q * q;
        final q4 = q2 * q2;
        k = q4 * q4 * q4 * w;
      }
      a *= 1 + 0.9 * k + 0.8 * fl;
      var size = sizeL[i] * (1.4 - 0.4 * w + 0.45 * k + 0.45 * fl);
      if (size < minSize) {
        // Yorug'lik saqlanadi: kattaroq, lekin xiraroq.
        final shrink = size / minSize;
        a *= shrink * shrink;
        size = minSize;
      }
      var lvl = ((k + fl) * (_levels - 1) + 0.5).toInt();
      if (lvl > _levels - 1) lvl = _levels - 1;
      final tone = rgb[toneL[i] * _levels + lvl];
      final scale = size * (1 / spriteCore);

      // Tez zarra — harakat izi: uzunligi tezlikka teng o'sadi, ikki qo'shni
      // atlas qatori orasida silliq almashadi (qisqa va uzun iz birga).
      final sp2 = pvx * pvx + pvy * pvy;
      final from = _streakFrom * size * (1 / _exposure);
      final j4 = i * 4;
      if (sp2 <= from * from) {
        rst[j4] = scale;
        rst[j4 + 1] = 0;
        rst[j4 + 2] = px - scale * (sprite / 2);
        rst[j4 + 3] = py - scale * (sprite / 2);
        rc[j4] = 0;
        rc[j4 + 1] = 0;
        rc[j4 + 2] = sprite;
        rc[j4 + 3] = sprite;
        col[i] = _argb(a, tone);
        continue;
      }
      final sp = math.sqrt(sp2);
      final asp = 1 + (sp * _exposure / size - _streakFrom) * (spriteCore / sprite);
      var row = 0;
      while (row < lastRow && asp >= aspects[row + 1]) {
        row++;
      }
      final inv = scale / sp;
      final sc = pvx * inv;
      final ss = pvy * inv;
      if (row == lastRow) {
        _put(rst, rc, j4, sc, ss, px, py, headX[row], rowTop[row], rowW[row]);
        col[i] = _argb(a * gains[row], tone);
        continue;
      }
      final mix = (asp - aspects[row]) * invGap[row];
      _put(rst, rc, j4, sc, ss, px, py, headX[row], rowTop[row], rowW[row]);
      col[i] = _argb(a * gains[row] * (1 - mix), tone);
      final a2 = a * gains[row + 1] * mix;
      if (a2 >= 0.5 / 255) {
        _put(rst, rc, extra * 4, sc, ss, px, py, headX[row + 1], rowTop[row + 1], rowW[row + 1]);
        col[extra] = _argb(a2, tone);
        extra++;
      }
    }
    if (render) _sprites = extra;
  }

  /// Atlas qatorini (boshi [hx] — zarra joyida, tezlik yo'nalishida) [j4] ga
  /// yozadi.
  static void _put(
    Float32List rst,
    Float32List rc,
    int j4,
    double sc,
    double ss,
    double px,
    double py,
    double hx,
    double top,
    double width,
  ) {
    rst[j4] = sc;
    rst[j4 + 1] = ss;
    rst[j4 + 2] = px - sc * hx + ss * (sprite / 2);
    rst[j4 + 3] = py - ss * hx - sc * (sprite / 2);
    rc[j4] = 0;
    rc[j4 + 1] = top;
    rc[j4 + 2] = width;
    rc[j4 + 3] = top + sprite;
  }

  static int _argb(double a, int rgb) => ((a >= 1 ? 255 : (a * 255 + 0.5).toInt()) << 24) | rgb;

  // ── Atlas qatorlari ──────────────────────────────────────────────────────
  static const _rowCount = 8;
  static final _aspects = Float64List.fromList(spriteAspects);
  static final _rowTop = Float64List.fromList([for (var k = 0; k < _rowCount; k++) k * (sprite + spriteGap)]);
  static final _rowW = Float64List.fromList([for (final a in spriteAspects) sprite * a]);
  static final _headX = Float64List.fromList([for (final a in spriteAspects) sprite * a - sprite / 2]);
  static final _invGap = Float64List.fromList([
    for (var k = 0; k < _rowCount; k++) k < _rowCount - 1 ? 1 / (spriteAspects[k + 1] - spriteAspects[k]) : 0,
  ]);

  /// Qator shaffofligi: iz yorug'ligi `A^γ` bo'lsin (qatorning haqiqiy
  /// yorqinligiga bo'linadi — uzun iz bir xil yorug'likni kengroq yoyadi).
  static final _rowGain = Float64List.fromList([
    for (var k = 0; k < _rowCount; k++) math.pow(spriteAspects[k], _streakGamma) / rowEnergy[k],
  ]);

  // ── Sinus jadvali (chiziqli interpolyatsiya, xatosi < 3·10⁻⁷) ────────────
  static const _lutSize = 4096;
  static const _lutMask = _lutSize - 1;
  static const _lutQuarter = _lutSize ~/ 4;
  static const _lutScale = _lutSize / (2 * math.pi);

  /// Manfiy burchaklar ham musbat bo'lsin (`toInt` = `floor`; ~6·10⁶ rad gacha).
  static const _lutBias = _lutSize * 1048576.0;
  static final Float64List _lut = Float64List.fromList([
    for (var i = 0; i <= _lutSize; i++) math.sin(2 * math.pi * i / _lutSize),
  ]);

  static double _sinT(double a) {
    final f = a * _lutScale + _lutBias;
    final k = f.toInt();
    final j = k & _lutMask;
    return _lut[j] + (_lut[j + 1] - _lut[j]) * (f - k);
  }

  static double _cosT(double a) => _sinT(a + math.pi / 2);

  /// Burchakni (−π, π] ga o'raydi.
  static double _wrap(double a) {
    final w = a - 2 * math.pi * ((a + math.pi) / (2 * math.pi)).floorToDouble();
    return w <= -math.pi ? w + 2 * math.pi : w;
  }

  static double _smooth(double u) => u <= 0 ? 0 : (u >= 1 ? 1 : u * u * (3 - 2 * u));
}

/// Tez tasodif (xorshift32): hodisa tayyorlashda har zarraga bir necha son
/// kerak — `math.Random` dan ~3 baravar tez (bosish kadrini sekinlatmasin).
final class _Rng {
  _Rng(int seed) {
    // Yaqin urug'lar (ketma-ket hodisalar) ham butunlay boshqa ketma-ketlik bersin.
    final h = (seed * 0x9E3779B1) & 0xFFFFFFFF;
    _s = h == 0 ? 0x6D2B79F5 : h;
    for (var i = 0; i < 4; i++) {
      next();
    }
  }

  int _s = 0;

  /// [0, 1) oralig'ida.
  double next() {
    var x = _s;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _s = x;
    return x * (1.0 / 4294967296.0);
  }
}
