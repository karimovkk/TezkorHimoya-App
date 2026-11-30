import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/position_input.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_rules.dart';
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

/// Tajriba formasini alohida sahifada ochadi (ildiz navigatorida). [source] —
/// yangi versiya uchun oxirgi yozuv. Natija — yuborildi.
Future<bool?> openExperienceForm(BuildContext context, {required String kind, ExperienceItem? source}) =>
    Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: ExperienceFormScreen.routeName),
        builder: (_) => ExperienceFormScreen(kind: kind, source: source),
      ),
    );

/// Tajriba qo'shish yoki yangi versiya (2026-11-24 — web `ExperiencePanel`
/// formasi bilan teng, forma to'plamida): glifli bosh; soha (qidiruvli
/// ro'yxat, tahrirda o'zgarmaydi) va yo'nalish (bir qatorli tezkor
/// tanlov, "Butun kategoriya"); ish joyi; lavozimlar — har biri o'z
/// kartasida: "Hozir ishlayman / Ish tugagan", sanalar (pastdan sana
/// oynasi, bugundan kech emas), davomiylik izohi ("2 yil 3 oy"), vazifalar,
/// olib tashlash (10 tagacha); "Tajriba mazmuni" (hisoblagich bilan);
/// tasdiqlovchi fayllar (ixtiyoriy; foiz, qayta urinish) va nima uchun
/// kerakligi; pastda bitta "Tekshiruvga yuborish" (kutish, ✓).
///
/// Advokatlikdan oldingi faoliyatda ([ExperienceItem.preAdvocateKind]) soha
/// yo'q, matnlar tashkilotga moslangan. Qoidalar va xato kodlari web bilan
/// bir xil; kamchilik yoki server rad javobi (kod, `detail.field`, 422
/// `positions.N.*`) o'sha maydon ostida chiqadi va sahifa o'sha joyga
/// suriladi. Saqlanmagan ma'lumot bilan chiqishda so'raladi.
class ExperienceFormScreen extends ConsumerStatefulWidget {
  const ExperienceFormScreen({super.key, required this.kind, this.source});

  static const routeName = 'seller-experience-form';

  final String kind;
  final ExperienceItem? source;

  @override
  ConsumerState<ExperienceFormScreen> createState() => _ExperienceFormScreenState();
}

/// Formadagi lavozim (matn maydonlari o'z boshqaruvchilari bilan).
class _Position {
  _Position({String title = '', this.startedOn = '', this.endedOn = '', this.isCurrent = true, String duties = ''})
    : key = ++_seq,
      title = TextEditingController(text: title),
      duties = TextEditingController(text: duties);

  static int _seq = 0;

  final int key;
  final TextEditingController title;
  final TextEditingController duties;
  String startedOn;
  String endedOn;
  bool isCurrent;

  PositionInput get input => PositionInput(
    title: title.text,
    startedOn: startedOn,
    endedOn: endedOn,
    isCurrent: isCurrent,
    description: duties.text,
  );

  void dispose() {
    title.dispose();
    duties.dispose();
  }
}

class _ExperienceFormScreenState extends ConsumerState<ExperienceFormScreen> {
  late String _category = widget.source?.categoryId ?? '';
  late String _sub = widget.source?.subcategoryId ?? '';
  late final _workplace = TextEditingController(text: widget.source?.workplace ?? '');
  late final _desc = TextEditingController(text: widget.source?.description ?? '');
  late final List<_Position> _positions = [
    for (final p in widget.source?.positions ?? const [])
      _Position(
        title: p.title,
        startedOn: _day(p.startedAt),
        endedOn: _day(p.endedAt),
        isCurrent: p.isCurrent,
        duties: p.description,
      ),
  ];
  late final List<FileRow> _files = [for (final e in widget.source?.evidence ?? const []) FileRow.done(_nextKey(), e)];
  bool _tried = false;
  FormSaveState _save = FormSaveState.idle;
  bool _dirty = false;
  bool _leaving = false;
  String _formError = '';

  /// Server rad etgan maydonlar (`category_id`, `subcategory_id`,
  /// `workplace`, `positions.0.title`, `description`, `evidence`) → matn.
  Map<String, String> _serverErrors = const {};
  final _sections = <String, GlobalKey>{};

  static int _seq = 0;
  static int _nextKey() => ++_seq;
  static String _day(String iso) => iso.length >= 10 ? iso.substring(0, 10) : iso;

  bool get _pre => widget.kind == ExperienceItem.preAdvocateKind;
  bool get _busy => _save != FormSaveState.idle;

  GlobalKey _key(String section) => _sections.putIfAbsent(section, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    if (_positions.isEmpty) _positions.add(_Position());
    _workplace.addListener(_touch);
    _desc.addListener(_touch);
    for (final p in _positions) {
      p.title.addListener(_touch);
      p.duties.addListener(_touch);
    }
  }

  @override
  void dispose() {
    _workplace.dispose();
    _desc.dispose();
    for (final p in _positions) {
      p.dispose();
    }
    super.dispose();
  }

  void _touch() {
    if (mounted && !_dirty) setState(() => _dirty = true);
  }

  void _set(VoidCallback change) => setState(() {
    change();
    _dirty = true;
  });

  void _clear(String field) {
    if (_serverErrors.containsKey(field)) _serverErrors = {..._serverErrors}..remove(field);
  }

  static String _today() => _format(DateTime.now());

  static String _format(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  ExperienceIssue? _issue() => experienceIssue(
    categoryId: _pre ? null : _category,
    workplace: _workplace.text,
    positions: [for (final p in _positions) p.input],
    description: _desc.text,
    today: _today(),
  );

  /// Kamchilik qaysi maydonga tegishli (web `miss(key, pos)`).
  static String _issueField(ExperienceIssue issue) => switch (issue.key) {
    'category' => 'category_id',
    'workplace' => 'workplace',
    'position' => 'positions.${issue.position}.title',
    'started' => 'positions.${issue.position}.started_at',
    'ended' => 'positions.${issue.position}.ended_at',
    _ => 'description',
  };

  String _issueText(AppLocalizations l, ExperienceIssue issue) => switch (issue.key) {
    'category' => l.sellerCabinetAchIssueCategory,
    'workplace' => l.sellerCabinetExpIssueWorkplace,
    'position' => l.sellerCabinetExpIssuePosition,
    'started' => l.sellerCabinetExpIssueStarted,
    'ended' => l.sellerCabinetExpIssueEnded,
    'description' => l.sellerCabinetExpIssueDescription(ExperienceInput.descMin),
    _ => l.commonContactBlocked,
  };

  /// Maydon ostidagi xato: server javobi, bo'lmasa (yuborishga urinilgach)
  /// shu maydonning kamchiligi.
  String? _err(AppLocalizations l, String field) {
    final server = _serverErrors[field];
    if (server != null) return server;
    if (!_tried) return null;
    final issue = _issue();
    return issue != null && _issueField(issue) == field ? _issueText(l, issue) : null;
  }

  /// Maydon → bo'lim; sahifa o'sha bo'limga silliq suriladi.
  void _reveal(String field) {
    final String section;
    if (field == 'category_id' || field == 'subcategory_id') {
      section = 'area';
    } else if (field == 'workplace') {
      section = 'work';
    } else if (field.startsWith('positions')) {
      final i = int.tryParse(field.split('.').elementAtOrNull(1) ?? '') ?? 0;
      section = 'pos-${_positions[i.clamp(0, _positions.length - 1)].key}';
    } else if (field == 'evidence') {
      section = 'files';
    } else {
      section = 'story';
    }
    final ctx = _sections[section]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.08,
      duration: motionDurationOf(ctx, const Duration(milliseconds: 320)),
      curve: Curves.easeOutCubic,
    );
  }

  /// Rad javobi matni (web `experienceErrorOf` kalitlari).
  String _refusalText(AppLocalizations l, ExperienceRefusal r, Object e) => switch (r.key) {
    'experience_category_required' => l.sellerCabinetExpErrCategoryRequired,
    'subcategory' => l.sellerCabinetExpErrSubcategory,
    'category' => l.sellerCabinetExpErrCategory,
    'experience_revision_already_pending' => l.sellerCabinetExpErrRevisionPending,
    'experience_positions_required' || 'experience_position_required' => l.sellerCabinetExpErrPositions,
    'experience_kind_revision_mismatch' => l.sellerCabinetExpErrKindMismatch,
    'evidence_not_found' => l.sellerCabinetExpErrEvidenceNotFound,
    'experience_evidence_too_large' => l.commonErrEvidenceTooLarge,
    'experience_evidence_type_not_allowed' => l.commonErrEvidenceType,
    _ => errorText(context, e),
  };

  Future<void> _addFiles() async {
    final l = AppLocalizations.of(context);
    final picked = await pickUploadFiles(extensions: experienceEvidenceExtensions);
    if (picked.isEmpty || !mounted) return;
    final rows = [
      for (final f in picked)
        FileRow(
          key: _nextKey(),
          name: f.name,
          file: f,
          error: switch (experienceEvidenceIssue(f)) {
            'type' => l.commonErrEvidenceType,
            'size' => l.commonErrEvidenceTooLarge,
            _ => '',
          },
        ),
    ];
    _set(() {
      _files.addAll(rows);
      _clear('evidence');
    });
    // Bitta so'rovda bitta fayl, navbat bilan.
    for (final r in rows.where((r) => !r.failed)) {
      if (!mounted) return;
      await _upload(r);
    }
  }

  Future<void> _upload(FileRow row) async {
    final l = AppLocalizations.of(context);
    final file = row.file;
    if (file == null) return;
    _replace(row.copyWith(uploading: true, progress: 0, error: ''));
    try {
      final ev = await ref
          .read(experienceProvider.notifier)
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
      if (!mounted) return;
      final r = experienceRefusalOf(e);
      _replace(
        _rowOf(row.key)?.copyWith(uploading: false, error: r == null ? errorText(context, e) : _refusalText(l, r, e)),
      );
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

  Future<void> _pickDate(_Position p, int index, {required bool end}) async {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = p.startedOn.length >= 10 ? DateTime.tryParse(p.startedOn) : null;
    final min = end && start != null ? start : DateTime(1950);
    final current = DateTime.tryParse(end ? p.endedOn : p.startedOn);
    var initial = current ?? (end ? today : DateTime(today.year - 1, today.month, today.day));
    if (initial.isAfter(today)) initial = today;
    if (initial.isBefore(min)) initial = min;
    final picked = await showDateSheet(
      context,
      title: end ? l.sellerCabinetEndedAt : l.sellerCabinetStartedAt,
      initial: initial,
      min: min,
      max: today,
      confirmLabel: l.commonDone,
    );
    if (picked == null || !mounted) return;
    _set(() {
      if (end) {
        p.endedOn = _format(picked);
        _clear('positions.$index.ended_at');
      } else {
        p.startedOn = _format(picked);
        _clear('positions.$index.started_at');
      }
    });
  }

  void _addPosition() {
    final p = _Position();
    p.title.addListener(_touch);
    p.duties.addListener(_touch);
    _set(() => _positions.add(p));
  }

  void _removePosition(_Position p) {
    _set(() {
      _positions.remove(p);
      // Lavozim tartibi o'zgaradi — eski `positions.N.*` xatolari endi boshqa lavozimga tegishli.
      _serverErrors = {
        for (final e in _serverErrors.entries)
          if (!e.key.startsWith('positions')) e.key: e.value,
      };
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => p.dispose());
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
    if (issue != null) {
      _reveal(_issueField(issue));
      return;
    }
    if (_files.any((f) => f.uploading || f.failed)) {
      setState(
        () => _serverErrors = {
          'evidence': _files.any((f) => f.uploading)
              ? l.sellerCabinetAchIssueUploading
              : l.sellerCabinetAchIssueFileErrors,
        },
      );
      _reveal('evidence');
      return;
    }
    setState(() => _save = FormSaveState.busy);
    try {
      await ref
          .read(experienceProvider.notifier)
          .submit(
            ExperienceInput(
              sourceId: widget.source?.id,
              kind: widget.kind,
              categoryId: _category,
              subcategoryId: _sub,
              workplace: _workplace.text,
              positions: [for (final p in _positions) p.input],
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
      final refusal = experienceRefusalOf(e);
      final fields = experienceFieldErrors(e, lang);
      setState(() {
        _save = FormSaveState.idle;
        if (refusal != null && refusal.field.isNotEmpty) {
          _serverErrors = {refusal.field: _refusalText(l, refusal, e)};
        } else if (refusal == null && fields.isNotEmpty) {
          _serverErrors = fields;
        } else {
          _formError = refusal == null ? errorText(context, e) : _refusalText(l, refusal, e);
        }
      });
      final at = _serverErrors.keys.firstOrNull;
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

  /// Lavozim davomiyligi: "2 yil 3 oy" ('' — sana yo'q).
  String _span(AppLocalizations l, _Position p) {
    final s = experienceSpan(p.startedOn, p.isCurrent ? '' : p.endedOn, DateTime.now());
    if (s == null) return '';
    if (s.years > 0 && s.months > 0) return l.sellerProfileV3YearsMonths(s.years, s.months);
    if (s.years > 0) return l.sellerProfileV3Years(s.years);
    if (s.months > 0) return l.sellerProfileV3Months(s.months);
    return l.sellerMeritsDurLess;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final editing = widget.source != null;
    final catsAsync = _pre ? null : ref.watch(serviceCategoriesProvider);
    final treeAsync = _pre ? null : ref.watch(categoryTreeProvider);
    final tree = treeAsync?.value ?? const <CategoryNode>[];
    final subs = tree.where((n) => n.id == _category).firstOrNull?.children ?? const <CategoryNode>[];
    final hits = findContacts(_desc.text);
    final descLength = _desc.text.trim().length;
    final title = _pre
        ? (editing ? l.sellerCabinetPreEditTitle : l.sellerCabinetPreAddTitle)
        : (editing ? l.sellerCabinetExpEditTitle : l.sellerCabinetExpAddTitle);
    final lead = editing
        ? l.sellerCabinetExpEditNote
        : (_pre ? l.sellerMeritsPreFormLead : l.sellerCabinetExpVerifyNote);
    final glyph = _pre ? MeritGlyphs.organization : MeritGlyphs.briefcase;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    Widget section(String key, Widget child) => KeyedSubtree(key: _key(key), child: child);
    String date(String day) => day.length >= 10 ? formatDate(DateTime.tryParse(day.substring(0, 10))) : '';

    final positions = <Widget>[
      for (final (i, p) in _positions.indexed)
        section(
          'pos-${p.key}',
          FormSection(
            key: ValueKey('exp-position-${p.key}'),
            title: l.sellerCabinetPositionN(i + 1),
            caption: _span(l, p).isEmpty ? null : _span(l, p),
            trailing: _positions.length > 1
                ? IconButton(
                    tooltip: l.sellerMeritsRemovePosition(i + 1),
                    icon: Icon(AppIcons.delete, size: 20, color: cs.onSurfaceVariant),
                    onPressed: _busy ? null : () => _removePosition(p),
                  )
                : MeritDoneMark(
                    done:
                        p.title.text.trim().isNotEmpty &&
                        p.startedOn.isNotEmpty &&
                        (p.isCurrent || p.endedOn.isNotEmpty),
                  ),
            header: FormQuickChips<bool>(
              items: [(true, l.sellerMeritsPeriodNow), (false, l.sellerMeritsPeriodEnded)],
              value: p.isCurrent,
              onChanged: (v) => _set(() {
                p.isCurrent = v;
                _clear('positions.$i.ended_at');
              }),
            ),
            children: [
              FormTextRow(
                image: MeritGlyphs.person,
                label: l.sellerCabinetPosition,
                hint: l.sellerCabinetPositionHint,
                controller: p.title,
                maxLength: 200,
                enabled: !_busy,
                textInputAction: TextInputAction.next,
                error: _err(l, 'positions.$i.title'),
                onChanged: (_) => setState(() => _clear('positions.$i.title')),
              ),
              FormFieldRow(
                image: MeritGlyphs.calendar,
                label: l.sellerCabinetStartedAt,
                value: date(p.startedOn),
                placeholder: l.sellerProfileV3PickDate,
                error: _err(l, 'positions.$i.started_at'),
                onTap: _busy ? null : () => _pickDate(p, i, end: false),
              ),
              if (p.isCurrent)
                FormFieldRow(
                  image: MeritGlyphs.history,
                  label: l.sellerCabinetEndedAt,
                  value: l.sellerMeritsStillHere,
                  chevron: false,
                )
              else
                FormFieldRow(
                  image: MeritGlyphs.calendar,
                  label: l.sellerCabinetEndedAt,
                  value: date(p.endedOn),
                  placeholder: l.sellerProfileV3PickDate,
                  error: _err(l, 'positions.$i.ended_at'),
                  onTap: _busy ? null : () => _pickDate(p, i, end: true),
                ),
              FormTextRow(
                icon: AppIcons.editNote,
                label: l.sellerMeritsDutiesOptional,
                hint: l.sellerCabinetDutiesHint,
                controller: p.duties,
                maxLines: null,
                minLines: 2,
                maxLength: 600,
                enabled: !_busy,
              ),
            ],
          ),
        ),
    ];

    return PopScope(
      canPop: !_busy && (_leaving || !_dirty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _confirmLeave();
      },
      // `AppBar` da bitta so'zli nom (bosh surilgach): uzun nom katta matnda bir qatorga sig'masdi.
      child: FormScaffold(
        title: l.sellerCabinetQuickExperience,
        hero: FormHero(image: glyph, title: title, lead: lead),
        saveBar: FormSaveBar(
          label: l.sellerCabinetSendToReview,
          icon: AppIcons.send,
          state: _save,
          onPressed: _submit,
          onDone: () => Navigator.of(context).pop(true),
        ),
        children: [
          if (catsAsync != null && treeAsync != null)
            section(
              'area',
              FormSection(
                header: MeritSectionTitle(
                  title: l.sellerMeritsExpArea,
                  caption: editing ? l.sellerCabinetCategoryLocked : null,
                  trailing: MeritDoneMark(done: _category.isNotEmpty),
                ),
                footer: subs.isEmpty
                    ? null
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                            child: FitText(l.sellerCabinetSubcategory, style: muted),
                          ),
                          FormQuickChips<String>(
                            items: [
                              ('', l.sellerCabinetAnySubcategory),
                              for (final sc in subs) (sc.id, serverTextIn(l, sc.title)),
                            ],
                            value: _sub,
                            semanticLabel: l.sellerCabinetSubcategory,
                            onChanged: (v) => _set(() {
                              _sub = v;
                              _clear('subcategory_id');
                            }),
                          ),
                          FormRowError(_err(l, 'subcategory_id')),
                        ],
                      ),
                children: [
                  MeritCategoryRow(
                    label: l.sellerCabinetExpCategory,
                    categories: catsAsync,
                    tree: treeAsync,
                    value: _category,
                    locked: editing || _busy,
                    error: _err(l, 'category_id'),
                    onRetry: () {
                      if (catsAsync.hasError) ref.invalidate(serviceCategoriesProvider);
                      if (treeAsync.hasError) ref.invalidate(categoryTreeProvider);
                    },
                    onChanged: (v) => _set(() {
                      if (v != _category) _sub = '';
                      _category = v;
                      _clear('category_id');
                      _clear('subcategory_id');
                    }),
                  ),
                ],
              ),
            ),
          section(
            'work',
            FormSection(
              header: MeritSectionTitle(
                title: _pre ? l.sellerMeritsPreWork : l.sellerMeritsExpWork,
                caption: _pre ? l.sellerMeritsPreWorkHint : l.sellerMeritsExpWorkHint,
                trailing: MeritDoneMark(done: _workplace.text.trim().isNotEmpty),
              ),
              children: [
                FormTextRow(
                  image: glyph,
                  label: _pre ? l.sellerCabinetPreWorkplace : l.sellerCabinetWorkplace,
                  hint: _pre ? l.sellerCabinetPreWorkplaceHint : l.sellerCabinetWorkplaceHint,
                  controller: _workplace,
                  maxLength: 200,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  error: _err(l, 'workplace'),
                  onChanged: (_) => setState(() => _clear('workplace')),
                ),
              ],
            ),
          ),
          ...positions,
          FormSection(
            footer: _Hint(text: _pre ? l.sellerMeritsPreParallelNote : l.sellerMeritsParallelNote),
            children: [
              if (_positions.length < ExperienceInput.maxPositions)
                MeritActionRow(
                  image: MeritGlyphs.personAdd,
                  label: l.sellerCabinetAddPosition,
                  onTap: _busy ? null : _addPosition,
                ),
            ],
          ),
          section(
            'story',
            FormSection(
              header: MeritSectionTitle(
                title: l.sellerMeritsExpStory,
                caption: _pre ? l.sellerMeritsPreStoryHint : l.sellerMeritsExpStoryHint,
                trailing: MeritDoneMark(done: descLength >= ExperienceInput.descMin && hits.isEmpty),
              ),
              footer: MeritDescCounter(length: descLength, min: ExperienceInput.descMin, max: 2000),
              children: [
                FormTextRow(
                  icon: AppIcons.editNote,
                  label: l.sellerMeritsDescLabel,
                  hint: _pre ? l.sellerMeritsPreDescHint : l.sellerMeritsExpDescHint,
                  controller: _desc,
                  maxLines: null,
                  minLines: 4,
                  maxLength: 2000,
                  enabled: !_busy,
                  error: hits.isNotEmpty ? l.commonContactBlocked : _err(l, 'description'),
                  onChanged: (_) => setState(() => _clear('description')),
                ),
              ],
            ),
          ),
          section(
            'files',
            FormSection(
              header: MeritSectionTitle(title: l.sellerCabinetEvidenceTitle, caption: l.sellerMeritsExpFilesHint),
              footer: FormRowError(_serverErrors['evidence']),
              children: [
                for (final f in _files)
                  MeritFileTile(
                    key: ValueKey('exp-file-${f.key}'),
                    row: f,
                    onRetry: f.failed && f.file != null && experienceEvidenceIssue(f.file!) == null
                        ? () => _upload(f)
                        : null,
                    onRemove: _busy || f.uploading ? null : () => _set(() => _files.removeWhere((x) => x.key == f.key)),
                  ),
                MeritActionRow(
                  image: MeritGlyphs.upload,
                  label: l.sellerMeritsAddFile,
                  caption: l.sellerCabinetEvidenceHint,
                  onTap: _busy ? null : _addFiles,
                ),
              ],
            ),
          ),
          FormSection(
            children: [
              MeritInfoRow(image: MeritGlyphs.shieldCheck, text: l.sellerMeritsWhyCheck, dense: true),
              MeritInfoRow(image: MeritGlyphs.lock, text: l.sellerMeritsWhyPrivate, dense: true),
              if (!_pre) MeritInfoRow(image: MeritGlyphs.trendingUp, text: l.sellerMeritsWhyGain, dense: true),
            ],
          ),
          if (_formError.isNotEmpty)
            StateBar(icon: AppIcons.warning, title: '', text: _formError, tone: StateBarTone.danger),
        ],
      ),
    );
  }
}

/// Bo'lim ostidagi kichik izoh (kulrang).
class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FitText(
        text,
        style: theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
      ),
    );
  }
}
