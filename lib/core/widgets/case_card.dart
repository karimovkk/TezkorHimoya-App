import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

/// Ish kartasi — foydalanuvchi tasdiqlagan "Jarayondagi ishlar" kartasi
/// (2026-11-16) va 2026-11-20 dan Buyurtmalar ro'yxati va tafsilotida ham shu
/// karta (bitta vidjet, bo'limlar o'z modelidan to'ldiradi):
///
/// - tepada [header] (`CaseHeader`: ish raqami chapda, mutaxassis o'ngda);
/// - [title] — xizmat nomi (Buyurtmalar ro'yxatida; bosh sahifada yo'q);
/// - [track] — 4 qadamli kuzatuv (`CaseStepTrack`; yopilgan ishda yo'q);
/// - [footer] — holatga qarab bitta pastki joy: chat, muddatli holat
///   qatori yoki qaror (har biri o'z oralig'i bilan, [footerGap]).
///
/// [onTap] — karta bosilsa (ish sahifasi).
class CaseCard extends StatelessWidget {
  const CaseCard({
    super.key,
    required this.header,
    this.title,
    this.track,
    this.footer = const [],
    this.footerGap = 16,
    this.onTap,
  });

  final Widget header;
  final Widget? title;
  final Widget? track;
  final List<Widget> footer;
  final double footerGap;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final head = title;
    final steps = track;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          if (head != null) ...[const SizedBox(height: 12), head],
          if (steps != null) ...[SizedBox(height: head != null ? 18 : 20), steps],
          for (final f in footer) ...[SizedBox(height: footerGap), f],
        ],
      ),
    );
  }
}
