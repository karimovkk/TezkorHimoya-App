// Tezkor advokat — ish kartasi holatlari (2026-11-21, v3):
//   flutter test test_preview/urgent_kit_preview_test.dart
//   → build/previews/urgent_kit_card*.png
//
// Kartaning pastki joyi — so'rov sahifasidagidek: holat qatori (`UrgentStatusHead`)
// va bitta amal (namuna; haqiqiy amallar ekranlarda). 402 oynasi —
// `urgent_service_preview_test.dart` (`urgent_service_402.png`).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

import 'fakes/urgent_fakes.dart';
import 'preview_harness.dart';

/// Holatlar ketma-ketligi: jonli qo'ng'iroq, qidirilmoqda, guruh (belgilangan),
/// yakunlangan (baholash halqasi), bekor qilingan.
class _Cards extends StatelessWidget {
  const _Cards({required this.requests, this.detail = false});

  final List<UrgentRequest> requests;
  final bool detail;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget? footer(UrgentRequest r) {
      final line = UrgentStatusHead.viewOf(l, r) != null ? UrgentStatusHead(request: r) : null;
      final Widget? action = switch (r.status) {
        _ when r.canJoinMeeting => WideButton(label: l.urgentJoinMeeting, icon: AppIcons.callFill, onPressed: () {}),
        'completed' => WideButton(label: l.ordersRateLeft('11:20'), icon: AppIcons.star, onPressed: () {}),
        'cancelled' => WideButton(
          label: l.urgentNewRequest,
          icon: AppIcons.add,
          kind: WideButtonKind.secondary,
          onPressed: () {},
        ),
        _ => null,
      };
      if (line == null && action == null) return null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [?line, if (line != null && action != null) const SizedBox(height: 12), ?action],
      );
    }

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          for (final r in requests) ...[
            UrgentCaseCard(request: r, detail: detail, onTap: detail ? null : () {}, footer: footer(r)),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  testWidgets('urgent kit: case card states', (tester) async {
    final all = await UrgentRepository(PreviewUrgentApi()).mine();
    UrgentRequest by(String id) => all.firstWhere((r) => r.id == id);
    final ordered = [
      by(urgentPreviewRequestId),
      by(urgentPreviewWaitingRequestId),
      by(urgentPreviewScheduledRequestId),
      by(urgentPreviewCompletedRequestId),
      by(urgentPreviewCancelledRequestId),
    ];
    for (final (name, r) in [
      ('live', ordered[0]),
      ('searching', ordered[1]),
      ('group', ordered[2]),
      ('done', ordered[3]),
      ('cancelled', ordered[4]),
    ]) {
      await savePreview(
        tester,
        'urgent_kit_card_$name',
        _Cards(requests: [r], detail: true),
        size: const Size(393, 520),
      );
    }
    await savePreview(tester, 'urgent_kit_card_all', _Cards(requests: ordered), size: const Size(393, 2250));
    await savePreview(
      tester,
      'urgent_kit_card_all_dark',
      _Cards(requests: ordered),
      size: const Size(393, 2250),
      dark: true,
    );
    await savePreview(
      tester,
      'urgent_kit_card_320_ru13',
      _Cards(requests: ordered),
      size: const Size(320, 3000),
      lang: 'ru',
      textScale: 1.3,
    );
    await savePreview(
      tester,
      'urgent_kit_card_320_cyrl2',
      _Cards(requests: ordered.sublist(0, 3)),
      size: const Size(320, 2400),
      lang: 'uz_Cyrl',
      textScale: 2,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
