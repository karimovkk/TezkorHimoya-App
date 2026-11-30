import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_documents_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_items.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_open.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_bar_title.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_label.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_row.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_row_group.dart';

/// Sozlamalardagi "Huquqiy hujjatlar" (joriy versiyalar).
///
/// 2026-11-20 (foydalanuvchi: "soddaroq, o'zimizning dizaynga mos"): bitta
/// kartada belgisiz qatorlar — nomi, ostida tinch qator (versiya va sana) va
/// "›". Hujjat bosilsa — alohida sahifada, hujjat ko'ruvchisida ("O'qish" va
/// asl ko'rinish — "Varaq"). Oferta, cookie va masofaviy yordam —
/// bitta "Foydalanish shartlari" qatori, bosilsa ular
/// alohida sahifada ro'yxat bo'lib ochiladi. Guruhdagi advokat/yurist
/// hamkorlik hujjatlari faqat o'sha rolga ([ConsentRules.listFor]).
class LegalDocumentsScreen extends ConsumerWidget {
  const LegalDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final audience = user == null ? null : ConsentAudience.ofUser(user);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: LegalBarTitle(l.legalTitle)),
      body: AsyncView(
        value: ref.watch(currentLegalDocsProvider),
        onRetry: () => ref.invalidate(currentLegalDocsProvider),
        isEmpty: (docs) => docs.isEmpty,
        empty: EmptyView(message: l.legalEmpty, icon: AppIcons.duoScroll),
        data: (docs) => RefreshIndicator.adaptive(
          onRefresh: () => ref.refresh(currentLegalDocsProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                child: Text(
                  l.legalIndexSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.45),
                ),
              ),
              FadeSlideIn(
                child: LegalRowGroup(
                  children: [
                    // Rolga tegishli bo'lmagan hamkorlik hujjatlari guruhda ko'rinmaydi.
                    for (final item in LegalItem.of(ConsentRules.listFor(docs, audience, role: user?.role ?? '')))
                      switch (item) {
                        // "Foydalanish shartlari": guruh hujjatlari alohida sahifada.
                        LegalTermsItem(:final docs) => LegalDocRow(
                          title: l.legalDocTerms,
                          meta: l.legalTermsCount(docs.length),
                          onTap: () => openLegalTerms(context, docs),
                        ),
                        LegalDocItem(:final doc) => LegalDocRow(
                          title: legalDocTitle(l, doc),
                          meta: legalDocMeta(l, doc),
                          onTap: () => openLegalDoc(context, doc),
                        ),
                      },
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
