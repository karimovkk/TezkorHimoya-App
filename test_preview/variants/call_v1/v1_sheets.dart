// Qo'ng'iroq ekranlari — v1 prototipi: qo'ng'iroq ustidagi oynalar.
//
//   * [CallV1RouteSheet] — "Ovoz qayerdan chiqsin?" (Telefon / Karnay /
//     quloqchin); Bluetooth quloqchin ulanganda "Karnay" tugmasi "Ovoz" bo'ladi
//     va shu oynani ochadi (iPhone'dagi "audio" menyusi kabi);
//   * [CallV1ConsentSheet] — yozib olishga rozilik: mijozga "Advokat suhbatni
//     yozib olmoqchi — Roziman / Rozi emasman" (egasi so'ragan) va advokatga
//     "Mijoz suhbatni yozib olmoqchi — Ruxsat berish / Rad etish" (web
//     shartnomasidagi oqim: `recording-request` → `recording-permission`).
import 'package:material_ui/material_ui.dart';

import 'v1_data.dart';
import 'v1_kit.dart';
import 'v1_text.dart';

class CallV1RouteSheet extends StatelessWidget {
  const CallV1RouteSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final rows = [
      (CallV1Icons.earpiece, t.routePhone, false),
      (CallV1Icons.speakerRow, t.routeSpeaker, false),
      (CallV1Icons.headphonesRow, CallV1Data.headset, true),
    ];
    return CallV1Sheet(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Text(t.routeTitle, textAlign: TextAlign.center, style: CallV1Type.sheetTitle.copyWith(fontSize: 18)),
          ),
          for (final (i, (icon, label, on)) in rows.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: 56),
                child: Divider(height: 1, thickness: 0.6, color: CallV1Colors.white.withValues(alpha: 0.1)),
              ),
            Semantics(
              button: true,
              selected: on,
              child: SizedBox(
                height: 58,
                child: Row(
                  children: [
                    SizedBox(width: 56, child: Icon(icon, size: 26, color: CallV1Colors.white)),
                    Expanded(
                      child: Text(
                        label,
                        style: CallV1Type.status(alpha: 1, size: 17, weight: on ? FontWeight.w600 : FontWeight.w400),
                      ),
                    ),
                    if (on)
                      Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Icon(CallV1Icons.check, size: 22, color: CallV1Colors.blueOnDark),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Yozib olish belgisi: oq halqa va qizil nuqta (fonsiz).
class CallV1RecGlyph extends StatelessWidget {
  const CallV1RecGlyph({super.key, this.size = 46});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: CallV1Colors.white.withValues(alpha: 0.9), width: size * 0.07),
    ),
    child: Container(
      width: size * 0.5,
      height: size * 0.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CallV1Colors.rec,
        boxShadow: [BoxShadow(color: CallV1Colors.rec.withValues(alpha: 0.6), blurRadius: 14)],
      ),
    ),
  );
}

class CallV1ConsentSheet extends StatelessWidget {
  const CallV1ConsentSheet({super.key, this.lawyer = false});

  /// Advokat tomoni (mijoz so'radi).
  final bool lawyer;

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final left = lawyer ? CallV1Data.askLeft : CallV1Data.consentLeft;
    return CallV1Sheet(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          const Center(child: CallV1RecGlyph()),
          const SizedBox(height: 16),
          Text(lawyer ? t.askTitle : t.consentTitle, textAlign: TextAlign.center, style: CallV1Type.sheetTitle),
          const SizedBox(height: 8),
          Text(lawyer ? t.askBody : t.consentBody, textAlign: TextAlign.center, style: CallV1Type.sheetBody()),
          const SizedBox(height: 22),
          CallV1SheetActions(no: lawyer ? t.askDeny : t.consentNo, yes: lawyer ? t.askAllow : t.consentYes),
          const SizedBox(height: 14),
          Text(
            t.waiting(callV1Short(left)),
            textAlign: TextAlign.center,
            style: CallV1Type.status(alpha: 0.5, size: 13.5),
          ),
        ],
      ),
    );
  }
}

/// "Xabar" bosilganda: tayyor qisqa javoblar (iPhone'dagi "Respond with
/// Text" kabi). Tanlansa — qo'ng'iroq rad etiladi va xabar shu chatga boradi;
/// "Boshqa xabar…" — chat ochiladi, yozish maydoni tayyor.
class CallV1QuickReplySheet extends StatelessWidget {
  const CallV1QuickReplySheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = CallV1Text.of(context);
    final rows = [...t.replies, t.replyCustom];
    return CallV1Sheet(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
            child: Text(t.replyTitle, textAlign: TextAlign.center, style: CallV1Type.sheetTitle.copyWith(fontSize: 18)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              t.replyHint,
              textAlign: TextAlign.center,
              style: CallV1Type.sheetBody(alpha: 0.6).copyWith(fontSize: 13.5),
            ),
          ),
          for (final (i, text) in rows.indexed) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Divider(height: 1, thickness: 0.6, color: CallV1Colors.white.withValues(alpha: 0.1)),
            ),
            Semantics(
              button: true,
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text(
                  text,
                  style: CallV1Type.status(alpha: 1, size: 16.5).copyWith(
                    color: i == rows.length - 1 ? CallV1Colors.blueOnDark : CallV1Colors.white,
                    fontWeight: i == rows.length - 1 ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
