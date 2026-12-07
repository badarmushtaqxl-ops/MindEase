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
}
