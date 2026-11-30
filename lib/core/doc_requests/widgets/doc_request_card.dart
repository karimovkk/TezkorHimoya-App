import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

import '../doc_file_size.dart';
import '../doc_request.dart';
import '../doc_request_presets.dart';
import 'doc_file_chip.dart';
import 'doc_request_track.dart';

/// Bitta so'rov (ikkala tomon). Tayyor nom — ilova tilida, advokat yozgani —
/// o'zgarishsiz; nom o'raladi, kesilmaydi.
///
/// - **Kutilayotgan so'rov (sahifada)** — ish kartasi: fonsiz hujjat belgisi,
///   nomi, kim so'ragani (mijozga), advokat izohi (iqtibos), "So'raldi →
///   Kutilmoqda" va mijozga bitta ko'k "Hujjatni yuklash". Advokatda pastki
///   qator yo'q — holatni qadamlar aytadi ("Kutilmoqda").
/// - **Yuborilgan va yopilgan** — ixcham karta (Buyurtmalar va "Yuridik
///   hujjatlarim"dagi tasdiqlangan ixcham karta kabi): chapda holat doirasi
///   (yuborilgan — to'q, yopilgan — kulrang "×"), nomi, kim so'ragani va holat
///   qatori ("Yuborildi · 20 noyabr, 07:18"); yuborilganida — fayl qatori va
///   och ko'k "Ko'rish" (tekshiruvda — nofaol va sababi; tekshiruvdan o'tmagan —
///   qizil qator).
///
/// [compact] — kartasiz qator (buyurtma sahifasidagi bo'lim ichida): hamma
/// holatda ixcham ko'rinish, kutilayotganida — ko'k doira va "Kutilmoqda ·
/// So'raldi: …", "Ko'rish" — kichik havola. [highlight] — bildirishnomadan
/// kelganda bir marta ko'k chegara bilan "yonib" o'chadi (1,2 s).
class DocRequestCard extends StatelessWidget {
  const DocRequestCard({
    super.key,
    required this.request,
    required this.seller,
    this.onUpload,
    this.onOpen,
    this.opening = false,
    this.compact = false,
    this.highlight = false,
  });

  final DocRequest request;

  /// Advokat ko'rinishi.
  final bool seller;
  final VoidCallback? onUpload;
  final VoidCallback? onOpen;

  /// Fayl yuklanmoqda ("Ko'rish" o'rnida aylana).
  final bool opening;
  final bool compact;
  final bool highlight;

  /// "PDF · 1.9 MB" (bilingani).
  static String fileMeta(DocRequestFile f) {
    final name = f.fileName.toLowerCase();
    final dot = name.lastIndexOf('.');
    var kind = dot < 0 || dot == name.length - 1 ? '' : name.substring(dot + 1).toUpperCase();
    if (kind.isEmpty || kind.length > 5) {
      kind = switch (f.mimeType.split(';').first.trim().toLowerCase()) {
        'application/pdf' => 'PDF',
        'image/jpeg' => 'JPG',
        'image/png' => 'PNG',
        'image/webp' => 'WEBP',
        _ => '',
      };
    }
    return [kind, formatDocFileSize(f.size)].where((s) => s.isNotEmpty).join(' · ');
  }

  /// Ixcham kartadagi holat doirasi (sahifada; bo'lim ichida — [compactNode]).
  static const node = 38.0;
  static const compactNode = 32.0;

  /// "Dilnoza Rahimova so'radi" — faqat mijozga (advokat sahifasida mijoz nomi guruh sarlavhasida).
  String _from(AppLocalizations l) => seller
      ? ''
      : (request.requestedByName.isNotEmpty ? l.docRequestsFrom(request.requestedByName) : l.docRequestsFromYourLawyer);

  @override
  Widget build(BuildContext context) {
    final duration = motionDurationOf(context, const Duration(milliseconds: 260));
    // Holat o'zgarsa (mijoz yubordi — ro'yxat yangilandi) karta sakramaydi: eski ko'rinish so'nadi,
    // yangisi chiqadi, balandlik silliq o'zgaradi ("Harakatni kamaytirish"da — darhol).
    final Widget content = MotionSize(
      duration: duration,
      child: AnimatedSwitcher(
        duration: duration,
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
        child: KeyedSubtree(
          key: ValueKey((request.status, compact)),
          child: request.pending && !compact ? _full(context) : _brief(context),
        ),
      ),
    );
    if (!highlight) return content;
    return _Highlight(radius: compact ? 14 : 20, child: content);
  }

  /// Kutilayotgan so'rov — ish kartasi.
  Widget _full(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = request;
    final meta = _from(l);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            // Izoh qatori bo'lmasa — nom belgi bilan bir chiziqda (tepaga yopishmaydi).
            crossAxisAlignment: meta.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              const IconTile(icon: AppIcons.document, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DocRequestPresets.display(l, r.title),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(meta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.3)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (r.message.isNotEmpty) ...[
            const SizedBox(height: 12),
            QuoteBlock(r.message, label: l.docRequestsNote, maxLines: 3),
          ],
          const SizedBox(height: 14),
          DocRequestTrack(request: r),
          if (!seller) ...[
            const SizedBox(height: 14),
            WideButton(label: l.docRequestsUpload, icon: AppIcons.upload, onPressed: onUpload),
          ],
        ],
      ),
    );
  }

  /// Ixcham ko'rinish: holat doirasi, nom, kim so'ragani va holat qatori; yuborilganida — fayl va "Ko'rish".
  Widget _brief(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = CaseStepPalette.of(context);
    final lang = Localizations.localeOf(context).toString();
    final r = request;
    final closed = r.status == DocRequestStatus.other;
    final meta = _from(l);
    final created = r.createdAt;
    final sentAt = r.fulfilledAt;
    // Holat va sanasi: yuborilgan — yuborilgan vaqti; qolganida — so'ralgan vaqti, faqat "… so'radi"
    // qatori bo'lmasa (bir gapda ikki marta "so'radi" bo'lmasin).
    final String state;
    final Color tone;
    final String date;
    if (r.fulfilled) {
      state = l.docRequestsStepSent;
      tone = p.ink;
      date = sentAt == null ? '' : DocRequestTrack.whenOf(sentAt, lang);
    } else {
      state = closed ? l.docRequestsClosed : l.docRequestsStepWaiting;
      tone = closed ? p.laterText : p.active;
      date = meta.isEmpty && created != null ? l.docRequestsAskedAt(DocRequestTrack.whenOf(created, lang)) : '';
    }
    // "·" holat so'ziga yopishadi — qator bo'linsa, yolg'iz qolmaydi.
    final line = date.isEmpty ? state : '$state\u00A0· $date';
    final size = compact ? compactNode : node;
    final head = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CaseStepNode(
          index: 1,
          state: r.fulfilled ? CaseNodeState.passed : (closed ? CaseNodeState.later : CaseNodeState.current),
          size: size,
          closed: closed,
          image: DocRequestTrack.sentImage,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DocRequestPresets.display(l, r.title),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(meta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.3)),
                ],
                const SizedBox(height: 4),
                Text(
                  line,
                  style: theme.textTheme.bodySmall?.copyWith(color: tone, fontWeight: FontWeight.w600, height: 1.3),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [head, if (r.fulfilled) ..._sent(context, l)],
    );
    return compact ? body : AppCard(padding: const EdgeInsets.fromLTRB(12, 14, 16, 16), child: body);
  }

  /// Yuborilgan so'rov: fayl qatori, tekshiruv izohi va "Ko'rish".
  List<Widget> _sent(BuildContext context, AppLocalizations l) {
    final cs = Theme.of(context).colorScheme;
    final r = request;
    final f = r.file;
    final scan = f?.scan ?? DocScanState.none;
    return [
      if (f != null) ...[
        SizedBox(height: compact ? 10 : 12),
        DocFileChip(
          name: f.fileName.isNotEmpty ? f.fileName : DocRequestPresets.display(l, r.title),
          meta: fileMeta(f),
          image: f.mimeType.startsWith('image/'),
        ),
      ],
      if (scan == DocScanState.blocked) ...[
        const SizedBox(height: 10),
        _Note(icon: AppIcons.warning, text: l.docRequestsFileBlocked, color: cs.error),
      ] else ...[
        // "Tekshirilmoqda" — faqat izoh: "Ko'rish" o'chirilmaydi (2026-11-25 — holat yangilanmay qolsa, advokat
        // faylni umuman ocha olmasdi; web ham ochadi). Backend rad etsa — sababi xabarda.
        if (scan == DocScanState.pending) ...[
          const SizedBox(height: 10),
          _Note(icon: AppIcons.shieldWarning, text: l.docRequestsScanPending, color: cs.onSurfaceVariant),
        ],
        const SizedBox(height: 10),
        // Bo'lim ichida (ixcham) — kichik havola: bo'limning yagona tugmasi "Hujjat so'rash" bo'lib qolsin.
        if (compact)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InlineAction(
              label: l.docRequestsView,
              icon: AppIcons.visibility,
              chevron: false,
              busy: opening,
              onPressed: f == null ? null : onOpen,
            ),
          )
        else
          WideButton(
            label: l.docRequestsView,
            icon: AppIcons.visibility,
            kind: WideButtonKind.tonal,
            busy: opening,
            onPressed: f == null || opening ? null : onOpen,
          ),
      ],
    ];
  }
}

/// Kulrang (yoki qizil) izoh qatori: kichik belgi va matn.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: color, height: 1.35)),
        ),
      ],
    );
  }
}

/// Bir marta ko'k chegara bilan "yonib" o'chadi (bildirishnomadan kelgan so'rov).
class _Highlight extends StatelessWidget {
  const _Highlight({required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final still = reduceMotionOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: still ? const Duration(milliseconds: 1) : const Duration(milliseconds: 1200),
      curve: Curves.easeInCubic,
      builder: (context, t, child) => Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: cs.primary.withValues(alpha: still ? 0 : t), width: 2),
        ),
        child: child,
      ),
      child: child,
    );
  }
}
