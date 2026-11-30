import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_host_tools.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';

/// Taklif oynasi natijasi.
enum CallInviteResult {
  /// Hamma taklif yuborildi.
  sent,

  /// Taklif bu hisobga yopiq (403) — tugma yo'qoldi.
  gone,
}

/// "Odam qo'shish" oynasini ochadi.
Future<CallInviteResult?> showCallInviteSheet(BuildContext context, {required CallSession session}) =>
    showCallFloatingSheet<CallInviteResult>(context, builder: (_) => CallInviteSheet(session: session));

/// Uchrashuvga odam taklif qilish (web `CallRoom.tsx` `sendInvites`,
/// `lib/inviteSearch.ts`): advokatlar va o'z mijozlari orasidan ism, telefon
/// yoki Tezkor Himoya ID bo'yicha qidiriladi ([InviteSearch]); bir nechta
/// odam tanlanadi va navbat bilan taklif qilinadi. Qisman xato — "N ta
/// taklif yuborilmadi" (yuborilmaganlar tanlovda qoladi, tugma — qayta
/// urinish). Qo'ng'iroqdagilar, taklif qilinganlar va o'zim natijada yo'q.
///
/// Odam qidirish hisobga yopiq bo'lsa ([peopleSearchClosedProvider], tashqi
/// advokat) — qidiruv maydonisiz faqat sabab: "Odam qidirish hisobingiz
/// uchun yopiq".
class CallInviteSheet extends ConsumerStatefulWidget {
  const CallInviteSheet({super.key, required this.session});

  final CallSession session;

  /// Yozish to'xtagach qidiruv shuncha kutadi.
  static const debounce = Duration(milliseconds: 300);

  @override
  ConsumerState<CallInviteSheet> createState() => _CallInviteSheetState();
}

class _CallInviteSheetState extends ConsumerState<CallInviteSheet> {
  final _query = TextEditingController();
  Timer? _debounce;
  int _seq = 0;

  /// Natija: null — qidirilmagan (bo'sh so'rov).
  List<InviteCandidate>? _results;
  bool _loading = false;
  Object? _error;

  /// Tanlanganlar (tartib bilan).
  final _picks = <InviteCandidate>[];

  /// Oxirgi yuborishda yuborilmaganlar soni.
  int _failed = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(callHostToolsProvider(widget.session).notifier).clearError();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  List<String> _exclude() {
    final info = ref.read(callMetaProvider(widget.session));
    return [for (final p in info?.participants ?? const []) p.userId, for (final p in _picks) p.id];
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(CallInviteSheet.debounce, () => unawaited(_search()));
    setState(() {});
  }

  Future<void> _search() async {
    final q = _query.text.trim();
    final seq = ++_seq;
    if (q.isEmpty) {
      setState(() {
        _results = null;
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final found = await ref.read(inviteSearchProvider).search(q, exclude: _exclude());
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

  void _toggle(InviteCandidate c) {
    setState(() {
      final i = _picks.indexWhere((p) => p.id == c.id);
      if (i >= 0) {
        _picks.removeAt(i);
      } else {
        _picks.add(c);
      }
      _failed = 0;
    });
  }

  Future<void> _send() async {
    if (_picks.isEmpty) return;
    final out = await ref.read(callHostToolsProvider(widget.session).notifier).invite([for (final p in _picks) p.id]);
    if (!mounted) return;
    switch (out.result) {
      case CallHostResult.done:
        Navigator.of(context).pop(CallInviteResult.sent);
      case CallHostResult.gone:
        Navigator.of(context).pop(CallInviteResult.gone);
      case CallHostResult.failed:
        setState(() {
          _picks.removeWhere((p) => !out.failed.contains(p.id));
          _failed = out.failed.length;
        });
      case CallHostResult.busy || CallHostResult.spent:
        break;
    }
  }

  static String roleOf(AppLocalizations l, InviteRole r) => switch (r) {
    InviteRole.client => l.callRoomRoleClient,
    InviteRole.advokat => l.callRoomRoleAdvokat,
    InviteRole.yurist => l.callRoomRoleYurist,
    InviteRole.operator => l.callRoomRoleOperator,
    InviteRole.other => '',
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Qidiruvchi oyna ochiq ekan tirik (katalog keshi shu yerda).
    ref.watch(inviteSearchProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    // Odam qidirish hisobga yopiq (tashqi advokat, 403 `external_seller_search_forbidden`).
    final closed = ref.watch(peopleSearchClosedProvider);
    final tools = ref.watch(callHostToolsProvider(widget.session));
    final busy = tools.isBusy(CallHostAction.invite);
    final results = _results;
    final Widget body;
    if (closed) {
      body = _Message(text: l.meetingsPeopleSearchClosed, icon: AppIcons.lock);
    } else if (_query.text.trim().isEmpty && results == null) {
      body = _Message(text: l.callRoomInviteStart, icon: AppIcons.search);
    } else if (_loading && (results == null || results.isEmpty)) {
      body = const _ResultsSkeleton();
    } else if (_error != null) {
      body = _Message(
        text: errorText(context, _error),
        icon: AppIcons.offline,
        action: l.commonRetry,
        onAction: () => unawaited(_search()),
      );
    } else if (results == null || results.isEmpty) {
      body = _Message(text: l.callRoomInviteEmpty, icon: AppIcons.searchOff);
    } else {
      body = ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: results.length,
        separatorBuilder: (_, _) => const CallSheetDivider(indent: 60),
        itemBuilder: (_, i) {
          final c = results[i];
          return _CandidateRow(
            candidate: c,
            role: roleOf(l, c.role),
            selected: _picks.any((p) => p.id == c.id),
            onTap: busy ? null : () => _toggle(c),
          );
        },
      );
    }
    final failedText = _failed == 0
        ? ''
        : (_failed == _picks.length && _failed == 1 ? l.callRoomInviteFailed : l.callRoomInviteFailedN(_failed));
    if (closed) {
      // Qidiruv maydoni va "Taklif qilish" yo'q — faqat sabab.
      return CallFloatingSheet(
        expand: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CallSheetHeader(l.callRoomInviteTitle),
            const SizedBox(height: 12),
            Expanded(child: body),
          ],
        ),
      );
    }
    return CallFloatingSheet(
      expand: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CallSheetHeader(l.callRoomInviteTitle),
          const SizedBox(height: 12),
          _SearchField(controller: _query, hints: [l.callRoomInviteSearch, l.commonSearch], onChanged: _onChanged),
          if (_picks.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final p in _picks) _PickChip(label: p.label, onRemove: busy ? null : () => _toggle(p))],
            ),
          ],
          const SizedBox(height: 8),
          Expanded(child: body),
          if (failedText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  failedText,
                  textAlign: TextAlign.center,
                  style: CallSheetText.small(alpha: 1, color: AppColors.callMissed),
                ),
              ),
            ),
          const SizedBox(height: 10),
          CallSheetButton(
            label: _failed > 0
                ? l.commonRetry
                : (_picks.isEmpty ? l.callRoomInviteSend : l.callRoomInviteSendN(_picks.length)),
            icon: _failed > 0 ? AppIcons.refresh : AppIcons.personAdd,
            busy: busy,
            onPressed: _picks.isEmpty ? null : () => unawaited(_send()),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.hints, required this.onChanged});

  final TextEditingController controller;

  /// Yo'riqnoma variantlari (uzunidan qisqasiga): maydonga bir qatorda
  /// sig'adigan eng uzuni ([HintFit]) — "…" bilan kesilmaydi.
  final List<String> hints;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: AppColors.callOnDark.withValues(alpha: 0.12), width: 0.8),
    );
    final hintStyle = CallSheetText.row(weight: FontWeight.w400, color: AppColors.callOnDark.withValues(alpha: 0.45));
    return LayoutBuilder(
      builder: (context, box) {
        // Belgilar (48 + 48) va ichki chetlar (2 × 14) dan qolgan joy.
        final hint = HintFit.of(context, variants: hints, width: box.maxWidth - 96 - 28, style: hintStyle);
        return TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: CallSheetText.row(weight: FontWeight.w400),
          cursorColor: AppColors.callBlueOnDark,
          decoration: InputDecoration(
            hintText: hint.text,
            hintStyle: hint.style ?? hintStyle,
            filled: true,
            fillColor: AppColors.callOnDark.withValues(alpha: 0.08),
            prefixIcon: Icon(AppIcons.search, color: AppColors.callOnDark.withValues(alpha: 0.6)),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                    icon: Icon(AppIcons.close, size: 20, color: AppColors.callOnDark.withValues(alpha: 0.7)),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(borderSide: BorderSide(color: AppColors.callBlueOnDark, width: 1.2)),
          ),
        );
      },
    );
  }
}

class _PickChip extends StatelessWidget {
  const _PickChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: AppColors.dark.primary.withValues(alpha: 0.85),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onRemove,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FitText(
                  label,
                  minScale: 0.5,
                  style: const TextStyle(
                    fontFamily: AppText.body,
                    fontSize: 14.5,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: AppColors.callOnDark,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(AppIcons.close, size: 16, color: AppColors.callOnDark),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({required this.candidate, required this.role, required this.selected, required this.onTap});

  final InviteCandidate candidate;
  final String role;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = candidate;
    // Telefon va ID bo'linmaydi (bo'linmas bo'shliqlar), qismlar " · " bilan.
    String whole(String v) => v.replaceAll(' ', '\u00a0');
    final details = [
      if (role.isNotEmpty) role,
      if (c.maskedPhone.isNotEmpty && c.name.isNotEmpty) whole(c.maskedPhone),
      if (c.publicId.isNotEmpty) whole(l.commonUserId(c.publicId)),
    ].join(' · ');
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              const SizedBox(width: 4),
              CallAvatar(name: c.name, photoUrl: c.avatarUrl, size: 42, reserve: false),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        c.label,
                        minScale: 0.5,
                        style: const TextStyle(
                          fontFamily: AppText.body,
                          fontSize: 16.5,
                          height: 1.28,
                          fontWeight: FontWeight.w600,
                          color: AppColors.callOnDark,
                        ),
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        FitText(details, style: CallSheetText.small(), minScale: 0.5),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 44,
                child: Icon(
                  selected ? AppIcons.successFill : AppIcons.radioOff,
                  size: 24,
                  color: selected ? AppColors.callBlueOnDark : AppColors.callOnDark.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.icon, this.action, this.onAction});

  final String text;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 34, color: AppColors.callOnDark.withValues(alpha: 0.5)),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: CallSheetText.lead(alpha: 0.66)),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 14),
            CallSheetButton(label: action!, kind: CallSheetButtonKind.glass, onPressed: onAction),
          ],
        ],
      ),
    ),
  );
}

class _ResultsSkeleton extends StatelessWidget {
  const _ResultsSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.zero,
    children: [
      for (var i = 0; i < 4; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            children: [
              const Skeleton(width: 42, height: 42, radius: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 160.0 - i * 18, height: 14),
                    const SizedBox(height: 8),
                    const Skeleton(width: 96, height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
