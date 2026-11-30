import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/smooth_size.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_items.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_label.dart';

/// Ro'yxatdan o'tishdagi yagona rozilik.
///
/// Ko'rinishi foydalanuvchi namunasi bo'yicha (2026-11-14): chapda
/// animatsiyali katakcha, o'ngda qalin sarlavha ("Shartlarga roziman") va
/// ostida kulrang matn. Matndagi hujjat nomlarining tagiga chizilgan:
/// bosilsa, hujjat pastdan chiqadigan oynada ochiladi ([onOpenDoc]).
/// Matnning qolgan qismi bosilsa, katakcha almashadi.
///
/// Oferta, cookie va masofaviy yordam qoidalari matnda
/// bitta "Foydalanish shartlari" havolasi (2026-11-18, foydalanuvchi qarori):
/// bosilsa, to'rttasi bitta oynada ochiladi ([onOpenTerms]). Yosh tasdig'i
/// yo'q — mobil ilovada yosh cheklovi yo'q.
///
/// Bitta belgi rol uchun hamma joriy hujjatni qamraydi. Backendga baribir
/// har hujjat alohida yoziladi (rozilik navbati,
/// `POST /legal/consents/{id}/accept`) — bu faqat ko'rinish.
///
/// [notice] — belgi nega olinganini aytuvchi izoh (masalan, advokat yoki
/// yurist tanlanganda "Foydalanish shartlari"ga ularning hujjatlari qo'shildi):
/// katakcha ostida ko'k matn, faqat belgi yo'q va xato bo'lmaganda.
class RegisterConsent extends StatefulWidget {
  const RegisterConsent({
    super.key,
    required this.docs,
    required this.value,
    required this.onChanged,
    required this.onOpenDoc,
    required this.onOpenTerms,
    this.loading = false,
    this.onRetry,
    this.errorText,
    this.notice,
  });

  final List<ConsentDoc> docs;
  final bool value;

  /// null — bosib bo'lmaydi (hujjatlar yuklanmoqda).
  final ValueChanged<bool>? onChanged;

  /// Hujjat nomi bosildi.
  final ValueChanged<ConsentDoc> onOpenDoc;

  /// "Foydalanish shartlari" bosildi (guruhdagi hujjatlar).
  final ValueChanged<List<ConsentDoc>> onOpenTerms;

  /// Hujjatlar ro'yxati yuklanmoqda.
  final bool loading;

  /// Ro'yxatni yuklab bo'lmadi: "Qayta urinish" ko'rsatiladi.
  final VoidCallback? onRetry;

  /// Belgilanmasdan davom etishga urinilgan.
  final String? errorText;

  /// Ma'lumot izohi (xato emas). Xato bo'lsa — xato matni ustun.
  final String? notice;

  @override
  State<RegisterConsent> createState() => _RegisterConsentState();
}

class _RegisterConsentState extends State<RegisterConsent> {
  /// Katakcha (22) + oraliq (11): xato matni sarlavha bilan bir chiziqda.
  static const _indent = 33.0;

  /// Har build'da qayta yaratiladi (hujjatlar ro'yxati o'zgarishi mumkin).
  final _links = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _disposeLinks();
    super.dispose();
  }

  void _disposeLinks() {
    for (final r in _links) {
      r.dispose();
    }
    _links.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final error = widget.errorText != null && !widget.value;
    final notice = !error && !widget.value ? widget.notice : null;
    final d = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200);
    final body = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TickCheckbox(
          value: widget.value,
          onChanged: widget.onChanged,
          error: error,
          label: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedDefaultTextStyle(
                duration: d,
                style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                  color: error ? cs.error : cs.onSurface,
                ),
                child: Text(l.authConsentTitle),
              ),
              const SizedBox(height: 4),
              if (widget.loading) _loading(l, body) else Text.rich(_text(l, theme), style: body),
            ],
          ),
        ),
        if (widget.onRetry != null && !widget.loading)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: _indent),
            child: Row(
              children: [
                Expanded(
                  child: Text(l.legalLoadError, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
                ),
                TextButton(onPressed: widget.onRetry, child: Text(l.commonRetry)),
              ],
            ),
          ),
        SmoothSize(
          duration: const Duration(milliseconds: 200),
          child: error
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(start: _indent, bottom: 4),
                  child: Text(widget.errorText!, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
                )
              : notice != null
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(start: _indent, bottom: 4),
                  child: Semantics(
                    liveRegion: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(AppIcons.info, size: 16, color: cs.primary),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(notice, style: theme.textTheme.bodySmall?.copyWith(color: cs.primary)),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  /// "Foydalanish shartlari, Maxfiylik siyosati va … bilan tanishib chiqdim
  /// va ularga roziman."
  TextSpan _text(AppLocalizations l, ThemeData theme) {
    _disposeLinks();
    final cs = theme.colorScheme;
    final link = TextStyle(
      color: cs.primary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: cs.primary.withValues(alpha: 0.55),
    );
    // Shablondagi {docs} o'rni: hujjat nomlari alohida (bosiladigan) bo'laklar.
    const mark = '\u0000';
    final parts = l.authConsentText(mark).split(mark);
    final items = LegalItem.of(widget.docs);
    final spans = <InlineSpan>[TextSpan(text: parts.first)];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) spans.add(TextSpan(text: i == items.length - 1 ? l.authConsentAnd : ', '));
      final (title, open) = switch (items[i]) {
        LegalDocItem(:final doc) => (legalDocTitle(l, doc), () => widget.onOpenDoc(doc)),
        LegalTermsItem(:final docs) => (l.legalDocTerms, () => widget.onOpenTerms(docs)),
      };
      final tap = TapGestureRecognizer()..onTap = open;
      _links.add(tap);
      spans.add(TextSpan(text: title, style: link, recognizer: tap));
    }
    if (parts.length > 1) spans.add(TextSpan(text: parts.sublist(1).join()));
    return TextSpan(children: spans);
  }

  Widget _loading(AppLocalizations l, TextStyle? style) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: 8),
        // Katta matnda o'raladi (toshib ketmaydi).
        Flexible(child: Text(l.authConsentDocsLoading, style: style)),
      ],
    ),
  );
}
