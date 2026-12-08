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

// ── Profile rules (name, age, department) ─────────────────────────────────
// The SAME rules as backend/app/core/credentials.py and the sign-up trigger
// (migration 0019). Change them in all three places together.

const nameMin = 2;
const nameMax = 50;

/// English / Latin letters and Urdu (Arabic) script letters with their vowel
/// marks; ZWNJ inside Urdu words. No digits (also no Urdu digits ۰-۹), dots,
/// hyphens or symbols (DECISIONS 2026-12-09).
final _nameWordRe = RegExp(
  r'^[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u024F'
  r'\u0610-\u061A\u0620-\u065F\u066E-\u06D3\u06D5-\u06DC\u06DF-\u06E8'
  r'\u06EA-\u06EF\u06FA-\u06FC\u06FF\u0750-\u077F\u200C]+$',
);

/// Trimmed, and any run of spaces inside made one space (the form we check
/// and send).
String normalizeName(String name) =>
    name.trim().replaceAll(RegExp(' {2,}'), ' ');

/// Letters and single spaces between words, 2–50 characters after trimming.
bool isValidName(String name) {
  final n = normalizeName(name);
  if (n.length < nameMin || n.length > nameMax) return false;
  return n
      .split(' ')
      .every(
        (w) => _nameWordRe.hasMatch(w) && w.replaceAll('\u200C', '') != '',
      );
}

/// The ages a student may choose (a dropdown). To change it (e.g. to 17 or
/// 18), change it here, in credentials.py and with a NEW migration.
const ageMin = 15;
const ageMax = 30;
final ages = List<int>.unmodifiable([for (var a = ageMin; a <= ageMax; a++) a]);

bool isValidAge(int? age) => age != null && age >= ageMin && age <= ageMax;

/// Department codes, in the order the dropdown shows them. Stored as the
/// code; the screen shows the translated name (departmentLabel).
const departments = [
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
];

bool isValidDepartment(String? code) =>
    code != null && departments.contains(code);
