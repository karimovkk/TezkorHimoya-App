import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_empty_card.dart';

/// Bo'lim bu hisob uchun yopiq (yurist yoki backend 403 — web `advocateOnly`):
/// qulf glifli karta va bitta gap.
class MeritLockedCard extends StatelessWidget {
  const MeritLockedCard({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => MeritEmptyCard(icon: AppIcons.duoLock, title: text);
}
