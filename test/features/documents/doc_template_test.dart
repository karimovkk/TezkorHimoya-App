import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_question.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template.dart';

void main() {
  test('DocTemplate reads the detail with fields, text and card keys', () {
    final t = DocTemplate.fromJson({
      'id': 'ffe7690d-7b45-453d-b71f-ef15436eb283',
      'title': 'Мерос мол-мулкини қабул қилиш тўғрисидаги ариза.',
      'slug': 'legal-doc-v2-meros',
      'category': 'legal-doc-civil',
      'language': 'uz-cyrl',
      'has_source_file': true,
      'source_file_name': 'ariza.docx',
      'visibility': 'client',
      'template_text': 'Нотариусга\n{Ариза берувчининг Ф.И.Ш.}\n________',
      'fields': [
        {'key': 'applicant_name', 'label': 'Ариза берувчининг Ф.И.Ш.', 'required': true, 'type': 'text', 'order': 2},
        {'name': 'application_date', 'label': 'Сана', 'field_type': 'date', 'sort_order': 1, 'example': '01.01.2026'},
        {'name': 'notes', 'label': 'Изоҳ', 'tooltip': 'Ixtiyoriy'},
        {'label': 'nomsiz'},
      ],
    });
    expect(t.id, 'ffe7690d-7b45-453d-b71f-ef15436eb283');
    expect(t.name, 'Мерос мол-мулкини қабул қилиш тўғрисидаги ариза');
    expect(t.card.title, t.name);
    expect(t.card.hasSourceFile, isTrue);
    expect(t.slug, 'legal-doc-v2-meros');
    expect(t.visibility, 'client');
    expect(t.templateText, contains('{Ариза берувчининг Ф.И.Ш.}'));
    // Tartib: order/sort_order bo'yicha, tartibsizi oxirida; nomsiz tashlanadi.
    expect(t.questionnaire.map((q) => q.name), ['application_date', 'applicant_name', 'notes']);
    final date = t.questionnaire.first;
    expect(date.type, 'date');
    expect(date.placeholder, '01.01.2026');
    expect(date.order, 1);
    expect(t.questionnaire[1].required, isTrue);
    expect(t.questionnaire[2].hint, 'Ixtiyoriy');
  });

  test('fallbacks: name for title, body for text, questionnaire for fields', () {
    final t = DocTemplate.fromJson({
      'id': 'x',
      'name': 'Ishonchnoma',
      'body': 'Matn',
      'questionnaire': [
        {
          'name': 'kind',
          'type': 'select',
          'choices': [
            'Bir martalik',
            {'value': 'general', 'label': 'Bosh'},
            {'label': 'Maxsus'},
            '',
          ],
          'step': 2,
        },
      ],
    });
    expect(t.name, 'Ishonchnoma');
    expect(t.templateText, 'Matn');
    expect(t.visibility, 'client');
    final q = t.questionnaire.single;
    expect(q.label, 'kind');
    expect(q.options, ['Bir martalik', 'general', 'Maxsus']);
    expect(q.step, 2);
    expect(q.required, isFalse);
  });

  test('DocQuestion.sorted is stable for equal and missing order', () {
    final list = DocQuestion.sorted(const [
      DocQuestion(name: 'c', label: 'c'),
      DocQuestion(name: 'a', label: 'a', order: 5),
      DocQuestion(name: 'b', label: 'b', order: 5),
      DocQuestion(name: 'd', label: 'd'),
      DocQuestion(name: 'e', label: 'e', order: 1),
    ]);
    expect(list.map((q) => q.name), ['e', 'a', 'b', 'c', 'd']);
  });
}
