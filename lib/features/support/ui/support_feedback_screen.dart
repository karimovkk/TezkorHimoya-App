import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/feedback_form.dart';
import 'package:tezkor_himoya_app/features/support/logic/feedback_shot.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_feedback_controller.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/feedback_widgets.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_page_title.dart';

/// `/support/new?kind=feedback` — «Xato va takliflar» sahifasimi
/// (`SupportNewTicketScreen` shunga qarab shu sahifani ko'rsatadi).
bool isSupportFeedbackRoute(BuildContext context) {
  try {
    return GoRouterState.of(context).uri.queryParameters['kind'] == 'feedback';
  } catch (_) {
    return false;
  }
}

/// Skrinshot tanlovchi (testlarda soxta; standart — galereya va siqish).
typedef FeedbackShotPicker = Future<FeedbackShot?> Function();

/// «Xato va takliflar» (web `dash/FeedbackPage`, 2026-11-23) — mijoz, advokat
/// va yurist uchun bitta sahifa: murojaat turi (xato / taklif / boshqa),
/// bo'lim (pastki oynada), qisqa mavzu (≥ 3), tafsilot (≥ 10, ko'pi bilan
/// 1000), ixtiyoriy skrinshot (galereyadan, JPEG'ga siqiladi), «Javob tayyor
/// bo'lganda bildirishnoma yuborilsin». Yuborilgach raqam bilan qisqa xabar
/// va forma tozalanadi; pastda — yuborilgan murojaatlar (bosilsa — yozishma)
/// va maslahatlar. Yozilgan matn bilan chiqishda tasdiq so'raladi.
class SupportFeedbackScreen extends ConsumerStatefulWidget {
  const SupportFeedbackScreen({super.key, this.pickShot = pickFeedbackShot});

  final FeedbackShotPicker pickShot;

  @override
  ConsumerState<SupportFeedbackScreen> createState() => _SupportFeedbackScreenState();
}

class _SupportFeedbackScreenState extends ConsumerState<SupportFeedbackScreen> {
  final _subject = TextEditingController();
  final _details = TextEditingController();
  FeedbackKind _kind = FeedbackKind.bug;
  String _module = '';
  FeedbackShot? _shot;
  bool _shotBusy = false;
  String _shotError = '';
  bool _notify = true;
  bool _tried = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _subject.addListener(_onText);
    _details.addListener(_onText);
  }

  @override
  void dispose() {
    _subject.dispose();
    _details.dispose();
    super.dispose();
  }

  void _onText() {
    setState(() {});
    ref.read(supportFeedbackProvider.notifier).clearError();
  }

  bool get _dirty => _subject.text.trim().isNotEmpty || _details.text.trim().isNotEmpty || _shot != null;

  List<FeedbackModule> _modules() => feedbackModulesFor(ref.read(sessionProvider).user?.appRole);

  FeedbackModule _selectedModule(List<FeedbackModule> modules) =>
      modules.firstWhere((m) => m.key == _module, orElse: () => modules.first);

  void _clear() {
    _subject.clear();
    _details.clear();
    setState(() {
      _kind = FeedbackKind.bug;
      _module = '';
      _shot = null;
      _shotError = '';
      _notify = true;
      _tried = false;
    });
  }

  Future<void> _pickShot() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _shotBusy = true;
      _shotError = '';
    });
    try {
      final shot = await widget.pickShot();
      if (!mounted) return;
      if (shot != null) setState(() => _shot = shot);
    } on FeedbackShotError catch (e) {
      if (mounted) {
        setState(
          () => _shotError = e.problem == FeedbackShotProblem.tooBig ? l.supportFbShotTooBig : l.supportFbShotBadType,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _shotError = l.supportFbShotBadType);
    } finally {
      if (mounted) setState(() => _shotBusy = false);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _tried = true);
    if (_subject.text.trim().length < feedbackSubjectMin || _details.text.trim().length < feedbackDetailsMin) return;
    final l = AppLocalizations.of(context);
    String idOf(SupportTicket t) => t.workId.isNotEmpty ? t.workId : (t.id.length > 8 ? t.id.substring(0, 8) : t.id);
    // 2026-11-28 (15-band): "Yuborilmoqda…" → "Murojaatingiz yuborildi" oynasi; xato — formaning o'zida.
    final module = _selectedModule(_modules());
    final ticket = await runProcessSheet(
      context,
      task: () => ref
          .read(supportFeedbackProvider.notifier)
          .submit(
            kind: _kind,
            module: module,
            subject: _subject.text,
            details: _details.text,
            notifyWhenAnswered: _notify,
            shot: _shot,
          ),
      failed: (t) => t == null,
      text: l.supportFbProcessText,
      doneTitle: l.supportFbSentPlain,
      doneText: (t) => t == null || idOf(t).isEmpty ? l.supportFbDoneTextPlain : l.supportFbDoneText(idOf(t)),
    );
    if (!mounted || ticket == null) return;
    _clear();
  }

  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    // `pop` (maybePop emas): PopScope tasdiqni qayta so'ramasin.
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final st = ref.watch(supportFeedbackProvider);
    final seller = ref.watch(sessionProvider.select((s) => s.user?.isSeller ?? false));
    final modules = _modules();
    final module = _selectedModule(modules);
    final busy = st.submitting;
    final subjectError = _tried && _subject.text.trim().length < feedbackSubjectMin ? l.supportFbNeedSubject : null;
    final detailsError = _tried && _details.text.trim().length < feedbackDetailsMin ? l.supportFbNeedDetails : null;
    final label = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700);

    return PopScope(
      canPop: _leaving || !_dirty || busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: Scaffold(
        appBar: AppBar(title: SupportPageTitle(l.supportFbTitle)),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(16, 12, 16, 28 + MediaQuery.paddingOf(context).bottom),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBadge(icon: AppIcons.duoLightbulb, size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.supportFbHeading,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.supportFbLead,
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(l.supportFbKind, style: label),
            const SizedBox(height: 8),
            FeedbackKindPicker(value: _kind, onChanged: busy ? null : (k) => setState(() => _kind = k)),
            const SizedBox(height: 18),
            AppSelectField<String>(
              value: module.key,
              label: l.supportFbSection,
              sheetTitle: l.supportFbSection,
              prefixIcon: AppIcons.layers,
              fitValue: true,
              options: [
                for (final m in modules)
                  SelectOption(
                    value: m.key,
                    label: feedbackModuleLabel(l, m.key, seller: seller),
                  ),
              ],
              onChanged: busy ? null : (v) => setState(() => _module = v ?? ''),
            ),
            const SizedBox(height: 18),
            Text(l.supportFbSubject, style: label),
            const SizedBox(height: 8),
            _Field(
              controller: _subject,
              hint: l.supportFbSubjectHint,
              error: subjectError,
              enabled: !busy,
              maxLength: feedbackSubjectMax,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: Text(l.supportFbDetails, style: label)),
                const SizedBox(width: 8),
                Text(
                  '${_details.text.length}\u00A0/\u00A0$feedbackDetailsMax',
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _Field(
              controller: _details,
              hint: l.supportFbDetailsHint,
              error: detailsError,
              enabled: !busy,
              maxLength: feedbackDetailsMax,
              minLines: 4,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 16),
            Text(l.supportFbShot, style: label),
            const SizedBox(height: 8),
            FeedbackShotField(
              shot: _shot,
              busy: _shotBusy,
              error: _shotError,
              onPick: busy ? null : _pickShot,
              onRemove: busy ? null : () => setState(() => _shot = null),
            ),
            const SizedBox(height: 12),
            TickCheckbox(
              value: _notify,
              onChanged: busy ? null : (v) => setState(() => _notify = v),
              label: Text(l.supportFbNotify, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.schedule, size: 16, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(l.supportFbEta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ),
              ],
            ),
            if (st.error != null) ...[
              const SizedBox(height: 12),
              Text(
                errorText(context, st.error),
                style: theme.textTheme.bodySmall?.copyWith(color: cs.error, height: 1.35),
              ),
            ],
            const SizedBox(height: 16),
            WideButton(label: l.supportFbSend, icon: AppIcons.paperPlane, busy: busy, onPressed: busy ? null : _submit),
            const SizedBox(height: 8),
            WideButton(label: l.supportFbClear, kind: WideButtonKind.secondary, onPressed: busy ? null : _clear),
            const SizedBox(height: 26),
            const _FeedbackHistory(),
            const SizedBox(height: 22),
            const FeedbackTips(),
          ],
        ),
      ),
    );
  }
}

/// Matn maydoni: yo'riqnoma bir necha qatorga o'raladi ("…" yo'q), xato ostida.
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.error,
    required this.enabled,
    required this.maxLength,
    this.minLines,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String hint;
  final String? error;
  final bool enabled;
  final int maxLength;
  final int? minLines;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    minLines: minLines,
    maxLines: maxLines,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
    decoration: InputDecoration(
      hintText: hint,
      // Yo'riqnoma to'liq ko'rinsin (tor ekran, katta matn) — kerak bo'lsa bir necha qator.
      hintMaxLines: 6,
      errorText: error,
      errorMaxLines: 3,
      border: const OutlineInputBorder(),
    ),
  );
}

/// «Yuborilgan murojaatlar» (web `lfb-list`): oxirgi 6 tasi — raqam va tur,
/// holat (ko'rib chiqilmoqda / hal qilindi), mavzu va sana; bosilsa — yozishma.
class _FeedbackHistory extends ConsumerWidget {
  const _FeedbackHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final value = ref.watch(feedbackTicketsProvider);
    final title = Text(l.supportFbList, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700));
    Widget body;
    if (value.hasError && !value.hasValue) {
      body = AppCard(
        child: Row(
          children: [
            IconTile(icon: AppIcons.warning, size: 36, color: theme.colorScheme.error),
            const SizedBox(width: 12),
            Expanded(child: Text(l.supportFbListError, style: theme.textTheme.bodyMedium)),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => ref.invalidate(feedbackTicketsProvider),
              child: Text(l.commonRetry),
            ),
          ],
        ),
      );
    } else if (!value.hasValue) {
      body = const Column(
        children: [Skeleton(height: 64, radius: 16), SizedBox(height: 8), Skeleton(height: 64, radius: 16)],
      );
    } else if (value.value!.isEmpty) {
      body = AppCard(
        child: Row(
          children: [
            const IconTile(icon: AppIcons.inbox, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.supportFbListEmpty, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    l.supportFbListEmptyText,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      final items = value.value!.take(6).toList();
      body = AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (i, t) in items.indexed) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              _HistoryRow(ticket: t),
            ],
          ],
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [title, const SizedBox(height: 10), body]);
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = ticket;
    final done = t.isClosed;
    final kind = feedbackKindText(l, FeedbackKind.ofSource(t.source)).title;
    final head = [if (t.workId.isNotEmpty) t.workId, kind].join(' · ');
    final subject = t.title.isNotEmpty ? t.title : t.description;
    return InkWell(
      onTap: t.id.isEmpty ? null : () => context.push(Routes.supportTicket(t.id)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(head, style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      done ? AppIcons.success : AppIcons.hourglass,
                      size: 14,
                      color: done ? cs.primary : cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      done ? l.supportFbResolved : l.supportFbInReview,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: done ? cs.primary : cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (subject.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(subject, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            ],
            if (t.createdAt != null) ...[
              const SizedBox(height: 2),
              Text(formatDateTime(t.createdAt), style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ],
        ),
      ),
    );
  }
}
