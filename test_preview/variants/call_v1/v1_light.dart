// Qo'ng'iroq ekranlari — v1 prototipi: ilovaning yorug' sahifalaridagi
// qo'ng'iroq bo'laklari.
//
//   * [CallV1Banner] — ilova ochiq, boshqa sahifada turganda kiruvchi
//     qo'ng'iroq: tepada ixcham qora kapsula (avatar, ism, turi, qizil va
//     yashil doira; ism sig'masa — tugmalar ostida, nomi bilan); bosilsa —
//     to'liq ekran;
//   * [CallV1CallCard] — chatdagi qo'ng'iroq: javobsiz ("Javobsiz qo'ng'iroq ·
//     14:05" va "Qayta qo'ng'iroq") va bo'lib o'tgan ("Audio qo'ng'iroq ·
//     12 daqiqa");
//   * [CallV1BackPill] — kichraytirilgan qo'ng'iroq: "Qo'ng'iroqqa qaytish ·
//     03:21" (sahifalar ustida).
//
// Ostidagi sahifalar ([CallV1ChatList], [CallV1ChatRoom]) — faqat fon uchun
// soddalashtirilgan nusxa (ilovadagi chat ranglari va o'lchamlari bilan).
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';

import 'v1_data.dart';
import 'v1_kit.dart';
import 'v1_text.dart';

const _cs = CallV1Colors.card;

TextStyle _ui(double size, {FontWeight weight = FontWeight.w400, Color color = CallV1Colors.ink, double? height}) =>
    TextStyle(fontFamily: AppText.body, fontSize: size, fontWeight: weight, color: color, height: height);

/// Kichik bosh harfli avatar (yorug' sahifada — och ko'k doira, ko'k harflar).
class _LightAvatar extends StatelessWidget {
  const _LightAvatar(this.letters, {this.size = 50});

  final String letters;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, color: _cs.primaryContainer),
    child: Text(
      letters,
      style: TextStyle(
        fontFamily: AppText.display,
        fontSize: size * 0.36,
        fontWeight: FontWeight.w600,
        color: _cs.primary,
      ),
    ),
  );
}

// ── Ilova ichidagi banner ──────────────────────────────────────────────────

class CallV1Banner extends StatelessWidget {
  const CallV1Banner({
    super.key,
    this.video = false,
    this.name = CallV1Data.lawyer,
    this.letters = CallV1Data.lawyerLetters,
  });

  final bool video;
  final String name;
  final String letters;

  static const _avatar = 50.0;
  static const _button = 48.0;
  static const _nameStyle = TextStyle(
    fontFamily: AppText.display,
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: CallV1Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final kind = t.bannerKind(video: video);
    final kindStyle = CallV1Type.status(alpha: 0.66, size: 13.5);
    final acceptGlyph = Icon(video ? CallV1Icons.video : CallV1Icons.phone, size: 24, color: CallV1Colors.white);
    const declineGlyph = CallV1HangUpIcon(size: 24, color: CallV1Colors.white);
    Widget round(Color bg, Widget glyph, String label) => Semantics(
      button: true,
      label: label,
      child: Container(
        width: _button,
        height: _button,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
        child: glyph,
      ),
    );
    Widget texts() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, style: _nameStyle),
        const SizedBox(height: 2),
        CallV1KindLine(text: kind, align: TextAlign.start, style: kindStyle),
      ],
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CallV1Colors.banner,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(color: CallV1Colors.black.withValues(alpha: 0.28), blurRadius: 26, offset: const Offset(0, 10)),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            // Ism va turi bir qatorga sig'sa — iPhone'dagidek bitta qator;
            // sig'masa (tor ekran, katta matn) — tugmalar ostida, nomi bilan.
            final textWidth = box.maxWidth - _avatar - 12 - 8 - _button * 2 - 12;
            final scaler = MediaQuery.textScalerOf(context);
            double width(String s, TextStyle style) {
              final tp = TextPainter(
                text: TextSpan(text: s, style: style),
                textDirection: Directionality.of(context),
                textScaler: scaler,
                maxLines: 1,
              )..layout();
              final w = tp.width;
              tp.dispose();
              return w;
            }

            final oneRow =
                width(name, _nameStyle) <= textWidth &&
                width(kind, kindStyle) + CallV1KindLine.logoWidth(scaler.scale(13.5)) <= textWidth;
            if (oneRow) {
              return Row(
                children: [
                  CallV1Avatar(letters: letters, size: _avatar, reserve: false),
                  const SizedBox(width: 12),
                  Expanded(child: texts()),
                  const SizedBox(width: 8),
                  round(CallV1Colors.decline, declineGlyph, t.decline),
                  const SizedBox(width: 12),
                  round(CallV1Colors.accept, acceptGlyph, t.accept),
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    CallV1Avatar(letters: letters, size: 44, reserve: false),
                    const SizedBox(width: 12),
                    Expanded(child: texts()),
                  ],
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: CallV1PillButton(label: t.decline, color: CallV1Colors.decline, glyph: declineGlyph),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CallV1PillButton(label: t.accept, color: CallV1Colors.accept, glyph: acceptGlyph),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Chatlar ro'yxati (banner va kapsula ostidagi sahifa) ───────────────────

class CallV1ChatList extends StatelessWidget {
  const CallV1ChatList({super.key, this.banner, this.pill});

  /// Ustida — kiruvchi qo'ng'iroq banneri.
  final Widget? banner;

  /// Tepada — kichraytirilgan qo'ng'iroq kapsulasi.
  final Widget? pill;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final pad = MediaQuery.paddingOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: CallV1Colors.page,
          child: Padding(
            padding: EdgeInsets.only(top: pad.top),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pill != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                    child: Center(child: pill),
                  ),
                const SizedBox(
                  height: 44,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SizedBox(width: 48, child: Icon(CallV1Icons.back, size: 24, color: CallV1Colors.ink)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    t.chatsTitle,
                    style: _ui(30, weight: FontWeight.w700).copyWith(fontFamily: AppText.display, letterSpacing: -0.5),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(color: _cs.surface, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Icon(CallV1Icons.search, size: 20, color: _cs.onSurfaceVariant),
                        const SizedBox(width: 8),
                        Text(t.search, style: _ui(15.5, color: _cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: _cs.surface, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      for (final (i, (name, letters, text, time, unread)) in CallV1Data.chats.indexed) ...[
                        if (i > 0) Divider(height: 1, thickness: 0.6, indent: 78, color: _cs.outlineVariant),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: Row(
                            children: [
                              _LightAvatar(letters),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _ui(16, weight: FontWeight.w600),
                                          ),
                                        ),
                                        Text(time, style: _ui(12.5, color: _cs.onSurfaceVariant)),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            text,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _ui(14, color: _cs.onSurfaceVariant),
                                          ),
                                        ),
                                        if (unread > 0)
                                          Container(
                                            width: 20,
                                            height: 20,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(shape: BoxShape.circle, color: _cs.primary),
                                            child: Text(
                                              '$unread',
                                              style: _ui(11.5, weight: FontWeight.w600, color: _cs.onPrimary),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (banner != null) Positioned(top: pad.top + 4, left: 8, right: 8, child: banner!),
      ],
    );
  }
}

// ── Chatdagi qo'ng'iroq ────────────────────────────────────────────────────

/// Chatdagi qo'ng'iroq — suhbatdosh tomonida (chapda) oq kartochka.
/// Javobsiz: qizil belgi, "Javobsiz qo'ng'iroq", "Audio qo'ng'iroq · 14:05"
/// va pastda to'liq enli "Qayta qo'ng'iroq" (48 pt). Bo'lib o'tgan: ko'k
/// belgi, "Audio qo'ng'iroq", "12 daqiqa · 18:40" (bosilsa — qayta qo'ng'iroq).
class CallV1CallCard extends StatelessWidget {
  const CallV1CallCard({
    super.key,
    this.missed = true,
    this.video = false,
    this.at = CallV1Data.missedAt,
    this.minutes,
  });

  final bool missed;
  final bool video;
  final String at;

  /// Bo'lib o'tgan qo'ng'iroq davomiyligi (daqiqa).
  final int? minutes;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    const big = Radius.circular(18);
    final title = missed ? t.missed : t.bannerKind(video: video);
    final sub = missed ? '${t.bannerKind(video: video)} · $at' : '${t.minutes(minutes ?? 0)} · $at';
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 270),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _cs.surface,
          borderRadius: const BorderRadiusDirectional.only(
            topStart: big,
            topEnd: big,
            bottomEnd: big,
            bottomStart: Radius.circular(6),
          ),
          boxShadow: [BoxShadow(color: _cs.shadow.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(14, 12, 18, missed ? 10 : 12),
                child: Row(
                  children: [
                    Icon(
                      missed ? CallV1Icons.missed : (video ? CallV1Icons.video : CallV1Icons.phone),
                      size: 24,
                      color: missed ? CallV1Colors.rec : _cs.primary,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: _ui(15.5, weight: FontWeight.w600)),
                          const SizedBox(height: 1),
                          Text(sub, style: _ui(13, color: _cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (missed) ...[
                Divider(height: 1, thickness: 0.6, color: _cs.outlineVariant),
                Semantics(
                  button: true,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CallV1Icons.phone, size: 19, color: _cs.primary),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            t.callBack,
                            style: _ui(15.5, weight: FontWeight.w600, color: _cs.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Kichraytirilgan qo'ng'iroq: sahifa tepasida qora kapsula — yashil trubka,
/// "Qo'ng'iroqqa qaytish · 03:21" (bosilsa — qo'ng'iroq ekrani).
class CallV1BackPill extends StatelessWidget {
  const CallV1BackPill({super.key, this.elapsed = CallV1Data.minimized});

  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    return Semantics(
      button: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: CallV1Colors.banner,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: CallV1Colors.black.withValues(alpha: 0.22), blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CallV1Icons.phone, size: 18, color: CallV1Colors.accept),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                t.backToCall(callV1Clock(elapsed)),
                style: _ui(
                  15,
                  weight: FontWeight.w600,
                  color: CallV1Colors.white,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Chat xonasi ────────────────────────────────────────────────────────────

class CallV1ChatRoom extends StatelessWidget {
  const CallV1ChatRoom({super.key});

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final pad = MediaQuery.paddingOf(context);
    const big = Radius.circular(18);
    const small = Radius.circular(6);
    Widget day(String text) => Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: _cs.surfaceContainerHigh.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          text,
          style: _ui(12, weight: FontWeight.w600, color: _cs.onSurfaceVariant),
        ),
      ),
    );
    Widget bubble(String text, String time, {required bool mine}) {
      final fg = mine ? _cs.onPrimary : _cs.onSurface;
      final muted = mine ? _cs.onPrimary.withValues(alpha: 0.75) : _cs.onSurfaceVariant;
      return Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
            decoration: BoxDecoration(
              color: mine ? _cs.primary : _cs.surface,
              borderRadius: mine
                  ? const BorderRadius.only(topLeft: big, bottomLeft: big, topRight: big, bottomRight: small)
                  : const BorderRadius.only(topLeft: big, bottomLeft: small, topRight: big, bottomRight: big),
              boxShadow: mine
                  ? null
                  : [BoxShadow(color: _cs.shadow.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(text, style: _ui(15.5, color: fg, height: 1.38)),
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: _ui(11, weight: FontWeight.w500, color: muted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ColoredBox(
      color: CallV1Colors.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sarlavha: orqaga, avatar, ism va mavzu, qo'ng'iroq tugmalari.
          Container(
            color: _cs.surface,
            padding: EdgeInsets.only(top: pad.top),
            child: Column(
              children: [
                SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      const SizedBox(width: 44, child: Icon(CallV1Icons.back, size: 24, color: CallV1Colors.ink)),
                      const _LightAvatar(CallV1Data.lawyerLetters, size: 40),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              CallV1Data.lawyer,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _ui(16.5, weight: FontWeight.w700).copyWith(fontFamily: AppText.display),
                            ),
                            Row(
                              children: [
                                Icon(CallV1Icons.shield, size: 13, color: _cs.primary),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    CallV1Data.chatSubject,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _ui(12.5, color: _cs.onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 44, child: Icon(CallV1Icons.callOutline, size: 24, color: _cs.primary)),
                      SizedBox(width: 48, child: Icon(CallV1Icons.videoOutline, size: 26, color: _cs.primary)),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 0.6, color: _cs.outlineVariant),
              ],
            ),
          ),
          // Xabarlar pastdan (chat kabi): sig'masa — tepasi ekrandan chiqadi.
          Expanded(
            child: SingleChildScrollView(
              reverse: true,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  day(t.yesterday),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: CallV1CallCard(missed: false, minutes: 12, at: CallV1Data.pastCallAt),
                  ),
                  const SizedBox(height: 18),
                  day(t.today),
                  const SizedBox(height: 12),
                  bubble(CallV1Data.myText, CallV1Data.myAt, mine: true),
                  const SizedBox(height: 10),
                  bubble(CallV1Data.lawyerText, CallV1Data.lawyerAt, mine: false),
                  const SizedBox(height: 10),
                  const Align(alignment: Alignment.centerLeft, child: CallV1CallCard()),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          // Yozish maydoni.
          Container(
            color: _cs.surface,
            padding: EdgeInsets.fromLTRB(4, 8, 4, 8 + pad.bottom),
            child: Row(
              children: [
                SizedBox(width: 44, child: Icon(CallV1Icons.clip, size: 24, color: _cs.onSurfaceVariant)),
                Expanded(
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(color: _cs.surfaceContainer, borderRadius: BorderRadius.circular(21)),
                    child: Text(t.composerHint, style: _ui(15.5, color: _cs.onSurfaceVariant)),
                  ),
                ),
                SizedBox(width: 48, child: Icon(CallV1Icons.mic, size: 24, color: _cs.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
