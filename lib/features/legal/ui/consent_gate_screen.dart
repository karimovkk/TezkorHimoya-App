import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/loading_view.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_docs.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_items.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_open.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_label.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_row.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_row_group.dart';

/// Majburiy rozilik oynasi (`/consents`). Yopib bo'lmaydi: hujjatlarni qabul
/// qilish yoki hisobdan chiqish kerak.
///
/// Dizayn (2026-11-14, ro'yxatdan o'tishdagi rozilik bilan bir xil): belgi,
/// sarlavha, hujjatlar ro'yxati, bitta animatsiyali belgi va "Qabul qilish".
/// Backendga har hujjat alohida yuboriladi. Oferta, cookie va masofaviy
/// yordam — bitta "Foydalanish shartlari" qatori; yosh
/// tasdig'i yo'q (2026-11-18). 2026-11-20: qatorlar belgisiz (nom, versiya va
/// sana, "›"); hujjat bosilsa — alohida sahifada, hujjat ko'ruvchisida,
/// "Foydalanish shartlari" — guruh sahifasida (oynalar yo'q). Mijoz shu
/// yerdan shoshilinch yordamni (SOS) ham ocha oladi; qaytganda oyna yana
/// ko'rinadi.
class ConsentGateScreen extends ConsumerStatefulWidget {
  const ConsentGateScreen({super.key});

  @override
  ConsumerState<ConsentGateScreen> createState() => _ConsentGateScreenState();
}

class _ConsentGateScreenState extends ConsumerState<ConsentGateScreen> {
  /// Rozilik berilgan hujjatlar to'plami (slug'lar): ro'yxat o'zgarsa belgi
  /// o'z-o'zidan olinadi — ko'rilmagan hujjatga rozilik bo'lmaydi.
  Set<String>? _agreed;
  bool _accepting = false;
  bool _rechecking = false;

  bool _agreedTo(List<ConsentDoc> docs) {
    final a = _agreed;
    return a != null && a.length == docs.length && docs.every((d) => a.contains(d.slug));
  }

  Future<void> _accept(ConsentGateDocs gate) async {
    setState(() => _accepting = true);
    await ref.read(consentGateProvider.notifier).acceptAll(gate.docs);
    if (mounted) setState(() => _accepting = false);
  }

  Future<void> _recheck() async {
    setState(() => _rechecking = true);
    await ref.read(consentGateProvider.notifier).recheck();
    if (mounted) setState(() => _rechecking = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final status = ref.watch(consentGateProvider);
    final gate = ref.watch(consentGateDocsProvider);
    final signOut = TextButton(
      onPressed: _accepting ? null : () => ref.read(sessionProvider.notifier).signOut(),
      child: Text(l.legalGateLogout),
    );
    // Shoshilinch yordam rozilikni kutmaydi: web kabi SOS sahifasi ochiladi
    // (router `/c/sos` ni rozilik darvozasidan ochiq qoldiradi).
    final isClient = ref.watch(sessionProvider.select((s) => s.user?.isClient ?? false));
    // Tugma nomlari "…" bilan kesilmaydi (tor ekran, katta matn — o'raladi).
    final sos = isClient
        ? WideButton(
            kind: WideButtonKind.secondary,
            icon: AppIcons.sos,
            label: l.legalGateSos,
            onPressed: _accepting ? null : () => context.push(Routes.sos),
          )
        : null;

    final Widget body;
    if (gate.docs.isEmpty) {
      // Qabul qilingach router bu sahifadan chiqib ketadi — shu orada aylana.
      body = status != ConsentGateStatus.required || _rechecking
          ? const LoadingView()
          : EmptyView(
              message: l.legalGateEmpty,
              icon: AppIcons.duoScroll,
              action: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(onPressed: _recheck, child: Text(l.commonRetry)),
                  const SizedBox(height: 8),
                  signOut,
                  if (sos != null) ...[const SizedBox(height: 8), sos],
                ],
              ),
            );
    } else {
      final agreed = _agreedTo(gate.docs);
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: IconBadge(icon: AppIcons.duoScroll, size: 84)),
                SizedBox(height: IconBadge.gapBelow(84)),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 60),
                  child: Text(
                    gate.updated ? l.legalGateTitleUpdated : l.legalGateTitle,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 100),
                  child: Text(
                    l.legalGateText,
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 150),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LegalRowGroup(
                        outlined: true,
                        children: [
                          for (final item in LegalItem.of(gate.docs))
                            switch (item) {
                              LegalDocItem(:final doc) => LegalDocRow(
                                title: legalDocTitle(l, doc),
                                meta: legalDocMeta(l, doc),
                                onTap: () => openLegalDoc(context, doc),
                              ),
                              LegalTermsItem(:final docs) => LegalDocRow(
                                title: l.legalDocTerms,
                                meta: l.legalTermsCount(docs.length),
                                onTap: () => openLegalTerms(context, docs),
                              ),
                            },
                        ],
                      ),
                      const SizedBox(height: 14),
                      TickCheckbox(
                        value: agreed,
                        onChanged: _accepting
                            ? null
                            : (v) => setState(() => _agreed = v ? {for (final d in gate.docs) d.slug} : null),
                        label: Text(l.legalGateAgree),
                      ),
                      const SizedBox(height: 16),
                      WideButton(
                        label: l.legalGateAccept,
                        busy: _accepting,
                        onPressed: agreed && !_accepting ? () => _accept(gate) : null,
                      ),
                      if (sos != null) ...[const SizedBox(height: 10), sos],
                      const SizedBox(height: 4),
                      Center(child: signOut),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        actions: const [HelpAction()],
        backgroundColor: cs.surface,
        automaticallyImplyLeading: false,
        toolbarHeight: 12,
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}
