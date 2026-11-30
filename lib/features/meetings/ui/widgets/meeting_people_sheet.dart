import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_labels.dart';

/// Ishtirokchilarni tanlash oynasi (pastdan): qidiruv (ism, telefon yoki ID —
/// `core/calls/invite_search.dart`: xodim qidiruvi yopiq bo'lsa advokat va
/// yuristlar hamda o'z mijozlaringiz), natijada bosib tanlash/olib tashlash,
/// pastda «Tayyor · N». Natija — tanlanganlar (null — yopildi). Odam qidirish
/// hisobga yopiq bo'lsa (tashqi advokat) — qidiruv maydonisiz sabab va «Yopish».
Future<List<InviteCandidate>?> showMeetingPeopleSheet(
  BuildContext context, {
  required List<InviteCandidate> selected,
}) => showActionSheet<List<InviteCandidate>>(context, builder: (_) => MeetingPeopleSheet(selected: selected));

class MeetingPeopleSheet extends ConsumerStatefulWidget {
  const MeetingPeopleSheet({super.key, required this.selected});

  final List<InviteCandidate> selected;

  /// Yozish to'xtagach shuncha kutib qidiriladi.
  static const debounce = Duration(milliseconds: 300);

  @override
  ConsumerState<MeetingPeopleSheet> createState() => _MeetingPeopleSheetState();
}

class _MeetingPeopleSheetState extends ConsumerState<MeetingPeopleSheet> {
  final _query = TextEditingController();
  late final Map<String, InviteCandidate> _picked = {for (final p in widget.selected) p.id: p};
  List<InviteCandidate> _results = const [];
  bool _loading = false;
  Object? _error;
  Timer? _timer;
  int _seq = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQuery(String q) {
    _timer?.cancel();
    if (q.trim().isEmpty) {
      _seq++;
      setState(() {
        _results = const [];
        _loading = false;
        _error = null;
      });
      return;
    }
    _timer = Timer(MeetingPeopleSheet.debounce, _search);
  }

  Future<void> _search() async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    final seq = ++_seq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final found = await ref.read(inviteSearchProvider).search(q);
      if (!mounted || seq != _seq) return;
      setState(() {
        _results = found;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _toggle(InviteCandidate p) => setState(() {
    if (_picked.remove(p.id) == null) _picked[p.id] = p;
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Oyna balandligi: ekranning ko'pi bilan 88 %i (klaviatura ochiq bo'lsa — qolgan joy).
    final mq = MediaQuery.of(context);
    final maxHeight = math.max(320.0, (mq.size.height - mq.viewInsets.bottom) * 0.88);
    final q = _query.text.trim();
    // Odam qidirish hisobga yopiq (tashqi advokat, 403 `external_seller_search_forbidden`).
    final closed = ref.watch(peopleSearchClosedProvider);
    if (closed) return _ClosedBody(maxHeight: maxHeight);
    final Widget body;
    if (q.isEmpty) {
      body = _Note(icon: AppIcons.search, text: l.meetingsPickHint);
    } else if (_loading && _results.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 2.5))),
      );
    } else if (_error != null) {
      body = _Note(
        icon: AppIcons.warning,
        text: errorText(context, _error),
        action: TextButton(onPressed: () => unawaited(_search()), child: Text(l.commonRetry)),
      );
    } else if (_results.isEmpty) {
      body = _Note(icon: AppIcons.searchOff, text: l.meetingsPickEmpty);
    } else {
      body = ListView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: _results.length,
        itemBuilder: (_, i) {
          final p = _results[i];
          return _PersonRow(person: p, selected: _picked.containsKey(p.id), onTap: () => _toggle(p));
        },
      );
    }
    final n = _picked.length;
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: FitText(
                l.meetingsPickTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
                minScale: 0.6,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppTextField(
                controller: _query,
                hint: l.meetingsPickSearch,
                autofocus: true,
                textInputAction: TextInputAction.search,
                prefix: const Icon(AppIcons.search),
                onChanged: _onQuery,
                onSubmitted: (_) {
                  _timer?.cancel();
                  unawaited(_search());
                },
              ),
            ),
            if (_loading && _results.isNotEmpty)
              const Padding(padding: EdgeInsets.fromLTRB(20, 6, 20, 0), child: LinearProgressIndicator(minHeight: 2))
            else
              const SizedBox(height: 8),
            Flexible(child: body),
            Divider(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: WideButton(
                label: n == 0 ? l.meetingsPickDone : l.meetingsPickDoneCount(n),
                icon: AppIcons.check,
                onPressed: () => Navigator.of(context).pop(_picked.values.toList()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Natijadagi odam: avatar, ism, guruh va yashirilgan telefon; o'ngda belgi.
/// Butun qator bosiladi (≥ 56 pt).
class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.person, required this.selected, required this.onTap});

  final InviteCandidate person;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sub = [
      MeetingLabels.role(l, person.role),
      if (person.maskedPhone.isNotEmpty) person.maskedPhone,
      if (person.publicId.isNotEmpty) person.publicId,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Semantics(
      button: true,
      selected: selected,
      label: person.label,
      hint: selected ? l.meetingsPickSelected : null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  PersonAvatar(name: person.name, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FitText(
                          person.label,
                          style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                          minScale: 0.7,
                        ),
                        if (sub.isNotEmpty)
                          FitText(
                            sub,
                            style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                            minScale: 0.7,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    selected ? AppIcons.successFill : AppIcons.radioOff,
                    size: 26,
                    color: selected ? cs.primary : cs.outline,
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

/// Odam qidirish hisobga yopiq ([peopleSearchClosedProvider]): qidiruv
/// maydonisiz — qulf belgisi, sabab va "Yopish" (tanlov o'zgarmaydi).
class _ClosedBody extends StatelessWidget {
  const _ClosedBody({required this.maxHeight});

  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EmptyView(icon: AppIcons.duoLock, message: l.meetingsPeopleSearchClosed),
              WideButton(
                label: l.commonClose,
                kind: WideButtonKind.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Oynadagi izoh (bo'sh qidiruv, natija yo'q, xato).
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 28, color: cs.onSurfaceVariant),
          const SizedBox(height: 8),
          FitText(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant),
            minScale: 0.7,
          ),
          if (action != null) ...[const SizedBox(height: 4), action!],
        ],
      ),
    );
  }
}
