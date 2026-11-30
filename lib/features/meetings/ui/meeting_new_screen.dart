import 'dart:async';

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/call_permissions.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/meetings/data/meetings_repository.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_actions.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_labels.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_people_sheet.dart';

/// «Yangi uchrashuv» (web `MeetingLauncher` formasi; `MaterialPageRoute` —
/// «Uchrashuvlar» sahifasidan): nom (ixtiyoriy — yozilmasa «{ism} bilan video
/// uchrashuv» / «{ism} va yana {n} kishi bilan …»), ishtirokchilar (kamida
/// bitta — pastki oynada qidiriladi), pastda «Uchrashuvni boshlash» — forma
/// to'plamida (`FormScaffold`, glifli bosh va kartalar).
///
/// Boshlash: `POST /secure-chats {client_user_id: birinchi tanlangan,
/// seller_user_id: men}` → `POST /secure-chats/{room}/calls {call_type: video,
/// title, participant_user_ids, max_duration_minutes: 60}` → qo'ng'iroq
/// (men — tashkilotchi), sahifa yopiladi (natija — true). Xatolar: 402 —
/// tugma ustida neytral izoh («Bu imkoniyat hisobingizda hozircha
/// yoqilmagan.»); 403 — forma yashiriladi
/// (shu sessiyada «Yangi uchrashuv» ham); 405/501 — «Bu imkoniyat hali
/// yoqilmagan»; qolgani — tugma ustida xato matni (qayta bosish mumkin).
class MeetingNewScreen extends ConsumerStatefulWidget {
  const MeetingNewScreen({super.key});

  @override
  ConsumerState<MeetingNewScreen> createState() => _MeetingNewScreenState();
}

class _MeetingNewScreenState extends ConsumerState<MeetingNewScreen> {
  final _title = TextEditingController();
  final _people = <InviteCandidate>[];
  bool _busy = false;
  bool _needPeople = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _title.addListener(_onTitle);
  }

  @override
  void dispose() {
    _title.removeListener(_onTitle);
    _title.dispose();
    super.dispose();
  }

  void _onTitle() {
    if (mounted) setState(() {});
  }

  String _autoTitle(AppLocalizations l) => MeetingRules.autoTitle(
    [for (final p in _people) p.name],
    one: l.meetingsDefaultTitle,
    many: l.meetingsDefaultTitleMore,
    none: l.meetingsDefaultTitleNoName,
  );

  Future<void> _pick() async {
    final picked = await showMeetingPeopleSheet(context, selected: List.of(_people));
    if (picked == null || !mounted) return;
    setState(() {
      _people
        ..clear()
        ..addAll(picked);
      if (_people.isNotEmpty) _needPeople = false;
    });
  }

  void _remove(InviteCandidate p) => setState(() => _people.removeWhere((x) => x.id == p.id));

  Future<void> _start() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    if (_people.isEmpty) {
      setState(() => _needPeople = true);
      return;
    }
    final title = _title.text.trim().isNotEmpty ? _title.text.trim() : _autoTitle(l);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final session = await ref
          .read(meetingActionsProvider)
          .create(participantIds: [for (final p in _people) p.id], title: title);
      if (!mounted) return;
      // Avval sahifa yopiladi, keyin qo'ng'iroq ochiladi (qo'ng'iroq ekrani
      // ildiz navigatorida — uni yopib qo'ymaslik uchun tartib shunday).
      final calls = ref.read(activeCallProvider.notifier);
      final nav = Navigator.of(context);
      if (nav.canPop()) nav.pop(true);
      unawaited(calls.open(session));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      switch (meetingCreateFailureOf(e)) {
        case MeetingCreateFailure.notEnabled:
          setState(() => _error = l.commonFeatureUnavailable);
        case MeetingCreateFailure.forbidden:
          ref.read(meetingHostRefusedProvider.notifier).refuse();
        case MeetingCreateFailure.unavailable:
          setState(() => _error = l.meetingsBackendMissing);
        case MeetingCreateFailure.other:
          setState(() => _error = '${l.meetingsStartFailed}. ${errorText(context, e)}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final allowed = ref.watch(callHostAllowedProvider) && !ref.watch(meetingHostRefusedProvider);
    if (!allowed) {
      return Scaffold(
        appBar: AppBar(
          actions: const [HelpAction()],
          centerTitle: false,
          title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.meetingsNew, maxLines: 1)),
        ),
        body: EmptyView(icon: AppIcons.duoLock, message: l.meetingsNoPermission),
      );
    }
    return _form(context);
  }

  /// Forma to'plamida (2026-11-24, "shablon ko'rinish yo'q"): glifli bosh, nom
  /// kartasi (yozilmasa — avtomatik nom izohi), "Ishtirokchilar" kartasi —
  /// tanlanganlar va karta ichidagi "Ishtirokchi qo'shish" qatori (yolg'iz
  /// tugma emas), xato — qizil holat qatori; pastda bitta "Uchrashuvni
  /// boshlash" (ustida — davomiylik chegarasi).
  Widget _form(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final auto = _autoTitle(l);
    final autoNote = _people.isNotEmpty && _title.text.trim().isEmpty;
    return FormScaffold(
      title: l.meetingsNew,
      hero: FormHero(image: 'assets/images/glyphs/video.png', title: l.meetingsNew, lead: l.meetingsNewLead),
      saveBar: FormSaveBar(
        key: const ValueKey('meeting-start'),
        label: l.meetingsStart,
        icon: AppIcons.videoFill,
        state: _busy ? FormSaveState.busy : FormSaveState.idle,
        caption: l.meetingsLimit(MeetingsRepository.maxDurationMinutes),
        onPressed: _busy ? null : () => unawaited(_start()),
      ),
      children: [
        FormSection(
          footer: autoNote
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    l.meetingsNameAuto(auto),
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                  ),
                )
              : null,
          children: [
            FormTextRow(
              key: const ValueKey('meeting-title'),
              icon: AppIcons.edit,
              label: l.meetingsNameLabel,
              // Avtomatik nom — ostidagi izohda (yo'riqnomada takrorlanmaydi).
              hint: l.meetingsNameHint,
              controller: _title,
              textInputAction: TextInputAction.done,
              // Hisoblagichsiz chegara (forma toza turadi).
              inputFormatters: [LengthLimitingTextInputFormatter(120)],
              enabled: !_busy,
            ),
          ],
        ),
        FormSection(
          title: l.meetingsPeopleLabel,
          caption: l.meetingsSellerHint,
          dividerIndent: 68,
          footer: _needPeople ? Semantics(liveRegion: true, child: FormRowError(l.meetingsPeopleNeed)) : null,
          children: [
            for (final p in _people) _PickedRow(person: p, onRemove: _busy ? null : () => _remove(p)),
            _AddRow(
              key: const ValueKey('meeting-add-people'),
              label: _people.isEmpty ? l.meetingsPeopleAdd : l.meetingsPeopleMore,
              onTap: _busy ? null : () => unawaited(_pick()),
            ),
          ],
        ),
        if (_error.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: StateBar(icon: AppIcons.warning, title: '', text: _error, tone: StateBarTone.danger),
          ),
      ],
    );
  }
}

/// Karta ichidagi "Ishtirokchi qo'shish" qatori: chapda glif, ko'k qalin nom
/// (≥ 56 pt, butun qator bosiladi).
class _AddRow extends StatelessWidget {
  const _AddRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final fg = onTap == null ? cs.onSurfaceVariant : blue;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Center(
                      child: TintedGlyph(image: 'assets/images/glyphs/person_add.png', size: 26, color: fg),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FitText(
                      label,
                      minScale: 0.6,
                      style: theme.textTheme.titleSmall!.copyWith(color: fg, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tanlangan ishtirokchi: avatar, ism, guruh; o'ngda «olib tashlash» (48 pt).
class _PickedRow extends StatelessWidget {
  const _PickedRow({required this.person, required this.onRemove});

  final InviteCandidate person;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sub = [
      MeetingLabels.role(l, person.role),
      if (person.maskedPhone.isNotEmpty) person.maskedPhone,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 0, 8),
      child: Row(
        children: [
          PersonAvatar(name: person.name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Uzun ism (320 pt, katta matn) karta ichida ham bo'linmaydi — shrift kichrayadi.
                FitText(
                  person.label,
                  style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                  minScale: 0.55,
                ),
                if (sub.isNotEmpty)
                  FitText(sub, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant), minScale: 0.55),
              ],
            ),
          ),
          IconButton(
            tooltip: l.meetingsPeopleRemove(person.label),
            onPressed: onRemove,
            icon: Icon(AppIcons.close, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
