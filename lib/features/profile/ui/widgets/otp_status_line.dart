import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

/// Kod holati qatori (web `OtpCountdown`): blok → "N dan keyin", muddati
/// tugagan → "yangisini so'rang", aks holda (ixtiyoriy) "yana N amal qiladi".
class OtpStatusLine extends StatelessWidget {
  const OtpStatusLine({
    super.key,
    required this.now,
    this.expiresAt,
    this.blockedUntil,
    this.showExpiry = true,
  });

  final DateTime now;
  final DateTime? expiresAt;
  final DateTime? blockedUntil;
  final bool showExpiry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final blocked = blockedUntil == null ? 0 : _ceilSec(blockedUntil!.difference(now));
    if (blocked > 0) {
      return Text(l.profileOtpBlockedFor(formatCountdown(blocked)), style: TextStyle(color: scheme.error));
    }
    final exp = expiresAt;
    if (exp != null && !exp.isAfter(now)) {
      return Text(l.profileOtpExpired, style: TextStyle(color: scheme.error));
    }
    if (showExpiry && exp != null) {
      return Text(
        l.profileOtpExpiresIn(formatCountdown(_ceilSec(exp.difference(now)))),
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }
    return const SizedBox.shrink();
  }

  static int _ceilSec(Duration d) => d.isNegative ? 0 : (d.inMilliseconds / 1000).ceil();
}
