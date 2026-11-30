import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/logic/code_issue.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/code_issue_text.dart';

void main() {
  Future<String> textOf(WidgetTester tester, CodeIssue issue, {String lang = 'uz'}) async {
    late String out;
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) {
            out = codeIssueText(context, issue);
            return const SizedBox();
          },
        ),
      ),
    );
    return out;
  }

  testWidgets('429: the server wording (it carries the wait) is shown, like web errDetail', (tester) async {
    final e = ApiError.fromResponse(429, {'detail': 'Urinishlar limiti tugadi. 15 daqiqadan keyin qayta urining.'});
    expect(
      await textOf(tester, CodeIssue(CodeIssueKind.rateLimited, error: e)),
      'Urinishlar limiti tugadi. 15 daqiqadan keyin qayta urining.',
    );
    expect(
      await textOf(tester, CodeIssue(CodeIssueKind.rateLimited, error: e), lang: 'ru'),
      'Слишком много попыток. Попробуйте позже.',
    );
  });

  testWidgets('429 with only a code (or no error) falls back to the generic text', (tester) async {
    final uz = lookupAppLocalizations(const Locale('uz'));
    final e = ApiError.fromResponse(429, {'detail': {'code': 'otp_rate_limited'}});
    expect(await textOf(tester, CodeIssue(CodeIssueKind.rateLimited, error: e)), uz.commonRateLimited);
    expect(await textOf(tester, const CodeIssue(CodeIssueKind.rateLimited)), uz.commonRateLimited);
  });

  testWidgets('503 names the channel that is down (no silent switch)', (tester) async {
    final uz = lookupAppLocalizations(const Locale('uz'));
    expect(
      await textOf(tester, const CodeIssue(CodeIssueKind.channelDown, method: OtpDeliveryMethod.sms)),
      uz.profileOtpChannelUnavailable(uz.profileOtpMethodSms),
    );
    expect(await textOf(tester, const CodeIssue(CodeIssueKind.channelDown)), uz.commonOtpChannelUnavailable);
  });

  testWidgets('other failures: server text when there is one, else the generic error', (tester) async {
    final uz = lookupAppLocalizations(const Locale('uz'));
    final withText = ApiError.fromResponse(400, {'detail': 'Telefon raqami tasdiqlanmagan'});
    expect(await textOf(tester, CodeIssue(CodeIssueKind.failed, error: withText)), 'Telefon raqami tasdiqlanmagan');
    final codeOnly = ApiError.fromResponse(400, {'detail': 'otp_delivery_invalid'});
    expect(await textOf(tester, CodeIssue(CodeIssueKind.failed, error: codeOnly)), uz.profileOtpChannelError);
  });
}
