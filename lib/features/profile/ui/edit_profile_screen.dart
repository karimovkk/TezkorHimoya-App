import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/profile/logic/account_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/edit_profile_form.dart';

/// Hisob ma'lumotlarini tahrirlash (barcha rollar): ism, email, rasm
/// (`GET`/`PUT /clients/me`). Telefon va ID o'zgartirilmaydi.
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.profileEditTitle)),
      body: AsyncView(
        value: ref.watch(accountProvider),
        onRetry: () => ref.invalidate(accountProvider),
        loading: const _FormSkeleton(),
        data: (profile) => EditProfileForm(initial: profile),
      ),
    );
  }
}

/// Yuklanish: avatar va maydonlar shaklida skelet.
class _FormSkeleton extends StatelessWidget {
  const _FormSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Column(
      children: [
        Skeleton(width: 104, height: 104, radius: 52),
        SizedBox(height: 14),
        Skeleton(width: 140, height: 14),
        SizedBox(height: 32),
        Skeleton(height: 56, radius: 14),
        SizedBox(height: 16),
        Skeleton(height: 56, radius: 14),
        SizedBox(height: 16),
        Skeleton(height: 64, radius: 20),
      ],
    ),
  );
}
