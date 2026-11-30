import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_input.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_access.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/conflict_check_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_nav.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_page_title.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_phone_row.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_values_row.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/clients_locked_view.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/conflict_matches.dart';

/// "Ziddiyatni tekshirish" — yangi ishdan oldin manfaatlar to'qnashuvi
/// (`POST /conflicts/check`; alohida sahifa, ildiz navigatorida).
///
/// Forma to'plami bilan: tepada glifli bosh, bitta bo'lim — telefon,
/// JShShIR, qarshi tomon, vakillar (har qatorda glif) — kamida bittasi
/// to'ldirilmaguncha pastdagi "Tekshirish" nofaol. Natija shu sahifada: "To'qnashuv
/// topilmadi" (ko'k holat qatori — muvaffaqiyat belgisi emas) yoki
/// mosliklar (ko'pi bilan 8 ta, ilova matni bilan; ish — "Mening
/// ishlarim" ochiq bo'lsa, bazadagi yozuv — mijoz kartasi). Xato — sahifada,
/// qayta urinish mumkin. Maydon o'zgarsa eski natija yo'qoladi. JShShIR va
/// telefon saqlanmaydi va log qilinmaydi.
///
/// Web: `ConflictModal` (`components/portal/ClientsPanel.tsx`), `ConflictCheck` (desk).
class ConflictCheckScreen extends ConsumerStatefulWidget {
  const ConflictCheckScreen({super.key});

  @override
  ConsumerState<ConflictCheckScreen> createState() => _ConflictCheckScreenState();
}

class _ConflictCheckScreenState extends ConsumerState<ConflictCheckScreen> {
  final _phone = TextEditingController();
  final _pinfl = TextEditingController();
  final _opponent = TextEditingController();
  final _representativeDraft = TextEditingController();
  final _scroll = ScrollController();
  final _resultKey = GlobalKey();
  List<String> _representatives = const [];
  bool _tried = false;

  static const pinflLength = 14;

  @override
  void dispose() {
    for (final c in [_phone, _pinfl, _opponent, _representativeDraft]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  bool get _filled =>
      [_phone, _pinfl, _opponent, _representativeDraft].any((c) => c.text.trim().isNotEmpty) ||
      _representatives.isNotEmpty;

  void _edited() {
    ref.read(conflictCheckProvider.notifier).reset();
    setState(() {});
  }

  String? _phoneError(AppLocalizations l) {
    final text = _phone.text.trim();
    return _tried && text.isNotEmpty && !isValidUzPhone(text) ? l.commonPhoneInvalid : null;
  }

  String? _pinflError(AppLocalizations l) {
    final digits = _digits(_pinfl.text);
    return _tried && digits.isNotEmpty && digits.length != pinflLength ? l.sellerClientsPinflInvalid : null;
  }

  Future<void> _run() async {
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _representatives = ClientInput.mergeValues(_representatives, _representativeDraft.text.split(RegExp(r'[,;\n]')));
      _representativeDraft.clear();
    });
    if (_phoneError(l) != null || _pinflError(l) != null) return;
    final phone = _phone.text.trim();
    await ref
        .read(conflictCheckProvider.notifier)
        .run(
          ConflictQuery(
            phone: phone.isEmpty ? '' : normUzPhone(phone),
            pinfl: _digits(_pinfl.text),
            opponent: _opponent.text.trim(),
            representatives: _representatives,
          ),
        );
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _resultKey.currentContext;
      if (!mounted || ctx == null) return;
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.1,
          duration: motionDurationOf(context, const Duration(milliseconds: 300)),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  /// Moslikni ochish: ish — "Mening ishlarim" ochiq bo'lsa; bazadagi yozuv — mijoz kartasi.
  bool _canOpen(ConflictMatch m, bool casesOpen) =>
      (m.caseId.isNotEmpty && casesOpen) || (m.caseId.isEmpty && m.clientRecordId.isNotEmpty);

  void _open(ConflictMatch m, bool casesOpen) {
    if (m.caseId.isNotEmpty && casesOpen) {
      openRoute(context, Routes.caseDetail(m.caseId));
    } else if (m.clientRecordId.isNotEmpty) {
      unawaited(SellerClientsNav.openClient(context, m.clientRecordId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final (open, limited, casesOpen) = ref.watch(
      sessionProvider.select((s) => (ClientAccess.open(s), s.sellerLimited, ClientAccess.cases(s))),
    );
    if (!open) {
      return Scaffold(
        appBar: AppBar(actions: const [HelpAction()], title: ClientPageTitle(l.sellerClientsCheckTitle)),
        body: ClientsLockedView(limited: limited),
      );
    }
    final state = ref.watch(conflictCheckProvider);
    final result = state.result;
    final error = state.error;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    return FormScaffold(
      title: l.sellerClientsCheckTitle,
      controller: _scroll,
      hero: FormHero(
        image: 'assets/images/glyphs/shield_check.png',
        title: l.sellerClientsCheckTitle,
        lead: l.sellerClientsCheckHeroLead,
      ),
      saveBar: FormSaveBar(
        key: const ValueKey('seller-clients-check-run'),
        label: l.sellerClientsCheckRun,
        icon: AppIcons.shieldCheck,
        state: state.busy ? FormSaveState.busy : FormSaveState.idle,
        onPressed: _filled ? _run : null,
      ),
      children: [
        FormSection(
          footer: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(l.sellerClientsCheckNeedOne, style: muted),
          ),
          children: [
            ClientPhoneRow(
              fieldKey: const ValueKey('seller-clients-check-phone'),
              label: l.sellerClientsPhone,
              controller: _phone,
              error: _phoneError(l),
              enabled: !state.busy,
              onChanged: (_) => _edited(),
            ),
            FormTextRow(
              key: const ValueKey('seller-clients-check-pinfl'),
              icon: AppIcons.idCard,
              label: l.sellerClientsPinfl,
              controller: _pinfl,
              hint: l.sellerClientsPinflHint,
              error: _pinflError(l),
              enabled: !state.busy,
              keyboardType: TextInputType.number,
              textCapitalization: TextCapitalization.none,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(pinflLength)],
              textInputAction: TextInputAction.next,
              onChanged: (_) => _edited(),
            ),
            FormTextRow(
              key: const ValueKey('seller-clients-check-opponent'),
              icon: AppIcons.shieldWarning,
              label: l.sellerClientsOpponent,
              controller: _opponent,
              hint: l.sellerClientsValueHint,
              enabled: !state.busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _edited(),
            ),
            ClientValuesRow(
              fieldKey: const ValueKey('seller-clients-check-representatives'),
              icon: AppIcons.group,
              label: l.sellerClientsRepresentatives,
              values: _representatives,
              draft: _representativeDraft,
              hint: l.sellerClientsValueHint,
              enabled: !state.busy,
              onDraftChanged: _edited,
              onChanged: (v) => setState(() => _representatives = v),
            ),
          ],
        ),
        if (result != null && !result.potential)
          StateBar(
            key: _resultKey,
            icon: AppIcons.shieldCheck,
            title: l.sellerClientsCheckClearTitle,
            text: l.sellerClientsCheckClearText,
          ),
        if (result != null && result.potential)
          Column(
            key: _resultKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StateBar(
                // Ko'k uchburchak (shield_warning.png rasmida tepada begona chiziq bor).
                icon: AppIcons.warning,
                title: l.sellerClientsConflictTitle,
                text: l.sellerClientsCheckFoundText,
              ),
              if (result.matches.isNotEmpty) ...[
                const SizedBox(height: 8),
                AppCard(
                  key: const ValueKey('seller-clients-check-matches'),
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                  child: ConflictMatches(
                    result: result,
                    canOpen: (m) => _canOpen(m, casesOpen),
                    onOpen: (m) => _open(m, casesOpen),
                  ),
                ),
              ],
            ],
          ),
        if (error != null)
          StateBar(
            key: _resultKey,
            icon: AppIcons.warning,
            title: l.sellerClientsCheckError,
            text: errorText(context, error),
            tone: StateBarTone.danger,
          ),
      ],
    );
  }
}
