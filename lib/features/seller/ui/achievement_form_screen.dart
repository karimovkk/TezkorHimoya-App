import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/config_option.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievement_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievements_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/reference_data.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/pick_upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_action_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_category_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_desc_counter.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_done_mark.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_file_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_info_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_section_title.dart';

final _fake = RegExp(r'soxta|сохта|поддел|фальш|fake|forged|counterfeit', caseSensitive: false);
final _ai = RegExp(
  r"sun['ʼ’‘`]?iy intellekt|сунъий интеллект|искусственн|artificial intelligence|(?<!\p{L})(?:ИИ|AI)(?!\p{L})",
  caseSensitive: false,
  unicode: true,
);

/// Yutuq formasini alohida sahifada ochadi (ildiz navigatorida). [source] —
/// yangi versiya uchun oxirgi yozuv. Natija — yuborildi.
Future<bool?> openAchievementForm(BuildContext context, {required AchievementConfig config, Achievement? source}) =>
    Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: AchievementFormScreen.routeName),
        builder: (_) => AchievementFormScreen(config: config, source: source),
      ),
    );

/// Yutuq qo'shish yoki yangi versiya (2026-11-24 — web `AchievementsPanel`
/// formasi bilan teng, forma to'plamida): glifli bosh; "Qanday yutuq
/// qo'shiladi?" (misollar, profilda qanday chiqishi, kim tekshiradi); ish
/// bosqichi va natija — glifli kartalar (sozlamadan); soha (qidiruvli
/// ro'yxat) va sana (bugundan kech emas); izoh — hisoblagich va "shaxsiy
/// ma'lumot yozmang"; asos hujjatlar — har fayl alohida yuklanadi (foiz,
/// qayta urinish, olib tashlash), maxfiylik izohi; soxta hujjat haqida
/// ogohlantirish; pastda bitta "Tekshiruvga yuborish" (kutish, ✓).
///
/// Har bo'lim to'lganda sarlavhasi yonida "✓". Kamchilik yoki server rad
/// javobi (kod yoki 422 maydon xatosi) o'sha maydon ostida chiqadi va sahifa
/// o'sha joyga suriladi. Saqlanmagan ma'lumot bilan chiqishda so'raladi.
class AchievementFormScreen extends ConsumerStatefulWidget {
  const AchievementFormScreen({super.key, required this.config, this.source});

  static const routeName = 'seller-achievement-form';

  final AchievementConfig config;
  final Achievement? source;

  @override
  ConsumerState<AchievementFormScreen> createState() => _AchievementFormScreenState();
}

class _AchievementFormScreenState extends ConsumerState<AchievementFormScreen> {
  late String _stage = widget.source?.stage ?? '';
  late String _result = widget.source?.result ?? '';
  late String _category = widget.source?.categoryId ?? '';
  late String _date = widget.source?.achievedAt ?? '';
  late final _desc = TextEditingController(text: widget.source?.description ?? '');
  late final List<FileRow> _files = [for (final e in widget.source?.evidence ?? const []) FileRow.done(_nextKey(), e)];
  bool _tried = false;
  FormSaveState _save = FormSaveState.idle;
  bool _dirty = false;
  bool _leaving = false;

  /// Butun formaga tegishli xato (maydonsiz).
  String _formError = '';

  /// Server rad etgan maydonlar: `process_stage`, `result_scope`,
  /// `category_id`, `achieved_at`, `description`, `evidence` → matn.
  Map<String, String> _serverErrors = const {};

  /// Bo'limlar (xato chiqqanda sahifa shu joyga suriladi).
  final _sections = {
    for (final k in const ['stage', 'result', 'where', 'story', 'proof']) k: GlobalKey(),
  };

  static int _seq = 0;
  static int _nextKey() => ++_seq;

  AchievementConfig get _cfg => widget.config;
  bool get _busy => _save != FormSaveState.idle;

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  void _set(VoidCallback change) => setState(() {
    change();
    _dirty = true;
  });

  String _issue() => achievementIssue(
    stage: _stage,
    result: _result,
    categoryId: _category,
    achievedOn: _date,
    description: _desc.text,
    config: _cfg,
    today: _today(),
    filesDone: _files.where((f) => f.done).length,
    filesUploading: _files.any((f) => f.uploading),
    filesFailed: _files.any((f) => f.failed),
  );

  static String _today() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  String _issueText(AppLocalizations l, String issue) => switch (issue) {
    'stage' => l.sellerCabinetAchIssueStage,
    'result' => l.sellerCabinetAchIssueResult,
    'category' => l.sellerCabinetAchIssueCategory,
    'date' => l.sellerCabinetAchIssueDate,
    'description' => l.sellerCabinetAchIssueDescription(_cfg.descMax, _cfg.descMin),
    'contacts' => l.commonContactBlocked,
    'uploading' => l.sellerCabinetAchIssueUploading,
    'fileErrors' => l.sellerCabinetAchIssueFileErrors,
    'files' => l.sellerCabinetAchIssueFiles(achievementMinFiles(_cfg)),
    _ => l.sellerCabinetAchIssueTooMany(_cfg.evidence.maxFiles),
  };

  /// Maydon ostidagi xato: server javobi, bo'lmasa (yuborishga urinilgach)
  /// shu maydonning kamchiligi.
  String? _err(AppLocalizations l, String field) {
    final server = _serverErrors[field];
    if (server != null) return server;
    if (!_tried) return null;
    final issue = _issue();
    return issue.isNotEmpty && achievementIssueField(issue) == field ? _issueText(l, issue) : null;
  }

  /// Maydon → bo'lim; sahifa o'sha bo'limga silliq suriladi.
  void _reveal(String field) {
    final section = switch (field) {
      'process_stage' => 'stage',
      'result_scope' => 'result',
      'category_id' || 'achieved_at' => 'where',
      'description' => 'story',
      'evidence' => 'proof',
      _ => '',
    };
    final ctx = _sections[section]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.08,
      duration: motionDurationOf(ctx, const Duration(milliseconds: 320)),
      curve: Curves.easeOutCubic,
    );
  }

  String _codeText(AppLocalizations l, String code) => switch (code) {
    'achievement_future_date' => l.sellerCabinetAchErrFutureDate,
    'achievement_category_invalid' => l.sellerCabinetAchErrCategory,
    'achievement_evidence_required' => l.sellerCabinetAchErrEvidenceRequired,
    'achievement_evidence_invalid' => l.sellerCabinetAchErrEvidenceInvalid,
    'achievement_revision_already_pending' => l.sellerCabinetAchErrRevisionPending,
    'achievement_not_found' => l.sellerCabinetAchErrNotFound,
    'achievement_evidence_too_large' => l.sellerCabinetFileTooBig,
    'achievement_evidence_type_not_allowed' => l.sellerCabinetFileTypeBad,
    _ => '',
  };

  String _uploadError(AppLocalizations l, Object e) {
    final refusal = achievementErrorOf(e);
    final text = refusal == null ? '' : _codeText(l, refusal.code);
    return text.isNotEmpty ? text : errorText(context, e);
  }

  Future<void> _upload(FileRow row) async {
    final l = AppLocalizations.of(context);
    final file = row.file;
    if (file == null) return;
    _replace(row.copyWith(uploading: true, progress: 0, error: ''));
    try {
      final ev = await ref
          .read(achievementsProvider.notifier)
          .uploadEvidence(
            file,
            onProgress: (p) {
              if (mounted) _replace(_rowOf(row.key)?.copyWith(progress: p));
            },
          );
      if (mounted) {
        _replace(
          _rowOf(row.key)?.copyWith(
            uploading: false,
            progress: 1,
            evidence: ev,
            name: ev.fileName.isNotEmpty ? ev.fileName : row.name,
          ),
        );
      }
    } catch (e) {
      if (mounted) _replace(_rowOf(row.key)?.copyWith(uploading: false, error: _uploadError(l, e)));
    }
  }

  FileRow? _rowOf(int key) => _files.where((f) => f.key == key).firstOrNull;

  void _replace(FileRow? row) {
    if (row == null) return;
    setState(() {
      final i = _files.indexWhere((f) => f.key == row.key);
      if (i >= 0) _files[i] = row;
    });
  }

  Future<void> _addFiles() async {
    final l = AppLocalizations.of(context);
    final rules = _cfg.evidence;
    final picked = await pickUploadFiles(extensions: rules.extensions);
    if (picked.isEmpty || !mounted) return;
    final room = rules.maxFiles > 0 ? rules.maxFiles - _files.length : picked.length;
    if (picked.length > room) showSnack(context, l.sellerCabinetAchTooManyFiles(rules.maxFiles));
    final rows = <FileRow>[];
    for (final UploadFile f in picked.take(room < 0 ? 0 : room)) {
      final bad = rules.issueOf(f);
      rows.add(
        FileRow(
          key: _nextKey(),
          name: f.name,
          file: f,
          error: bad == 'type'
              ? l.sellerCabinetFileTypeBad
              : bad == 'size'
              ? l.sellerCabinetFileTooBigMb(_mb(rules.maxBytes))
              : '',
        ),
      );
    }
    _set(() {
      _files.addAll(rows);
      _serverErrors = {..._serverErrors}..remove('evidence');
    });
    // Bitta so'rovda bitta fayl, navbat bilan.
    for (final r in rows.where((r) => !r.failed)) {
      if (!mounted) return;
      await _upload(r);
    }
  }

  static String _mb(int bytes) {
    final mb = bytes / (1024 * 1024);
    return mb.toStringAsFixed(mb % 1 == 0 ? 0 : 1);
  }

  Future<void> _pickDate() async {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var initial = _date.length >= 10 ? DateTime.tryParse(_date.substring(0, 10)) ?? today : today;
    if (initial.isAfter(today)) initial = today;
    final picked = await showDateSheet(
      context,
      title: l.sellerCabinetAchDate,
      initial: initial,
      min: DateTime(1950),
      max: today,
      confirmLabel: l.commonDone,
    );
    if (picked == null || !mounted) return;
    _set(() {
      _date =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _serverErrors = {..._serverErrors}..remove('achieved_at');
    });
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).toString();
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _formError = '';
      _serverErrors = const {};
    });
    final issue = _issue();
    if (issue.isNotEmpty) {
      _reveal(achievementIssueField(issue));
      return;
    }
    setState(() => _save = FormSaveState.busy);
    try {
      await ref
          .read(achievementsProvider.notifier)
          .submit(
            AchievementInput(
              sourceId: widget.source?.id,
              stage: _stage,
              result: _result,
              categoryId: _category,
              achievedOn: _date,
              description: _desc.text,
              evidenceIds: [
                for (final f in _files)
                  if (f.done) f.evidence!.id,
              ],
            ),
          );
      if (!mounted) return;
      setState(() {
        _save = FormSaveState.done;
        _leaving = true;
      });
    } catch (e) {
      if (!mounted) return;
      final refusal = achievementErrorOf(e);
      final coded = refusal == null ? '' : _codeText(l, refusal.code);
      final text = coded.isNotEmpty ? coded : errorText(context, e);
      if (refusal?.field == 'missing') {
        // Yozuv o'chgan: ro'yxat qayta o'qiladi, forma yopiladi.
        showSnack(context, text);
        ref.invalidate(achievementsProvider);
        setState(() => _leaving = true);
        Navigator.of(context).pop(false);
        return;
      }
      final fields = achievementFieldErrors(fieldErrorsOf(e, lang));
      final String? at;
      setState(() {
        _save = FormSaveState.idle;
        if (refusal != null && refusal.field != 'form' && refusal.field != 'file') {
          _serverErrors = {refusal.field: text};
        } else if (refusal == null && e is ApiError && fields.isNotEmpty) {
          _serverErrors = fields;
        } else {
          _formError = text;
        }
      });
      at = _serverErrors.keys.firstOrNull;
      if (at != null) _reveal(at);
    }
  }

  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final cfg = _cfg;
    final editing = widget.source != null;
    final catsAsync = ref.watch(serviceCategoriesProvider);
    final backendWarning = cfg.warning.textFor(lang);
    // Backend ogohlantirishi egasi matnidagidek bo'lsa — u (ilova yozuvida),
    // aks holda egasining matni (web `strongWarning`).
    final warning = _fake.hasMatch(backendWarning) && _ai.hasMatch(backendWarning)
        ? serverI18n(context, cfg.warning.i18n, cfg.warning.label)
        : l.sellerCabinetAchOwnerWarning;
    final hits = findContacts(_desc.text);
    final descLength = _desc.text.trim().length;
    final canAdd = cfg.evidence.maxFiles <= 0 || _files.length < cfg.evidence.maxFiles;
    final fileHint = [
      cfg.evidence.extensions.map((x) => x.toUpperCase()).join(', '),
      if (cfg.evidence.maxBytes > 0) l.sellerCabinetUpToMb(_mb(cfg.evidence.maxBytes)),
      if (cfg.evidence.maxFiles > 0) l.sellerMeritsFilesRange(achievementMinFiles(cfg), cfg.evidence.maxFiles),
    ].where((s) => s.isNotEmpty).join(' · ');
    final filesDone = _files.where((f) => f.done).length;
    final stageDone = _stage.isNotEmpty;
    final resultDone = _result.isNotEmpty;
    final whereDone = _category.isNotEmpty && _date.isNotEmpty;
    final storyDone =
        descLength >= cfg.descMin && (cfg.descMax <= 0 || descLength <= cfg.descMax) && hits.isEmpty && descLength > 0;
    final proofDone = filesDone >= achievementMinFiles(cfg) && !_files.any((f) => f.uploading || f.failed);
    final stageErr = _err(l, 'process_stage');
    final resultErr = _err(l, 'result_scope');
    final evidenceErr = _err(l, 'evidence');
    final date = _date.length >= 10 ? formatDate(DateTime.tryParse(_date.substring(0, 10))) : '';
    final title = editing ? l.sellerCabinetAchEditTitle : l.sellerCabinetAchAddTitle;

    List<FormChoice<String>> choices(List<ConfigOption> options, String Function(String) glyph) => [
      for (final o in options)
        FormChoice(
          value: o.value,
          label: cfg.labelWith(o.value, options, null, (x) => serverI18n(context, x.i18n, x.label)),
          image: glyph(o.value),
        ),
    ];

    Widget section(String key, Widget child) => KeyedSubtree(key: _sections[key], child: child);

    return PopScope(
      canPop: !_busy && (_leaving || !_dirty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _confirmLeave();
      },
      // `AppBar` da bitta so'zli nom (bosh surilgach): uzun nom katta matnda bir qatorga sig'masdi.
      child: FormScaffold(
        title: l.sellerCabinetQuickAchievements,
        hero: FormHero(
          image: MeritGlyphs.trophy,
          title: title,
          lead: editing ? l.sellerMeritsAchEditLead : l.sellerMeritsAchFormLead,
        ),
        saveBar: FormSaveBar(
          label: l.sellerCabinetSendToReview,
          icon: AppIcons.send,
          state: _save,
          onPressed: _submit,
          onDone: () => Navigator.of(context).pop(true),
        ),
        children: [
          FormSection(
            header: MeritSectionTitle(title: l.sellerCabinetAchIntroTitle),
            children: [
              MeritInfoRow(image: MeritGlyphs.lightbulb, text: l.sellerCabinetAchIntroText, dense: true),
              MeritInfoRow(image: MeritGlyphs.shieldCheck, text: l.sellerMeritsAchPromise, dense: true),
              MeritInfoRow(image: MeritGlyphs.ai, text: l.sellerMeritsAchCheck, dense: true),
            ],
          ),
          section(
            'stage',
            FormSection(
              header: MeritSectionTitle(
                title: l.sellerCabinetAchStage,
                trailing: MeritDoneMark(done: stageDone),
              ),
              framed: false,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FormChoiceCards<String>(
                      choices: choices(cfg.stages, MeritGlyphs.stage),
                      value: _stage,
                      error: stageErr != null,
                      onChanged: _busy
                          ? null
                          : (v) => _set(() {
                              _stage = v;
                              _serverErrors = {..._serverErrors}..remove('process_stage');
                            }),
                    ),
                    FormRowError(stageErr),
                  ],
                ),
              ],
            ),
          ),
          section(
            'result',
            FormSection(
              header: MeritSectionTitle(
                title: l.sellerCabinetAchResult,
                trailing: MeritDoneMark(done: resultDone),
              ),
              framed: false,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FormChoiceCards<String>(
                      choices: choices(cfg.results, MeritGlyphs.result),
                      value: _result,
                      error: resultErr != null,
                      onChanged: _busy
                          ? null
                          : (v) => _set(() {
                              _result = v;
                              _serverErrors = {..._serverErrors}..remove('result_scope');
                            }),
                    ),
                    FormRowError(resultErr),
                  ],
                ),
              ],
            ),
          ),
          section(
            'where',
            FormSection(
              header: MeritSectionTitle(
                title: l.sellerMeritsAchWhereWhen,
                trailing: MeritDoneMark(done: whereDone),
              ),
              children: [
                MeritCategoryRow(
                  label: l.sellerCabinetAchCategory,
                  categories: catsAsync,
                  value: _category,
                  fallbackTitle: widget.source?.categoryTitle ?? '',
                  error: _err(l, 'category_id'),
                  onRetry: () => ref.invalidate(serviceCategoriesProvider),
                  onChanged: (v) => _set(() {
                    _category = v;
                    _serverErrors = {..._serverErrors}..remove('category_id');
                  }),
                ),
                FormFieldRow(
                  image: MeritGlyphs.calendar,
                  label: l.sellerCabinetAchDate,
                  value: date,
                  placeholder: l.sellerProfileV3PickDate,
                  error: _err(l, 'achieved_at'),
                  onTap: _busy ? null : _pickDate,
                ),
              ],
            ),
          ),
          section(
            'story',
            FormSection(
              header: MeritSectionTitle(
                title: l.sellerMeritsAchStory,
                caption: l.sellerCabinetAchDescription,
                trailing: MeritDoneMark(done: storyDone),
              ),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MeritDescCounter(length: descLength, min: cfg.descMin, max: cfg.descMax),
                  const SizedBox(height: 10),
                  _Hint(icon: AppIcons.lock, text: l.sellerCabinetAchNoPii),
                ],
              ),
              children: [
                FormTextRow(
                  icon: AppIcons.editNote,
                  label: l.sellerMeritsDescLabel,
                  hint: l.sellerMeritsAchDescHint,
                  controller: _desc,
                  maxLines: null,
                  minLines: 4,
                  maxLength: cfg.descMax > 0 ? cfg.descMax : null,
                  enabled: !_busy,
                  error: hits.isNotEmpty ? l.commonContactBlocked : _err(l, 'description'),
                  onChanged: (_) => _set(() => _serverErrors = {..._serverErrors}..remove('description')),
                ),
              ],
            ),
          ),
          section(
            'proof',
            FormSection(
              header: MeritSectionTitle(
                title: l.sellerCabinetAchProof,
                caption: l.sellerCabinetAchProofRule,
                trailing: MeritDoneMark(done: proofDone),
              ),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FormRowError(evidenceErr),
                  _Hint(icon: AppIcons.lock, text: l.sellerCabinetAchPrivateNote),
                ],
              ),
              children: [
                for (final f in _files)
                  MeritFileTile(
                    key: ValueKey('ach-file-${f.key}'),
                    row: f,
                    onRetry: f.failed && f.file != null && cfg.evidence.issueOf(f.file!) == null
                        ? () => _upload(f)
                        : null,
                    onRemove: _busy || f.uploading ? null : () => _set(() => _files.removeWhere((x) => x.key == f.key)),
                  ),
                if (canAdd)
                  MeritActionRow(
                    image: MeritGlyphs.upload,
                    label: l.sellerMeritsAddFile,
                    caption: fileHint,
                    onTap: _busy ? null : _addFiles,
                  ),
              ],
            ),
          ),
          StateBar(icon: AppIcons.shieldWarning, title: '', text: warning, tone: StateBarTone.neutral),
          if (_formError.isNotEmpty)
            StateBar(icon: AppIcons.warning, title: '', text: _formError, tone: StateBarTone.danger),
        ],
      ),
    );
  }
}

/// Bo'lim ostidagi kichik izoh: belgi va kulrang matn.
class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FitText(text, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
