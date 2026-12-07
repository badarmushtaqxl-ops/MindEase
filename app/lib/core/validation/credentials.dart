/// Email and password rules for every sign-up and login form. The backend
/// checks the same rules again (backend/app/core/credentials.py). Pure.
library;

/// name@domain.tld (letters, digits and . _ % + - before the @).
final _emailRe = RegExp(
  r'^[a-z0-9._%+-]+@[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}$',
);

const passwordMin = 8;
const passwordStrongFrom = 12;
const passwordMaxBytes = 72; // bcrypt reads at most 72 bytes

/// Trimmed and lower case: the one form we send, save and look up.
String normalizeEmail(String email) => email.trim().toLowerCase();

bool isValidEmail(String email) {
  final e = normalizeEmail(email);
  return e.length <= 200 && !e.contains('..') && _emailRe.hasMatch(e);
}

enum PasswordRule { length, upper, lower, digit, special }

enum PasswordStrength { weak, medium, strong }

/// The rules [password] does not meet yet, in a fixed order (empty = allowed).
List<PasswordRule> passwordMissing(String password) => [
  if (password.length < passwordMin) PasswordRule.length,
  if (!RegExp('[A-Z]').hasMatch(password)) PasswordRule.upper,
  if (!RegExp('[a-z]').hasMatch(password)) PasswordRule.lower,
  if (!RegExp('[0-9]').hasMatch(password)) PasswordRule.digit,
  if (!RegExp('[^A-Za-z0-9]').hasMatch(password)) PasswordRule.special,
];

/// weak = a rule is missing (sign-up is blocked); strong = every rule and
/// [passwordStrongFrom]+ characters; medium in between.
PasswordStrength passwordStrength(String password) {
  if (passwordMissing(password).isNotEmpty) return PasswordStrength.weak;
  return password.length >= passwordStrongFrom
      ? PasswordStrength.strong
      : PasswordStrength.medium;
}

/// Sign-up may go on only with this true.
bool isAllowedPassword(String password) =>
    passwordMissing(password).isEmpty &&
    _utf8Length(password) <= passwordMaxBytes;

int _utf8Length(String s) {
  var n = 0;
  for (final r in s.runes) {
    n += r < 0x80
        ? 1
        : r < 0x800
        ? 2
        : r < 0x10000
        ? 3
        : 4;
  }
  return n;
}
