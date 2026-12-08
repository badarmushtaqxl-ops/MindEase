import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/validation/credentials.dart';

/// Same cases as backend/tests/test_credentials.py.
void main() {
  test('email is trimmed and lower case', () {
    expect(normalizeEmail('  Ali.Raza@GMAIL.Com '), 'ali.raza@gmail.com');
  });

  for (final e in [
    'ali@gmail.com',
    'a.b+c@students.cuiwah.edu.pk',
    'X_Y-z@mail.co',
    ' Ali@Gmail.com ',
  ]) {
    test('good email: $e', () => expect(isValidEmail(e), isTrue));
  }

  for (final e in [
    '',
    'ali',
    'ali@',
    '@gmail.com',
    'ali@gmail',
    'ali@gmail.c',
    'ali @gmail.com',
    'ali@@gmail.com',
    'ali@gmail..com',
    'ali..x@gmail.com',
    'ali@gmail.c0m',
  ]) {
    test('bad email: "$e"', () => expect(isValidEmail(e), isFalse));
  }

  final rules = {
    '': PasswordRule.values,
    'Ab1!': [PasswordRule.length],
    'abcdefg1!': [PasswordRule.upper],
    'ABCDEFG1!': [PasswordRule.lower],
    'Abcdefgh!': [PasswordRule.digit],
    'Abcdefgh1': [PasswordRule.special],
    'Abcdefg1!': <PasswordRule>[],
    'Pass word 1': <PasswordRule>[],
  };
  rules.forEach((pw, missing) {
    test('password "$pw" misses $missing', () {
      expect(passwordMissing(pw), missing);
      expect(isAllowedPassword(pw), missing.isEmpty);
    });
  });

  test('strength', () {
    expect(passwordStrength('abc'), PasswordStrength.weak);
    expect(passwordStrength('Abcdefg1'), PasswordStrength.weak);
    expect(passwordStrength('Abcdefg1!'), PasswordStrength.medium);
    expect(passwordStrength('Abcdefghij1!'), PasswordStrength.strong);
  });

  test('more than 72 bytes is not allowed (bcrypt limit)', () {
    expect(isAllowedPassword('Aa1!${'é' * 40}'), isFalse);
    expect(isAllowedPassword('Aa1!${'x' * 68}'), isTrue);
  });

  // ── Name, age, department (same cases as test_credentials.py) ──────────
  for (final n in [
    'Ali',
    'Muhammad Rehan Khalid',
    '  Umayya   Wahid  ',
    'محمد ریحان',
    'مُحمّد علی',
    'Zoë Ann',
    'Al',
    'A' * 50,
  ]) {
    test('good name: "$n"', () => expect(isValidName(n), isTrue));
  }

  for (final n in [
    '',
    '   ',
    'A',
    'A' * 51,
    'Ali2',
    'M. Ali',
    'Abdul-Rehman',
    "O'Neil",
    'Ali_Khan',
    'Ali@home',
    'علی۲',
    'علی۔',
    '\u200c\u200c',
    'Ali\tKhan',
    '😀 Ali',
  ]) {
    test('bad name: "$n"', () => expect(isValidName(n), isFalse));
  }

  test('name is trimmed and spaces collapsed', () {
    expect(normalizeName('  Ali    Raza '), 'Ali Raza');
  });

  test('ages are 15 to 30 (one constant)', () {
    expect(ages.first, ageMin);
    expect(ages.last, ageMax);
    expect((ageMin, ageMax), (15, 30));
    expect(isValidAge(14), isFalse);
    expect(isValidAge(31), isFalse);
    expect(isValidAge(null), isFalse);
    expect(isValidAge(20), isTrue);
  });

  test('departments are the one list (codes)', () {
    expect(departments, [
      'cs',
      'se',
      'ece',
      'me',
      'ce',
      'ms',
      'math',
      'phy',
      'hum',
      'other',
    ]);
    expect(isValidDepartment('cs'), isTrue);
    expect(isValidDepartment('Computer Science'), isFalse);
    expect(isValidDepartment(null), isFalse);
  });
}
