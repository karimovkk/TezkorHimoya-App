import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/phone_gate.dart';

/// Mijoz telefoni: faqat yashirilgan ko'rinishda (`maskUzPhone`), yashirin
/// bo'lsa sababi ("buyurtma tasdiqlangach ochiladi", "xizmat yakunlangach
/// yashirildi" yoki "yashirilgan").
///
/// 2026-11-21 (MOBILE §6): backend raqamni faqat tasdiqlangan, faol buyurtmada
/// beradi (`phone_visible`); qolgan paytda `phone: null` va sabab
/// ([PhoneGate.waitsForConfirmation] / [PhoneGate.closed]). Ilova raqamni backend bergandagina
/// ko'rsatadi va ekranda baribir yashirilgan ko'rinishda (CLAUDE.md
/// xavfsizlik qoidasi: to'liq raqam faqat egasining profilida).
///
/// Web: `components/marketplace/order/phone.ts` (`clientPhoneShow`).
class ClientPhoneText extends StatelessWidget {
  const ClientPhoneText({super.key, required this.phone, required this.gate, this.cleared = true});

  final String phone;
  final PhoneGate gate;

  /// Buyurtma tasdiqlanganmi (server aytmasa, tasdiqgacha yashirin).
  final bool cleared;

  /// Ko'rsatiladigan matn ('' — raqam ham, sabab ham yo'q).
  static String textOf(AppLocalizations l, {required String phone, required PhoneGate gate, bool cleared = true}) {
    if (gate.hidden) {
      if (gate.closed) return l.sellerWorkPhoneServiceClosed;
      return gate.waitsForConfirmation ? l.sellerWorkPhoneAfterConfirm : l.sellerWorkPhoneHidden;
    }
    if (gate.visible != true && !cleared) return l.sellerWorkPhoneAfterConfirm;
    return phone.isEmpty ? '' : maskUzPhone(phone);
  }

  @override
  Widget build(BuildContext context) {
    final text = textOf(AppLocalizations.of(context), phone: phone, gate: gate, cleared: cleared);
    return Text(text.isEmpty ? '—' : text);
  }
}
