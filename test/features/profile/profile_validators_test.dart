import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/logic/profile_validators.dart';

void main() {
  test('name: required, at least 2 chars after trim', () {
    expect(nameProblem('  '), NameProblem.required);
    expect(nameProblem(' A '), NameProblem.tooShort);
    expect(nameProblem('Al'), isNull);
  });

  test('email: optional, must match the web regex', () {
    expect(emailProblem(''), isNull);
    expect(emailProblem('ism@mail.uz'), isNull);
    expect(emailProblem('ism@mail.u'), EmailProblem.invalid);
    expect(emailProblem('ism mail@x.uz'), EmailProblem.invalid);
  });
}
