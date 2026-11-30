// "Tashkilot" (advokat tashkiloti egasi, 2026-11-23) ko'rinishi:
//   flutter test test_preview/organization_preview_test.dart
//   → build/previews/organization_*.png
//
// Tarmoq yo'q — soxta API (`fakes/organization_fakes.dart`).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_add_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_workload_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organizations_screen.dart';

import 'fakes/organization_fakes.dart';
import 'preview_harness.dart';

final _uz = lookupAppLocalizations(const Locale('uz'));

Future<void> _fresh(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(f);
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('list: light, dark, 320 ru ×1.3, en ×2, empty', (tester) async {
    for (final (name, lang, scale, dark, size) in [
      ('organization_list', 'uz', 1.0, false, const Size(393, 852)),
      ('organization_list_dark', 'uz', 1.0, true, const Size(393, 852)),
      ('organization_list_320_ru_13', 'ru', 1.3, false, const Size(320, 1000)),
      ('organization_list_en_20', 'en', 2.0, false, const Size(393, 1500)),
    ]) {
      await _fresh(tester);
      await savePreview(
        tester,
        name,
        const OrganizationsScreen(),
        overrides: organizationPreviewOverrides(PreviewOrgApi()),
        lang: lang,
        textScale: scale,
        dark: dark,
        size: size,
      );
    }
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_list_empty',
      const OrganizationsScreen(),
      overrides: organizationPreviewOverrides(PreviewOrgApi(empty: true)),
    );
  });

  testWidgets('create form', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_create',
      const OrganizationFormScreen(),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
    );
    await _tap(tester, find.text(_uz.commonSave));
    await captureCurrent(tester, 'organization_create_errors');
  });

  testWidgets('dashboard: owner, dark, Cyrillic 320, members only', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_dashboard',
      const OrganizationScreen(orgId: 'org-1'),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
      size: const Size(393, 2000),
    );
    await _tap(tester, find.text(_uz.organizationTabCases).first);
    await captureCurrent(tester, 'organization_dashboard_cases');
    await _tap(tester, find.text("Mehnat nizosi bo'yicha sud ishi").first);
    await captureCurrent(tester, 'organization_work_sheet');
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_dashboard_dark',
      const OrganizationScreen(orgId: 'org-1'),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
      dark: true,
      size: const Size(393, 2000),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_dashboard_320_cyrl_13',
      const OrganizationScreen(orgId: 'org-1'),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
      lang: 'uz_Cyrl',
      textScale: 1.3,
      size: const Size(320, 2800),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_members_only',
      const OrganizationScreen(orgId: 'org-2'),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
    );
  });

  testWidgets('workload, member page, add member', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_workload',
      const OrgWorkloadScreen(orgId: 'org-1'),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
      size: const Size(393, 1100),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_member_services',
      const OrgMemberScreen(orgId: 'org-1', memberId: 'u-1'),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
      size: const Size(393, 1300),
    );
    await _tap(tester, find.text(_uz.organizationTabWorkload));
    await captureCurrent(tester, 'organization_member_workload');
    await _fresh(tester);
    await savePreview(
      tester,
      'organization_add_member',
      const OrgAddMemberScreen(orgId: 'org-1'),
      overrides: organizationPreviewOverrides(PreviewOrgApi()),
    );
    await _tap(tester, find.text('Bekzod Aliyev'));
    await captureCurrent(tester, 'organization_add_member_picked');
  });
}
