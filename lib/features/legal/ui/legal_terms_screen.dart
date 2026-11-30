import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_open.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_bar_title.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_label.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_row.dart';

/// "Foydalanish shartlari" (2026-11-18 guruhi: oferta, cookie, masofaviy
/// yordam; advokat/yuristda — hamkorlik hujjatlari ham).
///
/// 2026-11-20 (foydalanuvchi: "g'alati modalkalarni olib tashla, o'zimizning
/// dizaynga mosla"): pastdan chiqadigan oyna ichidagi ochiladigan bo'limlar
/// o'rnida — oddiy to'liq sahifa: qisqa izoh va har hujjat alohida chegarali
/// qatorda ("01 Foydalanuvchi ofertasi · Versiya 1.0 · 14 sentabr 2026 ›");
/// bosilsa hujjat ko'ruvchida ochiladi. Ro'yxatdan o'tish, rozilik oynasi va
/// sozlamalardagi ro'yxatdan bir xil ochiladi ([openLegalTerms]); qabul
/// qilish avvalgidek — har hujjat alohida (bu sahifa faqat ko'rsatadi).
class LegalTermsScreen extends StatelessWidget {
  const LegalTermsScreen({super.key, required this.docs});

  /// Guruh hujjatlari — guruh tartibida (`LegalItem.of`).
  final List<ConsentDoc> docs;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: LegalBarTitle(l.legalDocTerms)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Text(
              l.legalTermsHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.45),
            ),
          ),
          for (final (i, doc) in docs.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            FadeSlideIn(
              delay: Duration(milliseconds: 40 * i),
              child: LegalDocRow(
                capsule: true,
                number: i + 1,
                title: legalDocTitle(l, doc),
                meta: legalDocMeta(l, doc),
                onTap: () => openLegalDoc(context, doc),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
