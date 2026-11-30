// Yordam (operator bilan suhbat) ko'rinishi:
//   flutter test test_preview/support_preview_test.dart
//   → build/previews/support_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_new_ticket_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_ticket_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/support_fakes.dart';
import 'preview_harness.dart';

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  testWidgets('support list', (tester) async {
    await savePreview(
      tester,
      'support_list',
      const SupportScreen(),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
    );
  });

  testWidgets('support list empty', (tester) async {
    await savePreview(
      tester,
      'support_empty',
      const SupportScreen(),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides(empty: true)],
    );
  });

  testWidgets('support new ticket', (tester) async {
    await savePreview(
      tester,
      'support_new',
      const SupportNewTicketScreen(),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
    );
    await tester.enterText(
      find.byType(TextFormField),
      "Chatga yuborgan faylim yuklanmayapti. Ilovani qayta ochib ko'rdim.",
    );
    await tester.tap(find.byType(Switch));
    await captureCurrent(tester, 'support_new_filled');
    await tester.tap(find.text('Matndan aniqlansin'));
    await captureCurrent(tester, 'support_new_topics');
  });

  testWidgets('support thread', (tester) async {
    await savePreview(
      tester,
      'support_thread',
      const SupportTicketScreen(ticketId: 't-101'),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
    );
  });

  testWidgets('support thread waiting', (tester) async {
    await savePreview(
      tester,
      'support_thread_waiting',
      const SupportTicketScreen(ticketId: 't-102'),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
    );
  });

  testWidgets('support thread closed', (tester) async {
    await savePreview(
      tester,
      'support_thread_closed',
      const SupportTicketScreen(ticketId: 't-098'),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
    );
  });

  testWidgets('support thread dark', (tester) async {
    await savePreview(
      tester,
      'support_thread_dark',
      const SupportTicketScreen(ticketId: 't-101'),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
      dark: true,
    );
  });

  // 2026-11-23 (pastki oynalar): iPhone'dagidek xavfsiz hudud bilan — "Suhbatni qayta
  // ochish" (ilovaning sabab oynasi, ustma-ust tugmalar) va yagona "Saqlanmagan
  // o'zgarishlar" oynasi.
  testWidgets('sheets with the iPhone safe area: reopen, discard (light, dark)', (tester) async {
    for (final dark in [false, true]) {
      final suffix = dark ? '_dark' : '';
      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_support_reopen_host',
        const SupportTicketScreen(ticketId: 't-098'),
        overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
        dark: dark,
      )).deleteSync();
      final reopen = find.text('Qayta ochish');
      await tester.ensureVisible(reopen);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(reopen);
      await captureCurrent(tester, 'sheets_support_reopen$suffix');
      await tester.pumpWidget(const SizedBox());

      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_support_discard_host',
        const SupportNewTicketScreen(),
        overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
        dark: dark,
      )).deleteSync();
      await tester.enterText(find.byType(TextFormField), 'Fayl yuklanmayapti');
      await tester.pump();
      await _back(tester);
      await captureCurrent(tester, 'sheets_support_discard$suffix');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('support list dark', (tester) async {
    await savePreview(
      tester,
      'support_list_dark',
      const SupportScreen(),
      overrides: [...basePreviewOverrides(), ...supportPreviewOverrides()],
      dark: true,
    );
  });
}

/// iPhone'dagidek xavfsiz hudud: tepada 59 pt (Dynamic Island), pastda 34 pt (uy chizig'i).
void _iphone(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
}

/// "Orqaga" (tizim tugmasi kabi): ildiz navigatorida eng ustidagi oyna yoki sahifa
/// (`PopScope` hisobga olinadi — saqlanmagan o'zgarishda oyna so'raydi).
Future<void> _back(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
