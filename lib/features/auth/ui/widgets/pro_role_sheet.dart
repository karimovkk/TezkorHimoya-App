import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/balanced_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/role_picker.dart';

/// Kasb oynasini ochadi (ro'yxatdan o'tish formasidagi "Advokat yoki
/// yuristmisiz?" bosilganda). Natija: tanlangan rol; oyna yopilsa (surib,
/// tashqarisini bosib yoki "orqaga") — null, rol o'zgarmaydi.
Future<RegisterRole?> showProRoleSheet(BuildContext context, {required RegisterRole current}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<RegisterRole>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: reduce ? AnimationStyle.noAnimation : null,
    builder: (_) => ProRoleSheet(current: current),
  );
}

/// Kasb oynasi (2026-11-20): "Kim bo'lib ishlaysiz?", advokat va yuristni
/// ajratish qoidasi (litsenziya), ikkita rasmli karta — chapda Advokat,
/// o'ngda Yurist ([RolePicker]), ro'yxatdan o'tgach nima bo'lishi haqida
/// izoh va "Mijoz sifatida davom etish".
///
/// Karta bosilsa u tanlangan holda ko'rinadi va oyna o'zi yopiladi (180 ms;
/// "Harakatni kamaytirish"da — darhol). Joriy kasb kartasi tanlangan holda
/// ochiladi; uni bosish rolni o'zgartirmaydi.
class ProRoleSheet extends StatefulWidget {
  const ProRoleSheet({super.key, required this.current});

  /// Formadagi joriy rol (mijoz — hech biri tanlanmagan).
  final RegisterRole current;

  @override
  State<ProRoleSheet> createState() => _ProRoleSheetState();
}

class _ProRoleSheetState extends State<ProRoleSheet> {
  static const _maxWidth = 440.0;
  static const _closeDelay = Duration(milliseconds: 180);

  /// Bosilgan karta (bir marta: oyna yopilguncha boshqasi bosilmaydi).
  RegisterRole? _picked;

  void _pick(RegisterRole r) {
    if (_picked != null) return;
    setState(() => _picked = r);
    HapticFeedback.selectionClick();
    if (MediaQuery.disableAnimationsOf(context)) {
      _close(r);
    } else {
      Future<void>.delayed(_closeDelay, () => _close(r));
    }
  }

  /// Oyna hali ochiq bo'lsa yopiladi (foydalanuvchi o'zi surib yopgan bo'lsa —
  /// ostidagi sahifa yopilib ketmasin).
  void _close(RegisterRole r) {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final media = MediaQuery.of(context);
    final current = widget.current == RegisterRole.client ? null : widget.current;
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _maxWidth, maxHeight: media.size.height * 0.9),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: BalancedText(
                    l.authProSheetTitle,
                    textAlign: TextAlign.center,
                    style: (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(fontWeight: FontWeight.w700),
                    minScale: 0.7,
                  ),
                ),
                const SizedBox(height: 8),
                BalancedText(
                  l.authProSheetRule(l.authRoleAdvocate, l.authRoleLawyer),
                  textAlign: TextAlign.center,
                  style: (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                RolePicker(value: _picked ?? current, onChanged: _pick, enabled: _picked == null),
                const SizedBox(height: 16),
                BalancedText(
                  l.authProSheetNote,
                  textAlign: TextAlign.center,
                  style: (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: _picked == null ? () => _close(RegisterRole.client) : null,
                    child: Text(l.authProStayClient, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
