import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/model_helpers.dart';

void main() {
  test('textOf: first non-blank string or number, nested objects ignored', () {
    expect(textOf({'a': '', 'b': ' x ', 'c': 'y'}, ['a', 'b', 'c']), 'x');
    expect(
      textOf(
        {
          'a': {'name': 'n'},
          'b': 7,
        },
        ['a', 'b'],
      ),
      '7',
    );
    expect(textOf({}, ['a']), '');
  });

  test('personName strips a trailing technical id fragment only', () {
    expect(personName('Ali Valiyev 3fa9c2e1'), 'Ali Valiyev');
    expect(personName('Decade Smith'), 'Decade Smith');
    expect(personName('Ali 2026'), 'Ali 2026');
    expect(personName('3fa9c2e1'), '3fa9c2e1');
    expect(personName(null), '');
  });

  test('initialsOf', () {
    expect(initialsOf('dilnoza karimova xon'), 'DK');
    expect(initialsOf('  Ali '), 'A');
    expect(initialsOf(''), '');
  });

  test('firstText', () {
    expect(firstText(['', 'b', 'c']), 'b');
    expect(firstText(['', '']), '');
  });
}
