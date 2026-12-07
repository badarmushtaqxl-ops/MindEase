import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../validation/credentials.dart';

/// Live password check under a sign-up password field: a 3-part bar
/// (Weak / Medium / Strong) and the rules still missing. Weak blocks sign-up.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  static String ruleText(AppLocalizations l10n, PasswordRule r) => switch (r) {
    PasswordRule.length => l10n.authPasswordRule(passwordMin),
    PasswordRule.upper => l10n.pwRuleUpper,
    PasswordRule.lower => l10n.pwRuleLower,
    PasswordRule.digit => l10n.pwRuleDigit,
    PasswordRule.special => l10n.pwRuleSpecial,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final strength = passwordStrength(password);
    final missing = passwordMissing(password);
    final (filled, color, label) = switch (strength) {
      PasswordStrength.weak => (1, AppColors.levelHigh, l10n.pwWeak),
      PasswordStrength.medium => (2, AppColors.levelModerate, l10n.pwMedium),
      PasswordStrength.strong => (3, AppColors.levelLow, l10n.pwStrong),
    };
    final small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      key: const ValueKey('pw-meter'),
      padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 6,
                    decoration: BoxDecoration(
                      color: i < filled ? color : AppColors.borderLight,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.pwStrength(label),
            key: ValueKey('pw-strength-${strength.name}'),
            style: small?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          if (missing.isEmpty)
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.levelLow,
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(l10n.pwAllRules, style: small)),
              ],
            )
          else ...[
            Text(l10n.pwNeeds, style: small),
            for (final r in missing)
              Padding(
                key: ValueKey('pw-missing-${r.name}'),
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: AppColors.levelHigh,
                    ),
                    const SizedBox(width: 6),
                    Flexible(child: Text(ruleText(l10n, r), style: small)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
