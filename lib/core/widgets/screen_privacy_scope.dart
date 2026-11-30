import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

/// Himoyalangan hudud: shu vidjet ko'rinib turgan paytda (va faqat shunda)
/// ekran rasmi, ekran yozuvi va uzatish taqiqlanadi ([screenPrivacyProvider]).
/// Ichidagi maxfiy matn [ProtectedContent] bilan o'raladi.
///
/// "Ko'rinib turibdi" — `TickerMode` yoqiq: ustiga to'liq sahifa ochilsa
/// (o'tish tugagach) yoki tab almashsa — o'chadi; oyna va pastki oyna ustida
/// bo'lsa (sahifa orqada ko'rinib turadi) — yoqiq qoladi; orqaga
/// qaytilganda (o'tish boshlanishi bilan) yana yoqiladi; yopilganda —
/// o'chadi (oxirgi egasi ketgach 300 ms dan keyin).
///
/// Ekran rasmi olinsa (iOS xabar beradi) — qisqa xabar: rasmda matn yo'q.
class ScreenPrivacyScope extends ConsumerStatefulWidget {
  const ScreenPrivacyScope({super.key, required this.child});

  final Widget child;

  /// Ekran rasmi xabarlari orasidagi eng qisqa vaqt.
  static const snackGap = Duration(seconds: 2);

  /// Yuqorida himoyalangan hudud bormi ([ProtectedContent] tekshiruvi).
  static bool isIn(BuildContext context) => context.getInheritedWidgetOfExactType<_ScreenPrivacyMarker>() != null;

  @override
  ConsumerState<ScreenPrivacyScope> createState() => _ScreenPrivacyScopeState();
}

class _ScreenPrivacyScopeState extends ConsumerState<ScreenPrivacyScope> {
  /// `dispose` da `ref` ishlatilmaydi — boshqaruvchi oldindan olinadi.
  late final ScreenPrivacyController _controller = ref.read(screenPrivacyProvider.notifier);
  StreamSubscription<void>? _shots;
  ValueListenable<TickerModeData>? _mode;
  bool _holding = false;
  DateTime? _lastSnack;

  @override
  void initState() {
    super.initState();
    _shots = _controller.screenshots.listen((_) => _onScreenshot());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = TickerMode.getValuesNotifier(context);
    if (!identical(next, _mode)) {
      _mode?.removeListener(_sync);
      _mode = next..addListener(_sync);
    }
    _sync();
  }

  void _sync() {
    final visible = _mode?.value.enabled ?? true;
    if (visible == _holding) return;
    _holding = visible;
    visible ? _controller.hold(this) : _controller.release(this);
  }

  void _onScreenshot() {
    if (!mounted || !_holding) return;
    final now = DateTime.now();
    final last = _lastSnack;
    if (last != null && now.difference(last) < ScreenPrivacyScope.snackGap) return;
    _lastSnack = now;
    showSnack(context, AppLocalizations.of(context).screenPrivacyScreenshot);
  }

  @override
  void dispose() {
    _mode?.removeListener(_sync);
    unawaited(_shots?.cancel());
    if (_holding) _controller.release(this);
    _holding = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ScreenPrivacyMarker(child: widget.child);
}

class _ScreenPrivacyMarker extends InheritedWidget {
  const _ScreenPrivacyMarker({required super.child});

  @override
  bool updateShouldNotify(_ScreenPrivacyMarker oldWidget) => false;
}
