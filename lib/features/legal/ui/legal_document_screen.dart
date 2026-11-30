import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_header.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_document_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_text.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_label.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_fallback_banner.dart';

/// Bitta huquqiy hujjat — hujjat ko'ruvchisida (2026-11-20, foydalanuvchi:
/// "hujjat to'liq original formatda, alohida hujjat bo'lib ochilsin; g'alati
/// oynalar bo'lmasin"). `/legal/:slug` (kirmagan foydalanuvchiga ham ochiq) va
/// ilova ichidagi hamma havola (`openLegalDoc`: ro'yxat, "Foydalanish
/// shartlari", rozilik oynasi, ro'yxatdan o'tish) shu sahifani ochadi.
///
/// - "O'qish" rejimida ochiladi (telefon eniga oqizilgan, tizimdagi matn
///   kattaligi bilan o'sadi); "Varaq" — asl ko'rinish, oq A4 varaqlar.
/// - Tepada: nom (ro'yxatdan kelgan bo'lsa — darhol) va "Versiya 1.0 · 14
///   sentabr 2026 · 3 bet"; tarjima e'lon qilinmagan bo'lsa — ostida izoh.
/// - Matn backend qaytarganicha (`GET /legal/consents/by-slug/{slug}?lang=`),
///   tarjimasiz; o'zbek interfeysida faqat yozuvi ilovaniki (har band alohida,
///   [serverText] — avvalgidek). Tuzilishi — [LegalText.docBlocks].
/// - Yuklanguncha varaq skeleti, xatoda "Qayta urinish", topilmasa — izoh.
/// - Ochiq hujjat: ekran himoyasi va ulashish tugmasi yo'q.
class LegalDocumentScreen extends ConsumerStatefulWidget {
  const LegalDocumentScreen({super.key, required this.slug, this.doc});

  final String slug;

  /// Ro'yxatdagi hujjat (nom, versiya, sana) — matn yuklanguncha sarlavhada.
  final ConsentDoc? doc;

  @override
  ConsumerState<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends ConsumerState<LegalDocumentScreen> {
  /// Yagona manba: ko'ruvchi uni ochilganda yuklaydi, "Qayta urinish"da — qayta.
  late final DocSource _source = DocSource.load(_load);

  Future<DocSource> _load() async {
    final locale = Localizations.localeOf(context);
    // Ko'ruvchi manbani o'zi qurilayotganda so'raydi — provayderga qurilish
    // tugagach tegamiz.
    await Future<void>.value();
    if (!mounted) return const DocSource.blocks([]);
    final provider = legalDocumentProvider(widget.slug);
    // "Qayta urinish": xato bilan tugagan so'rov yangidan yuboriladi.
    if (ref.read(provider).hasError) ref.invalidate(provider);
    final doc = await ref.read(provider.future);
    return DocSource.blocks(LegalText.docBlocks(doc.body, script: (line) => serverTextFor(locale, line)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(legalDocumentProvider(widget.slug));
    final doc = value.value ?? widget.doc ?? ConsentDoc.placeholder(widget.slug);
    final title = legalDocTitle(l, doc);
    final error = value.error;
    if (error is ApiError && error.isNotFound && !value.isLoading) {
      return Scaffold(
        body: Column(
          children: [
            DocViewerHeader(title: title),
            Expanded(
              child: EmptyView(message: l.legalNotFound, icon: AppIcons.duoDocument),
            ),
          ],
        ),
      );
    }
    return DocViewerScreen(
      // Til yoki yozuv almashsa — hujjat shu tilda qaytadan yuklanadi.
      key: ValueKey(Localizations.localeOf(context).toString()),
      args: DocViewerArgs(
        title: title,
        subtitle: legalDocMeta(l, doc, withFallback: false),
        source: _source,
        initialMode: DocViewerMode.reading,
        banner: doc.fallback ? LegalFallbackBanner(doc: doc) : null,
      ),
    );
  }
}
