import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

/// Tayyor sababga izoh kerakmi.
enum ReasonNote {
  /// Izoh maydoni ko'rinmaydi.
  none,

  /// Maydon bor, bo'sh qoldirsa ham bo'ladi.
  optional,

  /// Izoh majburiy ("Boshqa").
  required,
}

/// Sabab oynasidagi tayyor sabab — kapsula ([showReasonSheet]).
class ReasonChoice {
  const ReasonChoice({required this.value, required this.label, this.note = ReasonNote.optional});

  /// Backendga ketadigan kod (`busy`, `other`).
  final String value;
  final String label;
  final ReasonNote note;
}

/// Sabab so'raydigan pastki oyna (2026-11-20; Buyurtmalardagi bekor qilish
/// oynasi — endi umumiy: advokatning rad etishi, chatni yakunlash ham).
///
/// - [choices] — tayyor sabablar kapsulalari (bittasi tanlanadi; tanlangani
///   och ko'k, "✓" bilan); [initialChoice] — boshlang'ich tanlov. Izoh
///   maydoni tanlangan sababga qarab ([ReasonNote]) ko'rinadi, majburiy
///   bo'lsa yorlig'i [requiredLabel]. Sabablar bo'lmasa — faqat maydon.
/// - [submit] (tanlangan kod va izoh) muvaffaqiyatli bo'lsa oyna `true`
///   bilan yopiladi; xato oynada ko'rsatiladi: 422 maydon xatolari kapsulalar
///   ([choiceErrorKeys]) va maydon ([textErrorKeys]) ostida, qolgani —
///   umumiy matn ([errorCodes] — ekranning o'z kodlari; [generalWithField] =
///   false — maydon xatosi bo'lsa umumiy matn takrorlanmaydi). [onError]
///   xatoni o'zi hal qilsa (`true`), oyna `false` bilan yopiladi.
/// - Maydon yorlig'i ([label]) qisqa (bir qatorli, kesilmasin); "ixtiyoriy"
///   kabi izoh — [helper] da (o'raladi).
/// - So'rov ketayotganda fon va "orqaga" yopmaydi; [enableDrag] = true
///   bo'lsa ham shu paytda sudrab yopilmaydi — tutqichdan ham ([ActionSheet]
///   band paytida oynani o'zi ushlaydi). Standart — umuman sudralmaydi
///   (yozilgan izoh tasodifan yo'qolmasin).
/// - Tayyor sabablar — [ChoicePills] (oyna ichidagi yagona tanlov uslubi).
Future<bool?> showReasonSheet(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String busyLabel,
  required String keepLabel,
  required Future<void> Function(String choice, String text) submit,
  String lead = '',
  IconData? icon,
  List<ReasonChoice> choices = const [],
  String? initialChoice,
  String choicesLabel = '',
  String label = '',
  String? requiredLabel,
  String? hint,
  String? helper,
  int minLength = 0,
  int maxLength = 500,
  String? tooShortText,
  String? requiredText,
  bool danger = false,
  bool enableDrag = false,
  Map<String, String>? errorCodes,
  List<String> choiceErrorKeys = const ['reason_code'],
  List<String> textErrorKeys = const ['reason'],
  bool generalWithField = true,
  bool Function(Object error)? onError,
}) => showActionSheet<bool>(
  context,
  enableDrag: enableDrag,
  builder: (_) => ReasonSheet(
    title: title,
    confirmLabel: confirmLabel,
    busyLabel: busyLabel,
    keepLabel: keepLabel,
    submit: submit,
    lead: lead,
    icon: icon,
    choices: choices,
    initialChoice: initialChoice,
    choicesLabel: choicesLabel,
    label: label,
    requiredLabel: requiredLabel,
    hint: hint,
    helper: helper,
    minLength: minLength,
    maxLength: maxLength,
    tooShortText: tooShortText,
    requiredText: requiredText,
    danger: danger,
    dragGuard: enableDrag,
    errorCodes: errorCodes,
    choiceErrorKeys: choiceErrorKeys,
    textErrorKeys: textErrorKeys,
    generalWithField: generalWithField,
    onError: onError,
  ),
);

/// Sabab oynasining tarkibi ([showReasonSheet]; testlar va ko'rinish uchun ochiq).
class ReasonSheet extends StatefulWidget {
  const ReasonSheet({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.busyLabel,
    required this.keepLabel,
    required this.submit,
    this.lead = '',
    this.icon,
    this.choices = const [],
    this.initialChoice,
    this.choicesLabel = '',
    this.label = '',
    this.requiredLabel,
    this.hint,
    this.helper,
    this.minLength = 0,
    this.maxLength = 500,
    this.tooShortText,
    this.requiredText,
    this.danger = false,
    this.dragGuard = false,
    this.errorCodes,
    this.choiceErrorKeys = const ['reason_code'],
    this.textErrorKeys = const ['reason'],
    this.generalWithField = true,
    this.onError,
  });

  final String title;
  final String confirmLabel;
  final String busyLabel;
  final String keepLabel;
  final Future<void> Function(String choice, String text) submit;
  final String lead;
  final IconData? icon;
  final List<ReasonChoice> choices;
  final String? initialChoice;
  final String choicesLabel;
  final String label;
  final String? requiredLabel;
  final String? hint;
  final String? helper;
  final int minLength;
  final int maxLength;
  final String? tooShortText;
  final String? requiredText;
  final bool danger;

  /// Eski parametr (2026-11-23 dan hech narsa qilmaydi): so'rov paytida
  /// sudrashni endi [ActionSheet] o'zi ushlaydi — tutqichdan ham.
  final bool dragGuard;
  final Map<String, String>? errorCodes;
  final List<String> choiceErrorKeys;
  final List<String> textErrorKeys;
  final bool generalWithField;
  final bool Function(Object error)? onError;

  @override
  State<ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<ReasonSheet> {
  final _reason = TextEditingController();
  late String _choice = _initial();
  bool _busy = false;
  String _fieldError = '';
  String _choiceError = '';
  String _error = '';

  String _initial() {
    final first = widget.initialChoice;
    if (first != null && widget.choices.any((c) => c.value == first)) return first;
    return widget.choices.isEmpty ? '' : widget.choices.first.value;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  ReasonChoice? get _selected {
    for (final c in widget.choices) {
      if (c.value == _choice) return c;
    }
    return null;
  }

  /// Izoh maydoni ko'rinadimi (sabablar yo'q bo'lsa — doim).
  bool get _showField => widget.choices.isEmpty || (_selected?.note ?? ReasonNote.optional) != ReasonNote.none;

  bool get _needText => _selected?.note == ReasonNote.required;

  void _pick(String value) {
    if (_busy || value == _choice) return;
    setState(() {
      _choice = value;
      _choiceError = '';
      if (!_showField) _fieldError = '';
    });
  }

  String _firstOf(Map<String, String> fields, List<String> keys) {
    for (final k in keys) {
      final v = fields[k];
      if (v != null && v.isNotEmpty) return v;
    }
    return '';
  }

  Future<void> _go() async {
    if (_busy) return;
    final field = _showField;
    final text = field ? _reason.text.trim() : '';
    if (field && (text.length < widget.minLength || (_needText && text.isEmpty))) {
      setState(() {
        _fieldError =
            (_needText && text.isEmpty ? (widget.requiredText ?? widget.tooShortText) : widget.tooShortText) ?? '';
      });
      return;
    }
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _fieldError = '';
      _choiceError = '';
      _error = '';
    });
    try {
      await widget.submit(_choice, text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      if (widget.onError?.call(e) ?? false) {
        Navigator.of(context).pop(false);
        return;
      }
      final fields = fieldErrorsOf(e, lang);
      final fieldError = _firstOf(fields, widget.textErrorKeys);
      final choiceError = widget.choices.isEmpty ? '' : _firstOf(fields, widget.choiceErrorKeys);
      final quiet = !widget.generalWithField && (fieldError.isNotEmpty || choiceError.isNotEmpty);
      setState(() {
        _busy = false;
        _fieldError = fieldError;
        _choiceError = choiceError;
        _error = quiet || (e is ApiError && e.isAborted) ? '' : errorText(context, e, codes: widget.errorCodes);
      });
    }
  }

  Widget _field() => AppTextField(
    controller: _reason,
    enabled: !_busy,
    minLines: 3,
    maxLines: 6,
    maxLength: widget.maxLength,
    textCapitalization: TextCapitalization.sentences,
    label: _needText ? (widget.requiredLabel ?? widget.label) : widget.label,
    hint: widget.hint,
    helperText: widget.helper,
    errorText: _fieldError.isEmpty ? null : _fieldError,
    onChanged: (_) {
      if (_fieldError.isNotEmpty) setState(() => _fieldError = '');
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final List<Widget> children;
    if (widget.choices.isEmpty) {
      children = [_field()];
    } else {
      final show = _showField;
      children = [
        if (widget.choicesLabel.isNotEmpty) ...[
          Text(widget.choicesLabel, style: theme.textTheme.labelLarge),
          const SizedBox(height: 10),
        ],
        ChoicePills<String>(
          options: [for (final c in widget.choices) ChoiceOption(value: c.value, label: c.label)],
          value: _choice,
          onChanged: _busy ? null : _pick,
        ),
        if (_choiceError.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(_choiceError, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ],
        MotionSize(
          child: show
              ? Padding(padding: const EdgeInsets.only(top: 18), child: _field())
              : const SizedBox(width: double.infinity),
        ),
      ];
    }
    return ActionSheet(
      icon: widget.icon,
      title: widget.title,
      lead: widget.lead,
      danger: widget.danger,
      busy: _busy,
      canPop: !_busy,
      error: _error,
      confirmLabel: _busy ? widget.busyLabel : widget.confirmLabel,
      onConfirm: _go,
      cancelLabel: widget.keepLabel,
      onCancel: () => Navigator.of(context).pop(false),
      children: children,
    );
  }
}
