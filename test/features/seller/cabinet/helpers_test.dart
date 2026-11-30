import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/api_path.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/practice_areas.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_rules.dart';

void main() {
  test('cleanDocTitle and cleanDocText', () {
    expect(cleanDocTitle('__  Ariza   namunasi.docx'), 'Ariza namunasi');
    expect(cleanDocTitle('Da\'vo arizasi.'), 'Da\'vo arizasi');
    expect(cleanDocTitle('va h.k.'), 'va h.k.');
    expect(cleanDocTitle('3f2504e0-4f89-11d3-9a0c-0305e82c3301'), '');
    expect(cleanDocText('  _Savol  bor '), 'Savol bor');
    expect(dayOf('2026-11-13T10:00:00Z'), '2026-11-13');
    expect(dayOf(null), '');
    expect(firstNonNull([null, '', 'x']), '');
  });

  test('apiPathOf never sends the token to another host', () {
    expect(apiPathOf('/marketplace/x/download', '/fallback'), '/marketplace/x/download');
    expect(apiPathOf('', '/fallback'), '/fallback');
    expect(apiPathOf('//evil.example/x', '/fallback'), '/fallback');
    expect(apiPathOf('https://evil.example/x', '/fallback'), '/fallback');
    expect(apiPathOf('http://${Uri.parse(Env.apiBase).host}/x', '/fallback'), '/fallback');
    expect(apiPathOf('${Env.apiBase}/marketplace/e/1?inline=1', '/fallback'), '/marketplace/e/1?inline=1');
  });

  test('UploadFile extension', () {
    expect(const UploadFile(name: 'Diplom.JPEG', size: 1).extension, 'jpeg');
    expect(const UploadFile(name: 'noext', size: 1).extension, '');
    expect(const UploadFile(name: 'dot.', size: 1).extension, '');
  });

  test('practice areas: lawyers cannot pick advocate-only areas', () {
    final criminal = practiceAreaGroups.firstWhere((g) => g.key == 'criminal');
    final court = practiceAreaGroups.firstWhere((g) => g.key == 'court');
    expect(criminal.advocateOnly, isTrue);
    expect(criminal.areasFor(advocate: false), isEmpty);
    expect(criminal.areasFor(advocate: true), isNotEmpty);
    expect(court.areasFor(advocate: false), isNot(contains('court-lawyer-participation')));
    expect(court.areasFor(advocate: true), contains('court-lawyer-participation'));
    final keys = practiceAreaGroups.expand((g) => g.areas).toList();
    expect(keys.toSet().length, keys.length, reason: 'unique keys');
  });

  test('profile rules', () {
    expect(caseStatsValid(total: 10, won: 6, partial: 4), isTrue);
    expect(caseStatsValid(total: 9, won: 6, partial: 4), isFalse);
  });
}
