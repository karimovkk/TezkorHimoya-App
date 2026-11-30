import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_editor_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/pick_work_files.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';

/// "Muharrir nimadan boshlansin?" (2026-11-23, web `EditorSourcePicker.tsx`) —
/// pastki oyna: toza shablon, bo'sh hujjat, AI tayyorlagan loyiha, mijoz
/// yuborgan fayl(lar) va "O'z faylimni yuklayman" (.docx). Hozirgi manba —
/// "✓ Hozirgi manba". Mavjud bo'lmagan variant ko'rsatilmaydi (egasi qoidasi).
///
/// - Tanlansa — `POST …/editor/source`, yuklansa — `…/editor/source-upload`;
///   muharrir sessiyasi qayta o'qiladi, oyna yopiladi (`true`).
/// - Ish hali olinmagan (409 `claim_url`) — izoh va "Ishni olish"; olingach
///   manbalar qayta o'qiladi.
/// - Xato — oynaning o'zida; .docx dan boshqa fayl yuklanmaydi.
Future<bool> showEditorSourceSheet(BuildContext context, {required String recordId}) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => _SourceSheet(recordId: recordId),
  );
  return changed ?? false;
}

class _SourceSheet extends ConsumerStatefulWidget {
  const _SourceSheet({required this.recordId});

  final String recordId;

  @override
  ConsumerState<_SourceSheet> createState() => _SourceSheetState();
}

class _SourceSheetState extends ConsumerState<_SourceSheet> {
  /// Bajarilayotgan variant kaliti (`upload` — yuklash, `claim` — olish).
  String _busy = '';
  String _error = '';
  bool _taken = false;

  EditorSourcesController get _ctl => ref.read(editorSourcesProvider(widget.recordId).notifier);

  Future<void> _run(String key, Future<void> Function() action) async {
    if (_busy.isNotEmpty) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = key;
      _error = '';
    });
    try {
      await action();
      if (mounted && key != 'claim') Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      if (!mounted) return;
      if (key == 'claim' && e.isConflict) {
        setState(() => _taken = true);
        return;
      }
      final text = errorText(context, e, codes: workErrorCodes(l));
      setState(() => _error = text.isNotEmpty ? text : l.aiWorkSourceError);
    } catch (_) {
      if (mounted) setState(() => _error = l.aiWorkSourceError);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Future<void> _upload() async {
    final l = AppLocalizations.of(context);
    if (_busy.isNotEmpty) return;
    final files = await pickWorkFiles(extensions: const ['docx'], multiple: false);
    if (!mounted || files.isEmpty) return;
    final f = files.first;
    if (!DocRules.isDocx(f.name)) {
      setState(() => _error = l.aiWorkSourceDocxOnly);
      return;
    }
    await _run('upload', () => _ctl.upload(f));
  }

  static String kindLabel(AppLocalizations l, String type) => switch (type) {
    'template' => l.aiWorkSourceTemplate,
    'blank' => l.aiWorkSourceBlank,
    'ai_draft' => l.aiWorkSourceAiDraft,
    'attachment' => l.aiWorkSourceAttachment,
    _ => type.replaceAll(RegExp('[_-]+'), ' '),
  };

  static IconData kindIcon(String type) => switch (type) {
    'blank' => AppIcons.edit,
    'ai_draft' => AppIcons.aiFill,
    'attachment' => AppIcons.attach,
    _ => AppIcons.fileDoc,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final value = ref.watch(editorSourcesProvider(widget.recordId));
    final err = value.error;
    final Widget body;
    if (value.isLoading && !value.hasValue) {
      body = const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Skeleton(height: 52, radius: 14),
          SizedBox(height: 10),
          Skeleton(height: 52, radius: 14),
          SizedBox(height: 10),
          Skeleton(height: 52, radius: 14),
        ],
      );
    } else if (!value.hasValue && err is DocClaimNeeded) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StateBar(
            icon: AppIcons.lock,
            title: '',
            text: _taken ? l.sellerWorkDocClaimedByOther : l.aiWorkSourceClaimFirst,
            tone: StateBarTone.neutral,
          ),
          if (!_taken) ...[
            const SizedBox(height: 12),
            WideButton(
              label: l.sellerWorkDocClaim,
              icon: AppIcons.handshake,
              busy: _busy == 'claim',
              onPressed: _busy.isNotEmpty ? null : () => _run('claim', () => _ctl.claim(err.claimUrl)),
            ),
          ],
        ],
      );
    } else if (!value.hasValue && err != null) {
      final text = errorText(context, err, codes: workErrorCodes(l));
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text.isNotEmpty ? text : l.aiWorkSourceError,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.error, height: 1.4),
          ),
          const SizedBox(height: 8),
          InlineAction(
            label: l.commonRetry,
            icon: AppIcons.refresh,
            chevron: false,
            onPressed: () => ref.invalidate(editorSourcesProvider(widget.recordId)),
          ),
        ],
      );
    } else {
      final s = value.requireValue;
      final options = s.available;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final o in options) ...[
            _SourceRow(
              icon: kindIcon(o.sourceType),
              title: o.title.isNotEmpty ? serverText(context, o.title) : kindLabel(l, o.sourceType),
              note: o.note.isEmpty ? '' : serverText(context, o.note),
              current: s.currentSource == o.sourceType && (o.sourceType != 'attachment' || options.length == 1),
              busy: _busy == o.key,
              onTap: _busy.isNotEmpty ? null : () => _run(o.key, () => _ctl.pick(o)),
            ),
            const SizedBox(height: 8),
          ],
          if (options.isEmpty) ...[
            Text(l.aiWorkSourceEmpty, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 10),
          ],
          // O'z DOCX'i — fayl kerak bo'lgan yagona variant, alohida qator (web kabi).
          _SourceRow(
            icon: AppIcons.upload,
            title: l.aiWorkSourceUpload,
            note: l.aiWorkSourceUploadHint,
            current: false,
            busy: _busy == 'upload',
            onTap: _busy.isNotEmpty ? null : _upload,
          ),
        ],
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.aiWorkSourceTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              l.aiWorkSourceLead,
              style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 16),
            body,
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(_error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error, height: 1.35)),
              ),
            ],
            const SizedBox(height: 16),
            WideButton(
              label: l.commonClose,
              kind: WideButtonKind.secondary,
              onPressed: _busy.isNotEmpty ? null : () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}

/// Manba qatori (≥ 56 pt): belgi, nom, izoh; hozirgisi — ko'k chegara va "✓".
class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.icon,
    required this.title,
    required this.note,
    required this.current,
    required this.busy,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String note;
  final bool current;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: current,
      child: Material(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: current ? cs.primary : cs.outlineVariant, width: current ? 1.4 : 1),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: cs.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Fayl nomi ("ishonchnoma_mijoz.docx") `_`, `-`, `.` dan keyin bo'linadi.
                        CaseFileName(title, style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600)),
                        if (current)
                          FitText(
                            l.aiWorkSourceCurrent,
                            minScale: 0.6,
                            style: theme.textTheme.bodySmall!.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                          ),
                        if (note.isNotEmpty)
                          FitText(
                            note,
                            minScale: 0.6,
                            style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (busy)
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, strokeCap: StrokeCap.round, color: cs.primary),
                    )
                  else
                    Icon(
                      current ? AppIcons.check : AppIcons.chevronRight,
                      size: 18,
                      color: current ? cs.primary : cs.onSurfaceVariant,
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
