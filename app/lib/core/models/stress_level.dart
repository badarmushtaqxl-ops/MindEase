/// The three stress levels. The level always comes from the backend's fixed
/// rules (app/scoring/levels.py) — the app never works it out (rule 5).
enum StressLevel {
  low,
  moderate,
  high;

  static StressLevel parse(Object? v) => StressLevel.values.byName('$v');
}
