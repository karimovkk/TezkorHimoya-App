import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../utils/date_format.dart';

/// Kod muddati va "qayta yuborish" taymeri.
///
/// OTP qoidalari:
/// - Yuborilgan kod 2 daqiqa amal qiladi (server muddati 0 < x ≤ 60 daqiqa
///   bo'lsa ishlatiladi, lekin 2 daqiqadan oshmaydi).
/// - Qayta yuborish — kamida 60 soniyadan keyin (server `resend_after` bersa — o'sha).
class OtpTimer extends StatefulWidget {
  const OtpTimer({
    super.key,
    required this.resendAt,
    required this.onResend,
    required this.resendLabel,
    required this.waitLabel,
    this.expiresAt,
    this.expiredLabel,
    this.busy = false,
    this.format = formatCountdown,
  });

  /// Qayta yuborish mumkin bo'ladigan vaqt.
  final DateTime resendAt;

  /// Kod amal qilish muddati (null — ko'rsatilmaydi).
  final DateTime? expiresAt;
  final VoidCallback onResend;

  /// "Kodni qayta yuborish".
  final String resendLabel;

  /// "Qayta yuborish: {vaqt}" — vaqt matnini ([format]) qabul qiladi.
  final String Function(String time) waitLabel;

  /// "Kod muddati tugadi" (null — ko'rsatilmaydi).
  final String? expiredLabel;
  final bool busy;

  /// Qolgan soniyalar matni (standart — `01:00`). Kirish oqimlari o'z
  /// sanoqlari bilan bir xil `1:00` ko'rinishini beradi.
  final String Function(int seconds) format;

  @override
  State<OtpTimer> createState() => _OtpTimerState();
}

class _OtpTimerState extends State<OtpTimer> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Yuqoriga yaxlitlanadi (kod soatlaridagidek): "1:00 → 0:59", tugma esa
    // kutish to'liq tugagach chiqadi.
    final wait = (widget.resendAt.difference(now).inMilliseconds / 1000).ceil();
    final expired = widget.expiresAt != null && !widget.expiresAt!.isAfter(now);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (expired && widget.expiredLabel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(widget.expiredLabel!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        if (wait > 0)
          Text(
            widget.waitLabel(widget.format(wait)),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          )
        else
          TextButton(onPressed: widget.busy ? null : widget.onResend, child: Text(widget.resendLabel)),
      ],
    );
  }
}

/// OTP muddatini hisoblaydi: server qiymati (0 < left ≤ 60 daq) ishlatiladi,
/// lekin [cap] (standart 2 daqiqa; TOTP uchun 10 daqiqa) dan oshmaydi.
DateTime otpExpiry({DateTime? serverExpiresAt, int? expiresInSec, Duration cap = const Duration(minutes: 2)}) {
  final now = DateTime.now();
  Duration? left;
  if (serverExpiresAt != null) left = serverExpiresAt.toLocal().difference(now);
  if (left == null && expiresInSec != null) left = Duration(seconds: expiresInSec);
  if (left == null || left <= Duration.zero || left > const Duration(minutes: 60)) return now.add(cap);
  return now.add(left > cap ? cap : left);
}

/// Qayta yuborish vaqti: server `resend_after` (soniya) yoki
/// `resend_available_at`, bo'lmasa 60 soniya.
DateTime otpResendAt({int? resendAfterSec, DateTime? resendAvailableAt}) {
  final now = DateTime.now();
  if (resendAvailableAt != null && resendAvailableAt.toLocal().isAfter(now)) return resendAvailableAt.toLocal();
  if (resendAfterSec != null && resendAfterSec > 0) return now.add(Duration(seconds: resendAfterSec));
  return now.add(const Duration(seconds: 60));
}
