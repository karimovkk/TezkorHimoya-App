// Qo'ng'iroq ekranlari — v1 prototipi: umumiy bo'laklar.
//
// Egasi tanlagan uslub (2026-11-21): iPhone'ning o'z qo'ng'irog'idek — qorong'i
// fon, katta ism va avatar, dumaloq tugmalar; Qabul — YASHIL, Rad / Tugatish —
// QIZIL (ko'k qoidasidan yagona istisno). Qolgan hamma narsa — oq / kulrang /
// brend ko'ki.
//
// Bu yerda faqat ko'rinish (statik vidjetlar). Keyingi fazada ranglar
// `AppColors` ga (`callAccept`, `callDecline`, `callBackground`), qo'shimcha
// belgilar `AppIcons` ga ko'chiriladi.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';

// ── Ranglar ────────────────────────────────────────────────────────────────

abstract final class CallV1Colors {
  /// iPhone'dagi "Qabul" yashili.
  static const accept = Color(0xFF34C759);

  /// iPhone'dagi "Rad etish" / "Tugatish" qizili.
  static const decline = Color(0xFFFF3B30);

  /// Yozib olish nuqtasi, javobsiz qo'ng'iroq belgisi.
  static const rec = Color(0xFFFF453A);

  /// Qo'ng'iroq ekranidagi oq (matn, belgi).
  static const white = Color(0xFFFFFFFF);

  /// Soya, xiralashtirish.
  static const black = Color(0xFF000000);

  /// Tanlangan oq tugma ichidagi belgi; yorug' sahifadagi matn.
  static const ink = AppColors.brandInk;

  /// Brend ko'ki (yorug' sahifa) va qorong'i fondagi ochroq ko'k.
  static const blue = AppColors.brandBlue;
  static final blueOnDark = Color.lerp(AppColors.dark.primary, white, 0.22)!;

  /// Qo'ng'iroq foni: tepada brend ko'kiga moyil to'q ko'k, pastga qarab
  /// deyarli qora (logodagi qora-kulrangdan).
  static final background = [
    Color.lerp(AppColors.brandInk, AppColors.dark.primary, 0.25)!,
    Color.lerp(AppColors.brandInk, AppColors.dark.primary, 0.06)!,
    Color.lerp(AppColors.brandInk, black, 0.52)!,
  ];

  /// Avatar ortidagi yumshoq ko'k nur.
  static final glow = AppColors.dark.primary.withValues(alpha: 0.3);

  /// Bosh harfli avatar: och ko'kdan brend ko'kiga.
  static final avatar = [
    Color.lerp(AppColors.dark.primary, white, 0.34)!,
    AppColors.dark.primary,
    Color.lerp(AppColors.dark.primary, black, 0.18)!,
  ];

  /// Xira avatar (qo'ng'iroq tugagan).
  static final avatarDim = [Color.lerp(AppColors.brandInk, white, 0.36)!, Color.lerp(AppColors.brandInk, white, 0.22)!];

  /// "Shisha" tugma (oq, yarim shaffof).
  static final glass = white.withValues(alpha: 0.16);

  /// Qorong'i oyna (pastki panel).
  static final sheet = Color.lerp(AppColors.brandInk, AppColors.dark.primary, 0.1)!;

  /// Ilova ichidagi banner — deyarli qora kapsula.
  static final banner = Color.lerp(AppColors.brandInk, black, 0.3)!;

  /// Yorug' sahifa: fon, karta, ikkinchi darajali matn, chiziq.
  static const page = AppColors.lightBackground;
  static const card = AppColors.light;
}

// ── Belgilar ───────────────────────────────────────────────────────────────

/// `AppIcons` da hali yo'q Phosphor belgilari (keyingi fazada `AppIcons` ga).
abstract final class CallV1Icons {
  static const phone = AppIcons.callFill;
  static const video = AppIcons.videoFill;
  static const micOff = IconData(0xe328, fontFamily: 'PhosphorFill');
  static const speaker = IconData(0xe44a, fontFamily: 'PhosphorFill');
  static const speakerWaves = IconData(0xe44a, fontFamily: 'PhosphorRegular');
  static const headphones = IconData(0xe2a6, fontFamily: 'PhosphorFill');
  static const earpiece = IconData(0xe1e4, fontFamily: 'PhosphorRegular');
  static const speakerRow = IconData(0xe44a, fontFamily: 'PhosphorRegular');
  static const headphonesRow = IconData(0xe2a6, fontFamily: 'PhosphorRegular');
  static const chat = IconData(0xe168, fontFamily: 'PhosphorFill');
  static const minimize = IconData(0xe09e, fontFamily: 'PhosphorRegular');
  static const flip = IconData(0xe7a4, fontFamily: 'PhosphorRegular');
  static const videoOff = IconData(0xe4dc, fontFamily: 'PhosphorFill');
  static const offline = AppIcons.offline;
  static const missed = IconData(0xe3c4, fontFamily: 'PhosphorFill');
  static const check = IconData(0xe182, fontFamily: 'PhosphorRegular');
  static const back = AppIcons.chevronLeft;
  static const clip = IconData(0xe39a, fontFamily: 'PhosphorRegular');
  static const mic = AppIcons.mic;
  static const search = AppIcons.search;
  static const timer = IconData(0xe492, fontFamily: 'PhosphorRegular');
  static const shield = AppIcons.shieldCheck;
  static const callOutline = AppIcons.call;
  static const videoOutline = AppIcons.video;
}

/// "Go'shakni qo'yish" belgisi: telefon trubkasi yotiq (iPhone'dagi
/// `phone.down.fill` kabi) — Phosphor trubkasini 135° burib.
class CallV1HangUpIcon extends StatelessWidget {
  const CallV1HangUpIcon({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi * 0.75,
    child: Icon(CallV1Icons.phone, size: size, color: color),
  );
}

// ── Matn ───────────────────────────────────────────────────────────────────

abstract final class CallV1Type {
  /// Katta ism (iPhone'dagi kabi yirik, yengil).
  static TextStyle name({double size = 34, Color color = CallV1Colors.white}) => TextStyle(
    fontFamily: AppText.display,
    fontSize: size,
    height: 1.14,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.02 * size,
    color: color,
  );

  /// Ism ostidagi qator (holat, taymer).
  static TextStyle status({double alpha = 0.74, double size = 17, FontWeight weight = FontWeight.w400}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: size,
    height: 1.3,
    fontWeight: weight,
    letterSpacing: -0.2,
    color: CallV1Colors.white.withValues(alpha: alpha),
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Tugma ostidagi yozuv (katta "Qabul" / "Rad" ostida — yirikroq).
  static TextStyle label({double alpha = 0.94, double size = 13}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: size,
    height: 1.2,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
    color: CallV1Colors.white.withValues(alpha: alpha),
  );

  /// Oyna sarlavhasi (qorong'i).
  static const sheetTitle = TextStyle(
    fontFamily: AppText.display,
    fontSize: 21,
    height: 1.22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: CallV1Colors.white,
  );

  /// Oyna matni (qorong'i).
  static TextStyle sheetBody({double alpha = 0.74}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: 15,
    height: 1.42,
    fontWeight: FontWeight.w400,
    color: CallV1Colors.white.withValues(alpha: alpha),
  );

  /// Oyna tugmasi.
  static TextStyle button({Color color = CallV1Colors.white}) => TextStyle(
    fontFamily: AppText.display,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: color,
  );
}

/// "03:21", "1:02:05".
String callV1Clock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

/// "0:28" — rozilik sanog'i.
String callV1Short(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// Katta ism: ikki qatorga sig'guncha kichrayadi (34 → 24); so'z o'rtasidan
/// bo'linmaydi va "…" bilan kesilmaydi (juda uzun bo'lsa — uchinchi qator).
class CallV1Name extends StatelessWidget {
  const CallV1Name(this.name, {super.key, this.size = 34, this.min = 24});

  final String name;
  final double size;
  final double min;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final dir = Directionality.of(context);
      bool fits(double s) {
        final style = CallV1Type.name(size: s);
        for (final word in name.split(' ')) {
          final w = TextPainter(
            text: TextSpan(text: word, style: style),
            textDirection: dir,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final wide = w.width > box.maxWidth;
          w.dispose();
          if (wide) return false;
        }
        final all = TextPainter(
          text: TextSpan(text: name, style: style),
          textDirection: dir,
          textScaler: scaler,
          maxLines: 2,
          textAlign: TextAlign.center,
        )..layout(maxWidth: box.maxWidth);
        final ok = !all.didExceedMaxLines;
        all.dispose();
        return ok;
      }

      var s = size;
      while (s > min && !fits(s)) {
        s -= 1;
      }
      return Text(
        name,
        textAlign: TextAlign.center,
        style: CallV1Type.name(size: s),
      );
    },
  );
}

// ── Qurilma ramkasi (faqat ko'rinish uchun) ────────────────────────────────

/// Ko'rinish qurilmasi: o'lcham va xavfsiz hudud (status bar, uy chizig'i).
class CallV1Device {
  const CallV1Device._(this.tag, this.size, this.top, this.bottom, this.island);

  /// iPhone 15/16/17 Pro — Dynamic Island.
  static const pro = CallV1Device._('393', Size(393, 852), 59, 34, true);

  /// iPhone 12/13 mini, 11 Pro — "qosh" (notch).
  static const mini = CallV1Device._('375', Size(375, 812), 44, 34, false);

  final String tag;
  final Size size;
  final double top;
  final double bottom;
  final bool island;
}

/// Ekranni haqiqiy telefondagidek ko'rsatadi: xavfsiz hudud, status bar
/// (vaqt, signal, Wi-Fi, batareya), Dynamic Island yoki "qosh" va uy chizig'i.
/// Bular ILOVA EMAS — faqat rasm uchun ramka.
class CallV1Frame extends StatelessWidget {
  const CallV1Frame({super.key, required this.device, required this.child, this.light = false, this.time = '14:05'});

  final CallV1Device device;
  final Widget child;

  /// Yorug' sahifa (status bar va uy chizig'i to'q).
  final bool light;
  final String time;

  static const _notch = 204.0;

  /// Telefon ramkasi (prototip): Dynamic Island va qorong'i ekrandagi status bar.
  static const _island = Color(0xFF000000);
  static const _statusOnDark = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final insets = EdgeInsets.only(top: device.top, bottom: device.bottom);
    final ink = light ? AppColors.brandInk : _statusOnDark;
    return MediaQuery(
      data: mq.copyWith(padding: insets, viewPadding: insets, viewInsets: EdgeInsets.zero),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Material(type: MaterialType.transparency, child: child),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: device.top,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StatusBarPainter(color: ink, time: time, notch: !device.island),
              ),
            ),
          ),
          if (device.island)
            Positioned(
              top: 11,
              left: (device.size.width - 124) / 2,
              width: 124,
              height: 36,
              child: const DecoratedBox(
                decoration: BoxDecoration(color: _island, borderRadius: BorderRadius.all(Radius.circular(99))),
              ),
            )
          else
            Positioned(
              top: 0,
              left: (device.size.width - _notch) / 2,
              width: _notch,
              height: 30,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: _island,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
                ),
              ),
            ),
          Positioned(
            bottom: 8,
            left: (device.size.width - 136) / 2,
            width: 136,
            height: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ink.withValues(alpha: light ? 0.9 : 0.85),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Status bar: vaqt chapda, signal / Wi-Fi / batareya o'ngda.
class _StatusBarPainter extends CustomPainter {
  const _StatusBarPainter({required this.color, required this.time, required this.notch});

  final Color color;
  final String time;

  /// "Qosh"li telefon: belgilar o'ng "quloqcha"ga sig'adi.
  final bool notch;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = notch ? size.height * 0.5 - 1 : size.height * 0.5 + 1;
    final label = TextPainter(
      text: TextSpan(
        text: time,
        style: TextStyle(
          fontFamily: AppText.body,
          fontSize: notch ? 15.5 : 17,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final timeCenter = notch ? 50.0 : size.width * 0.125 + 27;
    label.paint(canvas, Offset(timeCenter - label.width / 2, cy - label.height / 2));
    label.dispose();
    final fill = Paint()..color = color;
    final k = notch ? 0.86 : 1.0;
    // Signal (4 ustun).
    var x = size.width - (notch ? 80 : 108);
    for (var i = 0; i < 4; i++) {
      final h = (4 + i * 2.6) * k;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + i * 4.6 * k, cy + 5 * k - h, 3 * k, h), const Radius.circular(1)),
        fill,
      );
    }
    // Wi-Fi (uch yoy).
    x += 23 * k;
    final wifi = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * k
      ..strokeCap = StrokeCap.round;
    final c = Offset(x + 8 * k, cy + 5 * k);
    for (final r in const [3.5, 7.5, 11.5]) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * k), -math.pi * 0.78, math.pi * 0.56, false, wifi);
    }
    canvas.drawCircle(c, 1.4 * k, fill);
    // Batareya.
    x += 23 * k;
    final faint = color.withValues(alpha: 0.4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, cy - 6 * k, 25 * k, 12 * k), Radius.circular(3.5 * k)),
      Paint()
        ..color = faint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x + 2 * k, cy - 4 * k, 17 * k, 8 * k), Radius.circular(2 * k)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x + 26.2 * k, cy - 2 * k, 1.6 * k, 4 * k), const Radius.circular(1)),
      Paint()..color = faint,
    );
  }

  @override
  bool shouldRepaint(_StatusBarPainter old) => old.color != color || old.time != time || old.notch != notch;
}

// ── Fon ────────────────────────────────────────────────────────────────────

/// Qo'ng'iroq foni: to'q ko'k → qora gradient va avatar ortida yumshoq nur.
class CallV1Background extends StatelessWidget {
  const CallV1Background({super.key, this.glowAt = const Alignment(0, -0.5), this.dim = false});

  /// Nur markazi (avatar joyi).
  final Alignment glowAt;

  /// Qo'ng'iroq tugaganda nur so'nadi.
  final bool dim;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: CallV1Colors.background,
            stops: const [0, 0.55, 1],
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: glowAt,
            radius: 0.95,
            colors: [
              CallV1Colors.glow.withValues(alpha: dim ? 0.08 : 0.3),
              CallV1Colors.glow.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    ],
  );
}

// ── Avatar ─────────────────────────────────────────────────────────────────

enum CallV1Rings {
  /// Halqasiz (qo'ng'iroq davom etmoqda).
  none,

  /// Kiruvchi: avatar atrofida yumshoq to'lqinlar (uzluksiz puls).
  pulse,

  /// Chiquvchi: ingichka halqalar — "gudok" ritmida tarqaladi.
  waves,

  /// Qayta ulanish: uzuq-uzuq halqa.
  dashed,
}

/// Katta avatar: rasm bo'lsa — rasm, bo'lmasa bosh harflar (ko'k gradient).
/// Halqalar uchun joy doim ajratiladi — holat almashganda ism sakramaydi.
class CallV1Avatar extends StatelessWidget {
  const CallV1Avatar({
    super.key,
    required this.letters,
    this.size = 120,
    this.rings = CallV1Rings.none,
    this.dim = false,
    this.reserve = true,
  });

  final String letters;
  final double size;
  final CallV1Rings rings;
  final bool dim;

  /// Halqalar uchun joy ajratilsinmi (katta ekranlar — ha; banner — yo'q).
  final bool reserve;

  static const ringBox = 1.56;

  @override
  Widget build(BuildContext context) {
    final box = reserve ? size * ringBox : size;
    final face = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dim ? CallV1Colors.avatarDim : CallV1Colors.avatar,
        ),
        boxShadow: dim || size < 60
            ? null
            : [
                BoxShadow(
                  color: AppColors.dark.primary.withValues(alpha: 0.42),
                  blurRadius: 36,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Text(
        letters,
        style: TextStyle(
          fontFamily: AppText.display,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.02 * size,
          color: CallV1Colors.white.withValues(alpha: dim ? 0.82 : 1),
        ),
      ),
    );
    return SizedBox.square(
      dimension: box,
      child: CustomPaint(
        painter: _RingsPainter(rings: rings, avatar: size),
        child: Center(child: face),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({required this.rings, required this.avatar});

  final CallV1Rings rings;
  final double avatar;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = avatar / 2;
    switch (rings) {
      case CallV1Rings.none:
        return;
      case CallV1Rings.pulse:
        // Animatsiyaning bir kadri: ikki to'lqin turli bosqichda.
        for (final (k, a) in const [(1.27, 0.14), (1.52, 0.06)]) {
          canvas.drawCircle(c, r * k, Paint()..color = CallV1Colors.white.withValues(alpha: a));
        }
      case CallV1Rings.waves:
        for (final (k, a) in const [(1.17, 0.36), (1.35, 0.2), (1.53, 0.08)]) {
          canvas.drawCircle(
            c,
            r * k,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = CallV1Colors.white.withValues(alpha: a),
          );
        }
      case CallV1Rings.dashed:
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = CallV1Colors.white.withValues(alpha: 0.4);
        const n = 30;
        final rr = r * 1.17;
        for (var i = 0; i < n; i++) {
          final a0 = i * 2 * math.pi / n;
          canvas.drawArc(Rect.fromCircle(center: c, radius: rr), a0, 2 * math.pi / n * 0.42, false, paint);
        }
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.rings != rings || old.avatar != avatar;
}

// ── Brend qatori ───────────────────────────────────────────────────────────

/// "[TH] Tezkor Himoya · audio qo'ng'iroq": kichik logo matn bilan bir oqimda
/// (ikki qatorga o'tsa ham logo matn yonida qoladi).
class CallV1KindLine extends StatelessWidget {
  const CallV1KindLine({super.key, required this.text, this.style, this.align = TextAlign.center});

  final String text;
  final TextStyle? style;

  /// Katta ekranda — o'rtada, banner va kartada — chapdan.
  final TextAlign align;

  /// Logo eni (matn o'lchami bo'yicha) — joyni oldindan hisoblash uchun.
  static double logoWidth(double fontSize) => fontSize * 1.1 * 460 / 512 + 7;

  @override
  Widget build(BuildContext context) {
    final s = style ?? CallV1Type.status(alpha: 0.78, size: 16);
    final h = (s.fontSize ?? 16) * 1.1;
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 7),
              child: Image.asset('assets/images/logo/mark_dark.png', height: h),
            ),
          ),
          TextSpan(text: text),
        ],
      ),
      textAlign: align,
      style: s,
    );
  }
}

// ── Dumaloq tugma ──────────────────────────────────────────────────────────

enum CallV1Kind {
  /// Oq-shaffof "shisha".
  glass,

  /// Yoqilgan holat (oq doira, qora belgi) — iPhone'dagidek.
  selected,

  /// Yashil — qabul qilish.
  accept,

  /// Qizil — rad etish / tugatish.
  decline,

  /// Nofaol (qo'ng'iroq tugagan): kulrang.
  off,
}

/// Dumaloq tugma va ostida yozuv (yozuv kesilmaydi — sig'masa kichrayadi).
class CallV1RoundButton extends StatelessWidget {
  const CallV1RoundButton({
    super.key,
    required this.label,
    this.icon,
    this.glyph,
    this.kind = CallV1Kind.glass,
    this.size = 72,
    this.iconSize,
    this.labelWidth,
    this.dim = false,
    this.showLabel = true,
  });

  final String label;
  final IconData? icon;

  /// [icon] o'rniga maxsus belgi (masalan, yotiq trubka).
  final Widget? glyph;
  final CallV1Kind kind;
  final double size;
  final double? iconSize;
  final double? labelWidth;

  /// Butun tugma xira (qo'ng'iroq tugagan).
  final bool dim;

  /// Video paneldagi kabi faqat belgi (yozuv — ekran o'quvchi uchun).
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      CallV1Kind.glass => (CallV1Colors.glass, CallV1Colors.white),
      CallV1Kind.selected => (CallV1Colors.white, CallV1Colors.ink),
      CallV1Kind.accept => (CallV1Colors.accept, CallV1Colors.white),
      CallV1Kind.decline => (CallV1Colors.decline, CallV1Colors.white),
      CallV1Kind.off => (CallV1Colors.white.withValues(alpha: 0.18), CallV1Colors.white.withValues(alpha: 0.7)),
    };
    final colored = kind == CallV1Kind.accept || kind == CallV1Kind.decline;
    final iSize = iconSize ?? size * 0.4;
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: kind == CallV1Kind.glass
            ? Border.all(color: CallV1Colors.white.withValues(alpha: 0.08), width: 0.8)
            : null,
        boxShadow: colored && !dim
            ? [BoxShadow(color: bg.withValues(alpha: 0.36), blurRadius: 22, offset: const Offset(0, 8))]
            : null,
      ),
      child: ExcludeSemantics(
        child: glyph ?? Icon(icon, size: iSize, color: fg),
      ),
    );
    return Opacity(
      opacity: dim ? 0.36 : 1,
      child: Semantics(
        button: true,
        label: label,
        selected: kind == CallV1Kind.selected,
        child: !showLabel
            ? circle
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  circle,
                  const SizedBox(height: 8),
                  SizedBox(
                    width: labelWidth ?? size + 32,
                    child: ExcludeSemantics(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: CallV1Type.label(size: size >= 76 ? 15 : 13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Qo'ng'iroq boshqaruvi uchun bitta katak.
class CallV1Control {
  const CallV1Control(this.label, {this.icon, this.glyph, this.kind = CallV1Kind.glass});

  final String label;
  final IconData? icon;
  final Widget? glyph;
  final CallV1Kind kind;
}

/// iPhone'dagidek 2 × 3 katak: tepada uchta, pastda o'rtada qizil "Tugatish".
class CallV1Grid extends StatelessWidget {
  const CallV1Grid({super.key, required this.top, required this.bottom, this.dim = false});

  final List<CallV1Control> top;
  final List<CallV1Control> bottom;

  /// Qo'ng'iroq tugagan — hammasi xira.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    Widget row(List<CallV1Control> cells) => Row(
      children: [
        for (final c in cells)
          Expanded(
            child: Center(
              child: LayoutBuilder(
                builder: (context, box) => CallV1RoundButton(
                  label: c.label,
                  icon: c.icon,
                  glyph: c.glyph,
                  kind: c.kind,
                  size: 74,
                  iconSize: 30,
                  labelWidth: box.maxWidth - 6,
                  dim: dim,
                ),
              ),
            ),
          ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(mainAxisSize: MainAxisSize.min, children: [row(top), const SizedBox(height: 22), row(bottom)]),
    );
  }
}

// ── Kapsula (tepada) ───────────────────────────────────────────────────────

/// Tepadagi kichik kapsula: "● Yozib olinmoqda" va h.k.
class CallV1Pill extends StatelessWidget {
  const CallV1Pill({super.key, required this.text, this.dot, this.icon});

  final String text;

  /// Chapdagi nuqta rangi (yozib olish — qizil).
  final Color? dot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: CallV1Colors.black.withValues(alpha: 0.34),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: CallV1Colors.white.withValues(alpha: 0.12), width: 0.8),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(11, 6, 13, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null)
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dot,
                boxShadow: [BoxShadow(color: dot!.withValues(alpha: 0.7), blurRadius: 8)],
              ),
            ),
          if (icon != null) Icon(icon, size: 15, color: CallV1Colors.white),
          const SizedBox(width: 7),
          Text(
            text,
            style: const TextStyle(
              fontFamily: AppText.body,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: CallV1Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    ),
  );
}

// ── Rasm bo'lagi ───────────────────────────────────────────────────────────

/// Rasmning [src] bo'lagini (manba piksellarida) qutini to'liq to'ldirib
/// ko'rsatadi — video kadri o'rniga (ko'rinish uchun).
class CallV1Crop extends StatelessWidget {
  const CallV1Crop({super.key, required this.asset, required this.imageSize, required this.src});

  final String asset;
  final Size imageSize;
  final Rect src;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth;
      final h = box.maxHeight;
      final s = math.max(w / src.width, h / src.height);
      final left = -(src.center.dx * s - w / 2);
      final top = -(src.center.dy * s - h / 2);
      return ClipRect(
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: left,
              top: top,
              width: imageSize.width * s,
              height: imageSize.height * s,
              child: Image.asset(asset, fit: BoxFit.fill, filterQuality: FilterQuality.high),
            ),
          ],
        ),
      );
    },
  );
}

// ── Oyna ───────────────────────────────────────────────────────────────────

/// Qorong'i pastki oyna (suzib turadi, iPhone'dagi kabi chetlardan joy):
/// orqasi xiralashadi, tepada tutqich.
class CallV1Sheet extends StatelessWidget {
  const CallV1Sheet({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(22, 10, 22, 22)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: CallV1Colors.black.withValues(alpha: 0.42)),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, 0, 8, math.max(8, bottom - 18)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: CallV1Colors.sheet,
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: CallV1Colors.white.withValues(alpha: 0.07), width: 0.8),
                boxShadow: [BoxShadow(color: CallV1Colors.black.withValues(alpha: 0.4), blurRadius: 30)],
              ),
              child: Padding(
                padding: padding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 5,
                        decoration: BoxDecoration(
                          color: CallV1Colors.white.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Oynadagi tugma: asosiy — ko'k, ikkinchi darajali — "shisha".
class CallV1SheetButton extends StatelessWidget {
  const CallV1SheetButton({super.key, required this.label, this.primary = false});

  final String label;
  final bool primary;

  static const _padding = 14.0;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Container(
      constraints: const BoxConstraints(minHeight: 54),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: _padding, vertical: 10),
      decoration: BoxDecoration(
        color: primary ? AppColors.dark.primary : CallV1Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(label, textAlign: TextAlign.center, style: CallV1Type.button()),
    ),
  );
}

/// Ikki tugma ("yo'q" va "ha"): sig'sa — yonma-yon, teng; sig'masa (katta
/// matn, uzun tarjima) — ustma-ust, to'liq enli, asosiysi tepada.
class CallV1SheetActions extends StatelessWidget {
  const CallV1SheetActions({super.key, required this.no, required this.yes});

  final String no;
  final String yes;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 10.0;
      final half = (box.maxWidth - gap) / 2 - CallV1SheetButton._padding * 2;
      final scaler = MediaQuery.textScalerOf(context);
      bool fits(String label) {
        final tp = TextPainter(
          text: TextSpan(text: label, style: CallV1Type.button()),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        final ok = tp.width <= half;
        tp.dispose();
        return ok;
      }

      if (fits(no) && fits(yes)) {
        return Row(
          children: [
            Expanded(child: CallV1SheetButton(label: no)),
            const SizedBox(width: gap),
            Expanded(child: CallV1SheetButton(label: yes, primary: true)),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CallV1SheetButton(label: yes, primary: true),
          const SizedBox(height: gap),
          CallV1SheetButton(label: no),
        ],
      );
    },
  );
}

/// Kapsula tugma (banner, ikkinchi qo'ng'iroq): rangli fon, oq belgi va
/// yozuv; [sub] — ostida kichik izoh ("hozirgisi tugaydi").
class CallV1PillButton extends StatelessWidget {
  const CallV1PillButton({super.key, required this.label, required this.color, required this.glyph, this.sub});

  final String label;
  final String? sub;
  final Color color;
  final Widget glyph;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(child: glyph),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, textAlign: TextAlign.center, style: CallV1Type.button().copyWith(fontSize: 15.5)),
                if (sub != null)
                  Text(sub!, textAlign: TextAlign.center, style: CallV1Type.status(alpha: 0.86, size: 12.5)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
