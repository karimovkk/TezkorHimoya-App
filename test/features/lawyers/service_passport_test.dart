import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';

/// `GET /services/{id}/passport` (web `backend.ts` → `getServicePassport`, `normPassport`).
void main() {
  test('full shape: description from service, passport fields, internal money is not read', () {
    final p = ServicePassport.fromJson({
      'service': {'id': 's1', 'title': 'Ijara', 'description': '  Ijara shartnomasini tekshirish.  '},
      'passport': {
        'standard_duration': ' 3-5 ',
        'urgent_duration': 1,
        'format': 'online',
        'executor_types': ['yurist', 'advokat', 'yurist', ' '],
        'executor_type': 'ai_lawyer',
        'advokat_required': true,
        'required_documents': ['Pasport', ' ', 'Shartnoma'],
        'seller_income': 280000,
        'platform_fee': 70000,
      },
    });
    expect(p.description, 'Ijara shartnomasini tekshirish.');
    expect(p.standardDuration, '3-5');
    expect(p.urgentDuration, '1');
    expect(p.format, 'online');
    // executor_types bor — bitta executor_type e'tiborsiz; takrorlar va bo'shlar tashlanadi.
    expect(p.executorTypes, ['yurist', 'advokat']);
    expect(p.advokatRequired, isTrue);
    expect(p.requiredDocuments, ['Pasport', 'Shartnoma']);
    expect(p.documentsListed, isTrue);
    expect(p.isEmpty, isFalse);
  });

  test('executor_type fallback, advokat_required from service, numbers without decimals', () {
    final p = ServicePassport.fromJson({
      'service': {'advokat_required': 'true'},
      'passport': {'executor_type': ' юрист ', 'standard_duration': 10.0, 'urgent_duration': 2.5},
    });
    expect(p.executorTypes, ['юрист']);
    expect(p.advokatRequired, isTrue);
    expect(p.standardDuration, '10');
    expect(p.urgentDuration, '2.5');
  });

  // GM (2026-11-23, A2): pasport faqat "multi" desa — xizmat yozuvidagi aniq turlar olinadi.
  test('"multi" alone gives way to the service\'s own executor_types; without them it stays', () {
    final withList = ServicePassport.fromJson({
      'service': {
        'executor_types': ['advokat', 'yurist'],
      },
      'passport': {'executor_type': 'multi'},
    });
    expect(withList.executorTypes, ['advokat', 'yurist']);
    final alone = ServicePassport.fromJson({
      'passport': {'executor_type': 'multi'},
    });
    expect(alone.executorTypes, ['multi']);
    // Pasportning o'z turi bor — xizmatnikiga qaralmaydi (web `executorTypesOf`).
    final own = ServicePassport.fromJson({
      'service': {
        'executor_types': ['yurist'],
      },
      'passport': {'executor_type': 'advokat'},
    });
    expect(own.executorTypes, ['advokat']);
  });

  test('a legacy comma list in executor_type is split; "none" and blanks are dropped', () {
    final p = ServicePassport.fromJson({
      'passport': {'executor_type': 'advokat, yurist,,none'},
    });
    expect(p.executorTypes, ['advokat', 'yurist']);
    expect(
      ServicePassport.fromJson({
        'passport': {
          'executor_types': ['None', ' '],
        },
      }).executorTypes,
      isEmpty,
    );
  });

  test('no passport wrapper: fields from the top level', () {
    final p = ServicePassport.fromJson({'description': 'Tavsif', 'format': 'hybrid', 'required_documents': <Object>[]});
    expect(p.description, 'Tavsif');
    expect(p.format, 'hybrid');
    // Bo'sh ro'yxat — "talab qilinmaydi" (ma'lum); maydon yo'q — noma'lum.
    expect(p.requiredDocuments, isEmpty);
    expect(p.documentsListed, isTrue);
    expect(p.isEmpty, isFalse);
  });

  test('"0" durations are empty; a missing service has no description; nothing known — isEmpty', () {
    final p = ServicePassport.fromJson({
      'passport': {'standard_duration': '0', 'urgent_duration': 0, 'required_documents': null},
    });
    expect(p.standardDuration, '');
    expect(p.urgentDuration, '');
    expect(p.description, '');
    expect(p.documentsListed, isFalse);
    expect(p.isEmpty, isTrue);
    expect(ServicePassport.fromJson(null).isEmpty, isTrue);
    expect(ServicePassport.fromJson('nonsense').isEmpty, isTrue);
  });
}
