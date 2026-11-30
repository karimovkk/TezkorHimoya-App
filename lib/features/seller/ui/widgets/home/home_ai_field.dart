import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_ask_field.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';

/// Bosh sahifadagi TH AI maydoni (2026-11-21, egasi: "bo'limlarni tepasida AI
/// input — mijoz rolidagi, faqat ichidagi placeholderi o'zgargan"). Mijoz bosh
/// sahifasidagi maydon bilan bir xil ([AiAskField]: kapsula, chegara bo'ylab
/// ko'k yorug'lik 2 marta aylanib dam oladi, yozilganda ko'k "yuborish"), faqat
/// yo'riqnoma boshqa — advokat va yurist uchun bitta (`lawyerAiHints`,
/// uzunidan qisqasiga; "…" bilan kesilmaydi).
///
/// Bo'sh maydonda belgi bosilsa — TH AI sahifasi ([Routes.sellerAi]); yozilgan
/// savol — o'sha sahifa savol bilan ([Routes.sellerAiAsk]: sahifa uni bir marta
/// yuboradi), keyin maydon tozalanadi. Ikkalasi ham menyu ustida (`push`).
///
/// Ko'rsatish qarori bosh sahifada: faqat tasdiqlangan hisobda va TH AI
/// rad etilmagan bo'lsa (`LawyerAiAccess.visible`).
class SellerHomeAiField extends StatelessWidget {
  const SellerHomeAiField({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AiAskField(
      hints: HintFit.variants(l.lawyerAiHints),
      openTooltip: l.lawyerAiOpen,
      onOpen: () => openRoute(context, Routes.sellerAi),
      onSubmit: (q) => openRoute(context, Routes.sellerAiAsk(q)),
    );
  }
}
