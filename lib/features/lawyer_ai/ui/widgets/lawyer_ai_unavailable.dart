import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';

/// TH AI bu hisobga yopiq (backend 403 `*_copilot_role_required`): jonli qulf,
/// sabab va "Yordamga yozish". Yozish maydoni yo'q (web: "yashir, nofaol
/// qilma"). Kichik ekran va katta matnda suriladi.
class LawyerAiUnavailable extends StatelessWidget {
  const LawyerAiUnavailable({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Center(
            child: EmptyView(
              icon: AppIcons.duoLock,
              title: l.lawyerAiUnavailableTitle,
              message: l.lawyerAiUnavailableText,
              action: AppButton(
                label: l.lawyerAiWriteSupport,
                kind: AppButtonKind.secondary,
                expand: false,
                wrapLabel: true,
                onPressed: () => context.push(Routes.support),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
