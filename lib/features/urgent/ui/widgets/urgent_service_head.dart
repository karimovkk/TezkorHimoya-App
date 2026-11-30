import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';

/// Xizmat sahifasining boshi (egasi tasdiqlagan xizmat sahifasi uslubi —
/// `service_detail_*.png`, 2026-11-21 v3): chapda xizmatning bir rangli glifi
/// (fonsiz — Xizmatlar tabi va "Tezkor navbatchi advokat" sahifasidagi karta
/// bilan bir belgi), o'ngda qalin nom va ostida bitta gap — nima olasiz.
///
/// - Nom hech qachon kesilmaydi: eng uzun so'z sig'masa shrift biroz
///   kichrayadi; kirill chiziqchali so'z ("Экспресс-видеоконсультация")
///   chiziqchadan keyin bo'linadi ([HyphenWrapText]). To'rt va undan ko'p so'zli
///   nomda oxirgi ikki so'z birga turadi — ikkinchi qatorda yolg'iz "advokat"
///   qolmaydi ("Ikkinchi fikr —" / "yakka advokat").
/// - Tor ekranda (< [stackBelow]) yoki katta matnda glif nom ustiga chiqadi —
///   nom butun enni oladi.
/// - [note] — nom ostidagi tinch izoh (guruh: qulf va "oldin xizmat olgan
///   mijozlarga ochiq"); '' — yo'q.
///
/// Nom — sahifa nomi ham (ekran o'quvchi sahifa ochilganda o'qiydi).
class UrgentServiceHead extends StatelessWidget {
  const UrgentServiceHead({super.key, required this.glyph, required this.title, required this.lead, this.note = ''});

  /// [UrgentGlyphs] dagi rasm.
  final String glyph;
  final String title;
  final String lead;
  final String note;

  /// Shu endan torroq joyda (yoki matn ×1,15 dan katta) — glif nom ustida.
  static const stackBelow = 340.0;

  /// Uzun nomning oxirgi ikki so'zi bo'linmas bo'shliq bilan birlashadi.
  static String keepTail(String s) {
    final words = s.split(' ');
    if (words.length < 4) return s;
    final i = s.lastIndexOf(' ');
    return '${s.substring(0, i)}\u00A0${s.substring(i + 1)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.15;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          namesRoute: true,
          label: title,
          child: ExcludeSemantics(
            child: HyphenWrapText(
              keepTail(title),
              minScale: 0.6,
              style: theme.textTheme.titleLarge!.copyWith(fontSize: 22, fontWeight: FontWeight.w700, height: 1.22),
            ),
          ),
        ),
        if (lead.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(lead, style: theme.textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
        ],
      ],
    );
    final head = LayoutBuilder(
      builder: (context, c) {
        if (large || c.maxWidth < stackBelow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: AlignmentDirectional.centerStart, child: UrgentGlyph(glyph, width: 55, height: 44)),
              const SizedBox(height: 12),
              text,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 4), child: UrgentGlyph(glyph, width: 60, height: 48)),
            const SizedBox(width: 16),
            Expanded(child: text),
          ],
        );
      },
    );
    if (note.isEmpty) return head;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        const SizedBox(height: 14),
        _QuietNote(icon: AppIcons.lock, text: note),
      ],
    );
  }
}

/// Tinch izoh: kichik kulrang belgi va matn (Buyurtmalardagi qulf izohi kabi).
class _QuietNote extends StatelessWidget {
  const _QuietNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final style = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: MediaQuery.textScalerOf(context).scale(15), color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
