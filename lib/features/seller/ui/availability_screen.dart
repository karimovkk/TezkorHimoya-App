import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/response_deadlines.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_availability.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/weekly_day.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/availability_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// "Ish vaqti" (`GET/PUT /lawyers/me/availability`; 2026-11-21, mijozning
/// formalari uslubida): ISH KUNLARI VA VAQTI — 7 kun bitta oq kartada (kun
/// nomi, ostida "09:00 – 18:00" — bosilsa ilova uslubidagi vaqt oynasi;
/// o'ngda kalit), keyin JAVOB MUDDATLARI — oddiy, avto-taqsimot va SOS
/// (bosilsa tayyor qiymatlar va o'zi kiritadigan maydon, 1–1440 daqiqa).
///
/// Tugash boshlanishdan keyin bo'lishi tekshiriladi (vaqt oynasi ham
/// chegaralaydi). Saqlanmagan o'zgarish bilan chiqishda tasdiq so'raladi.
/// Vaqt mintaqasi va istisnolar o'zgarishsiz qaytariladi.
///
/// Tepada «Ish vaqti nima beradi» (2026-11-28, egasi: "qanday foyda berishini yoritib berish kerak") — uchta
/// qisqa gap, backend va web qoidalaridan: mijozlar jadvalni ko'radi, aloqaga chiqish muddati faqat ish vaqtida
/// sanaladi (24/7 da — doim), mos buyurtmalar ish vaqtiga qarab keladi. Ostidagi izohlar shu gaplarni
/// takrorlamaydi.
class AvailabilityScreen extends ConsumerWidget {
  const AvailabilityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerCabinetQuickSchedule)),
      body: AsyncView<SellerAvailability>(
        value: ref.watch(availabilityProvider),
        onRetry: () => ref.invalidate(availabilityProvider),
        loading: const FormSkeleton(),
        data: (a) => _AvailabilityForm(initial: a),
      ),
    );
  }
}

class _AvailabilityForm extends ConsumerStatefulWidget {
  const _AvailabilityForm({required this.initial});

  final SellerAvailability initial;

  @override
  ConsumerState<_AvailabilityForm> createState() => _AvailabilityFormState();
}

class _AvailabilityFormState extends ConsumerState<_AvailabilityForm> {
  late List<WeeklyDay> _weekly = [...widget.initial.weekly];
  late ResponseDeadlines _deadlines = widget.initial.deadlines;

  /// 24/7 yoqilgunga qadar jadval — o'chirilsa qaytadi.
  List<WeeklyDay>? _beforeAllDay;

  bool get _allDay => WeeklyDay.isAllDay(_weekly);

  /// "24/7 bog'lana olaman" (2026-11-27, egasi): 7 kun kecha-kunduz; o'chirilsa — avvalgi jadval (yoki
  /// standart: dushanba–shanba 09:00–19:00).
  void _setAllDay(bool on) => setState(() {
    if (on) {
      _beforeAllDay = [..._weekly];
      _weekly = WeeklyDay.allDayWeek();
    } else {
      final back = _beforeAllDay;
      _weekly = back != null && !WeeklyDay.isAllDay(back)
          ? back
          : [for (var d = 0; d < 7; d++) WeeklyDay.fromJson(null, day: d)];
    }
    _dirty = true;
  });
  bool _dirty = false;
  bool _saving = false;
  bool _tried = false;
  bool _leaving = false;
  Map<String, String> _fieldErrors = const {};

  void _setDay(int i, WeeklyDay d) => setState(() {
    _weekly = [..._weekly]..[i] = d;
    _dirty = true;
  });

  /// `HH:MM` → daqiqalar (o'qib bo'lmasa null).
  static int? _minutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  static TimeOfDay _time(String hhmm) {
    final v = _minutes(hhmm) ?? 9 * 60;
    return TimeOfDay(hour: (v ~/ 60).clamp(0, 23), minute: v % 60);
  }

  static String _format(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Ish kunida tugash vaqti boshlanishdan keyin emas.
  static bool _badHours(WeeklyDay d) {
    if (!d.enabled) return false;
    final s = _minutes(d.start);
    final e = _minutes(d.end);
    return s == null || e == null || e <= s;
  }

  static bool _inRange(int v) => v >= ResponseDeadlines.min && v <= ResponseDeadlines.contactMax;

  Future<void> _pickTime(int i, {required bool start}) async {
    final l = AppLocalizations.of(context);
    final d = _weekly[i];
    final startT = _time(d.start);
    final endT = _time(d.end);
    // Boshlanish tugashdan oldin, tugash boshlanishdan keyin (5 daqiqa qadam).
    final picked = await showTimeSheet(
      context,
      title: '${weekdayName(l, d.day)} · ${start ? l.sellerProfileV3TimeStart : l.sellerProfileV3TimeEnd}',
      initial: start ? startT : endT,
      min: start ? null : _shift(startT, 5),
      max: start ? _shift(endT, -5) : null,
      minuteStep: 5,
      confirmLabel: l.commonDone,
    );
    if (picked == null || !mounted) return;
    _setDay(i, start ? d.copyWith(start: _format(picked)) : d.copyWith(end: _format(picked)));
  }

  static TimeOfDay? _shift(TimeOfDay t, int minutes) {
    final v = t.hour * 60 + t.minute + minutes;
    if (v < 0 || v >= 24 * 60) return null;
    return TimeOfDay(hour: v ~/ 60, minute: v % 60);
  }

  Future<void> _pickDeadline(String key) async {
    final l = AppLocalizations.of(context);
    final (title, text, value) = switch (key) {
      'manual' => (l.sellerCabinetContactQuestion, l.sellerCabinetContactLimit, _deadlines.manual),
      'auto' => (l.sellerCabinetDlAutoTitle, l.sellerProfileV3DeadlinesHint, _deadlines.auto),
      _ => (l.sellerCabinetDlSosTitle, l.sellerCabinetContactLimit, _deadlines.sos),
    };
    final picked = await showActionSheet<int>(
      context,
      builder: (_) => _DeadlineSheet(title: title, lead: text, initial: value),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _deadlines = switch (key) {
        // Bitta savol — "Tezkor Himoya yuborgan buyurtma" alohida so'ralmaydi (2026-11-27, egasi): o'sha javob.
        'manual' => _deadlines.copyWith(manual: picked, auto: picked),
        'auto' => _deadlines.copyWith(auto: picked),
        _ => _deadlines.copyWith(sos: picked),
      };
      _fieldErrors = {..._fieldErrors}..remove(key);
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _tried = true;
      _fieldErrors = const {};
    });
    // "Tezkor Himoya yuborgan buyurtma" muddati — umumiy javob bilan bir xil (alohida so'ralmaydi).
    final d = _deadlines.copyWith(auto: _deadlines.manual);
    if (_weekly.any(_badHours) || !_inRange(d.manual) || !_inRange(d.sos)) {
      showSnack(context, l.sellerCabinetFixErrors);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(availabilityProvider.notifier).save(widget.initial.copyWith(weekly: _weekly, deadlines: d));
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _tried = false;
      });
      showSnack(context, l.sellerCabinetAvailabilitySaved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _fieldErrors = fieldErrorsOf(e, Localizations.localeOf(context).languageCode));
      showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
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

  String? _deadlineError(AppLocalizations l, String key, int value) =>
      _fieldErrors[key] ?? (_tried && !_inRange(value) ? l.sellerCabinetContactLimit : null);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final source = ref.watch(availabilityProvider).value ?? widget.initial;
    final working = _weekly.where((d) => d.enabled).length;
    final d = _deadlines;
    final allDay = _allDay;
    final sections = <Widget>[
      _Benefits(allDay: allDay),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RowsCaption(l.sellerCabinetWorkDays),
          // 24/7 — bitta kalit (2026-11-27, egasi): yoqilsa kunlar ro'yxati kerak emas.
          RowsCard(
            children: [_AllDayRow(value: allDay, onChanged: _setAllDay)],
          ),
          const SizedBox(height: 12),
          MotionSize(
            child: allDay
                ? const SizedBox(width: double.infinity)
                : RowsCard(
                    children: [
                      for (var i = 0; i < _weekly.length; i++)
                        _DayRow(
                          day: _weekly[i],
                          error: _tried && _badHours(_weekly[i]) ? l.sellerProfileV3TimeOrder : null,
                          onToggle: (on) => _setDay(i, _weekly[i].copyWith(enabled: on)),
                          onStart: () => _pickTime(i, start: true),
                          onEnd: () => _pickTime(i, start: false),
                        ),
                    ],
                  ),
          ),
          // Ish kunlari soni va jadval holati (vaqt mintaqasi kodi ko'rsatilmaydi). 24/7 da — izoh yo'q: qatorning
          // o'zi aytadi.
          if (!allDay)
            RowsHint(
              [l.sellerCabinetWorkDaysCount(working), if (!source.custom) l.sellerProfileV3AvailDefault].join('\n'),
            ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RowsCaption(l.sellerCabinetContactTitle),
          // Bitta aniq savol (2026-11-27, egasi): "Sizga buyurtma rasmiylashtirilsa, qancha muddatda aloqaga chiqa
          // olasiz?" — eng ko'pi 30 daqiqa; "Tezkor Himoya yuborgan buyurtma" alohida qatori yo'q.
          RowsCard(
            children: [
              ValueRow(
                key: const ValueKey('availability-contact'),
                label: l.sellerCabinetContactQuestion,
                value: l.sellerProfileV3Minutes(d.manual),
                note: l.sellerCabinetContactLimit,
                error: _deadlineError(l, 'manual', d.manual),
                onTap: () => _pickDeadline('manual'),
              ),
              ValueRow(
                key: const ValueKey('availability-sos'),
                label: l.sellerCabinetDlSosTitle,
                value: l.sellerProfileV3Minutes(d.sos),
                note: l.sellerProfileV3DlSosText,
                error: _deadlineError(l, 'sos', d.sos),
                onTap: () => _pickDeadline('sos'),
              ),
            ],
          ),
        ],
      ),
    ];
    return PopScope(
      canPop: _leaving || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _confirmLeave();
      },
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                for (final (i, s) in sections.indexed) ...[
                  if (i > 0) const SizedBox(height: 22),
                  FadeSlideIn(
                    delay: Duration(milliseconds: 40 * i),
                    child: s,
                  ),
                ],
              ],
            ),
          ),
          CabinetBottomBar(
            child: WideButton(label: l.commonSave, busy: _saving, onPressed: _saving ? null : _save),
          ),
        ],
      ),
    );
  }
}

/// Bir kun: nomi, ostida "09:00 – 18:00" (har vaqt — alohida bosiladigan
/// kapsula) yoki "Dam olish", o'ngda kalit. [error] — ostida qizil.
class _DayRow extends StatelessWidget {
  const _DayRow({required this.day, required this.onToggle, required this.onStart, required this.onEnd, this.error});

  final WeeklyDay day;
  final ValueChanged<bool> onToggle;
  final VoidCallback onStart;
  final VoidCallback onEnd;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = weekdayName(l, day.day);
    final err = error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  name,
                  minScale: 0.7,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    fontWeight: FontWeight.w600,
                    color: day.enabled ? cs.onSurface : cs.onSurfaceVariant,
                  ),
                ),
                if (day.enabled)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TimeChip(
                        text: day.start,
                        semantics: '$name, ${l.sellerProfileV3TimeStart}',
                        error: err != null,
                        onTap: onStart,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text('–', style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                      ),
                      _TimeChip(
                        text: day.end,
                        semantics: '$name, ${l.sellerProfileV3TimeEnd}',
                        error: err != null,
                        onTap: onEnd,
                      ),
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      l.sellerCabinetDayOff,
                      style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                if (err != null) Text(err, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: name,
            child: AppSwitch(value: day.enabled, onChanged: onToggle),
          ),
        ],
      ),
    );
  }
}

/// Vaqt kapsulasi (`HH:MM`, och ko'k; bosiladigan joy 48 pt).
class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.text, required this.semantics, required this.onTap, this.error = false});

  final String text;
  final String semantics;
  final VoidCallback onTap;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fg = error ? cs.error : (dark ? cs.onPrimaryContainer : cs.primary);
    final bg = error ? cs.errorContainer : (dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.08));
    return Semantics(
      button: true,
      label: '$semantics, $text',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  child: Text(
                    text,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Javob muddati: tayyor qiymatlar ([ChoicePills]) va o'zi kiritadigan maydon
/// (1–1440 daqiqa). Natija — daqiqalar; null — yopildi.
class _DeadlineSheet extends StatefulWidget {
  const _DeadlineSheet({required this.title, required this.lead, required this.initial});

  final String title;
  final String lead;
  final int initial;

  @override
  State<_DeadlineSheet> createState() => _DeadlineSheetState();
}

class _DeadlineSheetState extends State<_DeadlineSheet> {
  static const _presets = [5, 10, 15, 20, 30];

  late final _ctrl = TextEditingController(text: '${widget.initial}');
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  int? get _value => int.tryParse(_ctrl.text.trim());

  void _done() {
    final l = AppLocalizations.of(context);
    final v = _value;
    if (v == null || v < ResponseDeadlines.min || v > ResponseDeadlines.contactMax) {
      setState(() => _error = l.sellerCabinetContactLimit);
      return;
    }
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = _value ?? -1;
    return ActionSheet(
      icon: AppIcons.duoClock,
      title: widget.title,
      lead: widget.lead,
      confirmLabel: l.commonDone,
      onConfirm: _done,
      cancelLabel: l.commonCancel,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        ChoicePills<int>(
          options: [for (final p in _presets) ChoiceOption(value: p, label: l.sellerCabinetMinutes(p))],
          value: _presets.contains(v) ? v : null,
          onChanged: (p) => setState(() {
            _ctrl.text = '$p';
            _error = null;
          }),
        ),
        const SizedBox(height: 14),
        LabeledField(
          controller: _ctrl,
          label: l.sellerProfileV3DeadlineCustom,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
          errorText: _error,
          onChanged: (_) => setState(() => _error = null),
        ),
      ],
    );
  }
}

/// "24/7 bog'lana olaman": nom, izoh va o'ngda kalit (butun qator bosiladi, ≥ 64 pt).
class _AllDayRow extends StatelessWidget {
  const _AllDayRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MergeSemantics(
      child: InkWell(
        key: const ValueKey('availability-24-7'),
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        l.sellerCabinetAllDayTitle,
                        minScale: 0.7,
                        style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.sellerCabinetAllDayText,
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «Ish vaqti nima beradi»: uchta qisqa gap fonsiz glif bilan (bosilmaydi). 24/7 yoqilsa ikkinchi gap
/// almashadi — silliq so'nib ("Harakatni kamaytirish"da darhol).
class _Benefits extends StatelessWidget {
  const _Benefits({required this.allDay});

  final bool allDay;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      key: const ValueKey('availability-benefits'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RowsCaption(l.sellerCabinetBenefitsTitle),
        RowsCard(
          children: [
            _Benefit(
              glyph: 'assets/images/glyphs/visibility.png',
              title: l.sellerCabinetBenefitSeeTitle,
              text: l.sellerCabinetBenefitSeeText,
            ),
            _Benefit(
              glyph: 'assets/images/glyphs/timer.png',
              title: l.sellerCabinetBenefitClockTitle,
              text: allDay ? l.sellerCabinetBenefitClockAllDay : l.sellerCabinetBenefitClockText,
            ),
            _Benefit(
              glyph: 'assets/images/glyphs/inbox.png',
              title: l.sellerCabinetBenefitOrdersTitle,
              text: l.sellerCabinetBenefitOrdersText,
            ),
          ],
        ),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.glyph, required this.title, required this.text});

  final String glyph;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ExcludeSemantics(
                child: Image.asset(glyph, width: 28, height: 28, color: cs.primary, colorBlendMode: BlendMode.srcIn),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    title,
                    minScale: 0.7,
                    style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  AnimatedSwitcher(
                    duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                    layoutBuilder: (current, previous) =>
                        Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
                    child: Text(
                      text,
                      key: ValueKey(text),
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
