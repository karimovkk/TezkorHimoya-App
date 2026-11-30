import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/features/sos/ui/widgets/sos_history_button.dart';
import 'package:tezkor_himoya_app/features/sos/ui/widgets/sos_history_sheet.dart';
import 'package:tezkor_himoya_app/features/sos/ui/widgets/sos_hotline_card.dart';
import 'package:tezkor_himoya_app/features/sos/ui/widgets/sos_lead.dart';

/// Shoshilinch yuridik yordam (`/c/sos`) — faqat ma'lumot: qisqa tushuntirish
/// va ishonch telefoni ([SosHotlineCard] — telefon ilovasini ochadi). Ilova
/// yangi murojaat yubormaydi. Rozilik darvozasi bu sahifani to'smaydi.
///
/// "Murojaatlarim" (`GET /sos/me`): sarlavhadagi tugma (faqat murojaat bo'lsa;
/// nishonda — yakunlanmaganlar soni) pastdan ro'yxat oynasini ochadi — holat,
/// tur, vaqt va chat ([showSosHistorySheet]); faqat o'qish.
class SosScreen extends ConsumerWidget {
  const SosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);

    /// "Murojaatlarim" oynasi; chat — oyna yopilgach shu sahifadan ochiladi.
    void openHistory() => unawaited(
      showSosHistorySheet(
        context,
        onOpenChat: (roomId) {
          if (context.mounted) unawaited(context.push(Routes.clientChat(roomId)));
        },
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l.sosTitle),
        actions: [
          SosHistoryButton(onTap: openHistory),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: const [
          FadeSlideIn(child: SosLead()),
          SizedBox(height: 16),
          FadeSlideIn(delay: Duration(milliseconds: 40), child: SosHotlineCard()),
        ],
      ),
    );
  }
}
