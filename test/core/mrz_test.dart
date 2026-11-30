import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/utils/mrz.dart';

/// O'zbekiston pasporti (TD3) namunasi — nazorat raqamlari hisoblab qo'yiladi (soxta shaxs).
List<String> uzPassport({
  String doc = 'AB1234567',
  String birth = '900215',
  String expiry = '301231',
  String pinfl = '31502901234567',
  String names = 'KARIMOV<<AZIZ<AKMAL',
}) {
  String c(String s) => '${Mrz.checkDigit(s)}';
  final l1 = 'P<UZB$names'.padRight(44, '<');
  final head = '$doc${c(doc)}UZB$birth${c(birth)}M$expiry${c(expiry)}$pinfl${c(pinfl)}';
  final composite = '$doc${c(doc)}$birth${c(birth)}$expiry${c(expiry)}$pinfl${c(pinfl)}';
  return [l1, '$head${c(composite)}'];
}

/// O'zbekiston ID-kartasi (TD1): JShShIR 1-qatorning qo'shimcha maydonida.
List<String> uzIdCard({String doc = 'AD1234567', String pinfl = '31502901234567'}) {
  String c(String s) => '${Mrz.checkDigit(s)}';
  final l1 = 'I<UZB$doc${c(doc)}$pinfl<';
  const birth = '900215';
  const expiry = '320101';
  final l2head = '$birth${c(birth)}F$expiry${c(expiry)}UZB<<<<<<<<<<<';
  final composite = '${l1.substring(5)}$birth${c(birth)}$expiry${c(expiry)}<<<<<<<<<<<';
  return [l1, '$l2head${c(composite)}', 'TOSHMATOVA<<MALIKA<<<<<<<<<<<<'];
}

void main() {
  group('check digit', () {
    test('ICAO examples', () {
      expect(Mrz.checkDigit('L898902C3'), 6);
      expect(Mrz.checkDigit('740812'), 2);
      expect(Mrz.checkDigit('120415'), 9);
    });
  });

  group('TD3 passport', () {
    test('ICAO 9303 specimen', () {
      final r = Mrz.parse(const [
        'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<',
        'L898902C36UTO7408122F1204159ZE184226B<<<<<10',
      ])!;
      expect(r.kind, MrzKind.passport);
      expect(r.surname, 'ERIKSSON');
      expect(r.givenNames, 'ANNA MARIA');
      expect(r.fullName, 'Eriksson Anna Maria');
      expect(r.documentNumber, 'L898902C3');
      expect(r.birthDate, DateTime(1974, 8, 12));
      expect(r.expiryDate, DateTime(2012, 4, 15));
      expect(r.sex, 'F');
      expect(r.personalNumber, 'ZE184226B');
      expect(r.pinfl, '', reason: 'not 14 digits');
    });

    test('Uzbek passport gives JShShIR', () {
      final r = Mrz.parse(uzPassport())!;
      expect(r.fullName, 'Karimov Aziz Akmal');
      expect(r.pinfl, '31502901234567');
      expect(r.documentNumber, 'AB1234567');
      expect(r.nationality, 'UZB');
      expect(r.birthDate, DateTime(1990, 2, 15));
    });

    test('camera noise: spaces, «, O instead of 0, lost trailing fillers, other text around', () {
      final [l1, l2] = uzPassport();
      // Tug'ilgan sanadagi 0 → O (raqam maydonida tuzatiladi).
      final zero = 13 + '900215'.indexOf('0');
      final withO = l2.replaceRange(zero, zero + 1, 'O');
      final r = Mrz.parse([
        "O'ZBEKISTON RESPUBLIKASI",
        l1.substring(0, 41).replaceAll('<<', '«').replaceAll('KARIMOV', 'KARI MOV'),
        withO,
      ]);
      expect(r, isNotNull);
      expect(r!.fullName, 'Karimov Aziz Akmal');
      expect(r.pinfl, '31502901234567');
    });

    test('fillers read as K are dropped from the name', () {
      final [l1, l2] = uzPassport();
      final r = Mrz.parse([l1.replaceRange(30, 44, '<<KKKK<<KK<<KK'), l2])!;
      expect(r.givenNames, 'AZIZ AKMAL');
    });

    test('wrong check digit → null', () {
      final [l1, l2] = uzPassport();
      final broken = l2.replaceRange(15, 16, l2[15] == '1' ? '2' : '1');
      expect(Mrz.parse([l1, broken]), isNull);
      expect(Mrz.parse([l1]), isNull);
      expect(Mrz.parse(const ['hello', 'world']), isNull);
    });

    test('expired', () {
      final r = Mrz.parse(uzPassport(expiry: '200101'))!;
      expect(r.expiredAt(DateTime(2026, 11, 26)), isTrue);
      expect(Mrz.parse(uzPassport())!.expiredAt(DateTime(2026, 11, 26)), isFalse);
    });
  });

  group('TD1 ID card', () {
    test('ICAO specimen', () {
      final r = Mrz.parse(const [
        'I<UTOD231458907<<<<<<<<<<<<<<<',
        '7408122F1204159UTO<<<<<<<<<<<6',
        'ERIKSSON<<ANNA<MARIA<<<<<<<<<<',
      ])!;
      expect(r.kind, MrzKind.idCard);
      expect(r.documentNumber, 'D23145890');
      expect(r.fullName, 'Eriksson Anna Maria');
    });

    test('Uzbek ID card gives JShShIR from optional data', () {
      final r = Mrz.parse(uzIdCard())!;
      expect(r.fullName, 'Toshmatova Malika');
      expect(r.pinfl, '31502901234567');
      expect(r.sex, 'F');
    });
  });

  test('titleCase keeps hyphens', () {
    expect(MrzData.titleCase('ABDUL-AZIZ  KARIMOV'), 'Abdul-Aziz Karimov');
  });
}
