// Advokat/yurist yon menyusi (2026-11-23): to'rt guruh, sarlavhasiz, orasida
// bo'sh joy va chiziq; ro'yxat "Chiqish" paneli ostiga kirsa — chegarada chiziq.
// → build/previews/side_menu_*.png
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/side_menu.dart';

import 'preview_harness.dart';

class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

SessionState _seller(String role, {List<String> hidden = const []}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({
    'id': 'u1',
    'role': role,
    'name': 'Jamshid Usmonov',
    'lexgo_id': 'TH-200342',
    'account_status': 'active',
  }),
  policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
  seller: SellerAccess.fromJson(const {
    'limited_access': false,
    'available_actions': {'accept_orders': true, 'secure_chat': true, 'calls': true},
  }),
);

const _plainAdvocate = [
  PageIds.opportunities,
  PageIds.lawyerWorks,
  PageIds.urgentJobs,
  PageIds.lawyerDocumentRequests,
  PageIds.organization,
];

GoRouter _router() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, _) => Scaffold(
        body: Center(
          child: Builder(
            builder: (context) =>
                TextButton(onPressed: () => showSideMenu(context, verified: true), child: const Text('menu')),
          ),
        ),
      ),
    ),
  ],
);

Future<void> _shot(
  WidgetTester tester,
  String name,
  SessionState state, {
  Size size = const Size(393, 852),
  bool dark = false,
  String lang = 'uz',
}) async {
  final overrides = <Override>[
    sessionProvider.overrideWith(() => _Session(state)),
    badgesProvider.overrideWith(_Badges.new),
  ];
  await savePreview(
    tester,
    '${name}_base',
    const SizedBox(),
    router: _router(),
    overrides: overrides,
    size: size,
    dark: dark,
    lang: lang,
  );
  await tester.tap(find.text('menu'));
  await captureCurrent(tester, name, frames: 6);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('yon menyu: advokat, yurist, qorong\'i, past ekran', (tester) async {
    await _shot(tester, 'side_menu_advokat', _seller('advokat', hidden: _plainAdvocate));
    await _shot(tester, 'side_menu_yurist', _seller('yurist'));
    await _shot(tester, 'side_menu_yurist_dark', _seller('yurist'), dark: true);
    await _shot(tester, 'side_menu_yurist_375_ru', _seller('yurist'), size: const Size(375, 667), lang: 'ru');
  });
}
