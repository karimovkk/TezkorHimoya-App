// Forma to'plami namunasi (2026-11-24): "Yangi voqea" — `design/references/
// image copy 56.png` dagi oddiy guruhlangan ro'yxat-forma o'rniga
// `core/widgets/form_kit` bilan. Ko'rinish (`form_kit_preview_test.dart`) va
// joylashuv testi (`test/core/form_kit_test.dart`) uchun; tarmoq yo'q.
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';

/// Voqea turi (kalendar turlari bilan bir xil).
enum DemoEventType { hearing, investigative, meeting, filing, appeal, deadline, other }

/// Tezkor sana tanlovi.
enum DemoDay { today, tomorrow, nextWeek }

/// Namuna matn tilga qarab (kirill va yangi lotin — o'zbekchadan).
String demoText(Locale locale, {required String uz, required String ru, required String en}) =>
    switch ((locale.languageCode, locale.scriptCode)) {
      ('ru', _) => ru,
      ('en', _) => en,
      ('uz', 'Cyrl') => UzTranslit.latToCyr(uz),
      ('uz', 'Latn') => UzTranslit.latToNew(uz),
      _ => uz,
    };

/// "Yangi voqea" sahifasi forma to'plami bilan.
class FormKitDemo extends StatefulWidget {
  const FormKitDemo({
    super.key,
    this.type = DemoEventType.hearing,
    this.day = DemoDay.today,
    this.title = '',
    this.saveState = FormSaveState.idle,
    this.showErrors = false,
  });

  final DemoEventType type;
  final DemoDay? day;
  final String title;
  final FormSaveState saveState;
  final bool showErrors;

  static String glyphOf(DemoEventType t) => switch (t) {
    DemoEventType.hearing => 'assets/images/glyphs/gavel.png',
    DemoEventType.investigative => 'assets/images/glyphs/policy.png',
    DemoEventType.meeting => 'assets/images/glyphs/handshake.png',
    DemoEventType.filing => 'assets/images/glyphs/document.png',
    DemoEventType.appeal => 'assets/images/glyphs/scales.png',
    DemoEventType.deadline => 'assets/images/glyphs/hourglass.png',
    DemoEventType.other => 'assets/images/glyphs/calendar.png',
  };

  static String labelOf(AppLocalizations l, DemoEventType t) => switch (t) {
    DemoEventType.hearing => l.calendarTypeHearing,
    DemoEventType.investigative => l.calendarTypeInvestigative,
    DemoEventType.meeting => l.calendarTypeMeeting,
    DemoEventType.filing => l.calendarTypeFilingDeadline,
    DemoEventType.appeal => l.calendarTypeAppealDeadline,
    DemoEventType.deadline => l.calendarTypeDeadline,
    DemoEventType.other => l.calendarTypeOther,
  };

  @override
  State<FormKitDemo> createState() => _FormKitDemoState();
}

class _FormKitDemoState extends State<FormKitDemo> {
  late DemoEventType _type = widget.type;
  late DemoDay? _day = widget.day;
  late final _title = TextEditingController(text: widget.title);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    String t(String uz, String ru, String en) => demoText(locale, uz: uz, ru: ru, en: en);
    final date = switch (_day) {
      DemoDay.today || null => t('Seshanba, 24-noyabr', 'Вторник, 24 ноября', 'Tuesday, 24 November'),
      DemoDay.tomorrow => t('Chorshanba, 25-noyabr', 'Среда, 25 ноября', 'Wednesday, 25 November'),
      DemoDay.nextWeek => t('Seshanba, 1-dekabr', 'Вторник, 1 декабря', 'Tuesday, 1 December'),
    };
    return FormScaffold(
      title: l.calendarFormTitle,
      hero: FormHero(
        image: 'assets/images/glyphs/calendar.png',
        title: l.calendarFormTitle,
        lead: t(
          "Sud majlisi, uchrashuv yoki muddatni kalendarga qo'shing.",
          'Добавьте заседание, встречу или срок в календарь.',
          'Add a hearing, a meeting or a deadline to your calendar.',
        ),
      ),
      saveBar: FormSaveBar(label: l.commonSave, state: widget.saveState, onPressed: () {}, onDone: () {}),
      children: [
        FormSection(
          title: l.calendarFieldType,
          framed: false,
          children: [
            FormChoiceCards<DemoEventType>(
              choices: [
                for (final v in DemoEventType.values)
                  FormChoice(value: v, label: FormKitDemo.labelOf(l, v), image: FormKitDemo.glyphOf(v)),
              ],
              value: _type,
              onChanged: (v) => setState(() => _type = v),
            ),
          ],
        ),
        FormSection(
          children: [
            FormTextRow(
              icon: AppIcons.edit,
              label: l.calendarFieldTitle,
              hint: l.calendarFieldTitleHint,
              controller: _title,
              error: widget.showErrors ? l.calendarErrTitle : null,
            ),
          ],
        ),
        FormSection(
          title: l.calendarGroupTime,
          header: FormQuickChips<DemoDay>(
            items: [
              (DemoDay.today, l.calendarToday),
              (DemoDay.tomorrow, t('Ertaga', 'Завтра', 'Tomorrow')),
              (DemoDay.nextWeek, t('Keyingi hafta', 'Через неделю', 'Next week')),
            ],
            value: _day,
            onChanged: (d) => setState(() => _day = d),
          ),
          children: [
            FormFieldRow(icon: AppIcons.calendar, label: l.calendarFieldDate, value: date, onTap: () {}),
            FormFieldRow(icon: AppIcons.schedule, label: l.calendarFieldStart, value: '09:00', onTap: () {}),
            FormFieldRow(
              icon: AppIcons.timer,
              label: l.calendarFieldEnd,
              placeholder: l.calendarFieldEndNone,
              error: widget.showErrors ? l.calendarErrEnd : null,
              onTap: () {},
            ),
          ],
        ),
        FormSection(
          title: l.calendarGroupMore,
          children: [
            FormTextRow(icon: AppIcons.place, label: l.calendarFieldLocation, hint: l.calendarFieldLocationHint),
            FormFieldRow(
              icon: AppIcons.notifications,
              label: l.calendarFieldReminder,
              value: l.calendarReminderMinutes(30),
              onTap: () {},
            ),
          ],
        ),
      ],
    );
  }
}
