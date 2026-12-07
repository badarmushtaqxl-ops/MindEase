"""Every scoring number lives here (MASTER-PLAN §11). Changing one means a new
SCORING_VERSION, a line in docs/DECISIONS.md and green scoring tests."""

# ---------------------------------------------------------------- M1 questionnaire
# Bumped when any M1 rule or number below changes. Saved with every result.
QUESTIONNAIRE_SCORING_VERSION = "q-pss10-v1"

ANSWER_MIN = 1  # Never
ANSWER_MAX = 5  # Very Often
ITEM_MAX = ANSWER_MAX - ANSWER_MIN  # item score = answer − 1 → 0…4

AREAS = ("A", "B", "C", "D", "E", "F")

QUESTIONS_PER_CHECKIN = 10  # 1 per area + EXTRA_QUESTIONS
EXTRA_QUESTIONS = QUESTIONS_PER_CHECKIN - len(AREAS)  # 4
MAX_REPEATS_FROM_PREVIOUS = 3

RAW_MAX = QUESTIONS_PER_CHECKIN * ITEM_MAX  # 40
AREA_SCORE_FACTOR = 100 / ITEM_MAX  # average item × 25 → 0…100

# ---------------------------------------------------------------- levels (SRDS, FR3.5)
# Low < 35 · Moderate 35 to < 67.5 · High ≥ 67.5. Used for the combined score S
# (M3) and, until M3 is merged, for the questionnaire-only placeholder result.
LEVEL_MODERATE_FROM = 35.0
LEVEL_HIGH_FROM = 67.5

# ---------------------------------------------------------------- M1 written answers
# The trained text model's stress probability p → a SUGGESTED option (§9.3).
# p < 0.2 → 1 Never, < 0.4 → 2 Rarely, < 0.6 → 3 Sometimes, < 0.8 → 4 Often,
# else 5 Very Often. Starting values; the student always confirms or changes it.
SUGGEST_OPTION_BANDS = (0.2, 0.4, 0.6, 0.8)
WRITTEN_ANSWER_MAX_CHARS = 1000
SUGGESTIONS_PER_CHECKIN = 20  # §9.6 rate limit; after it: "Please pick an option"

# ---------------------------------------------------------------- M3 habits (DECISIONS 2026-12-06)
# Umayya's sleep / screen / steps curves (legacy/umayya-flutter/lib/config/
# scoring_config.dart). Sub-score 0–100, higher = stronger stress signal.
# H = average of the habits that were entered (a skipped habit is left out).
HABITS_SCORING_VERSION = "habits-uw-v1"

SLEEP_HOURS_MAX = 24.0
SCREEN_HOURS_MAX = 24.0
STEPS_MAX = 100_000

# sleep (hours) → sub-score, piecewise linear
SLEEP_VERY_SHORT = 3.0  # ≤ 3 h → 100
SLEEP_SHORT = 5.0  # 3–5 h: 100 → 90
SLEEP_GOOD_FROM = 7.0  # 5–7 h: 90 → 10
SLEEP_GOOD_TO = 8.0  # 7–8 h → 10 (best)
SLEEP_LONG = 10.0  # 8–10 h: 10 → 30
SLEEP_VERY_LONG_SCORE = 35.0  # > 10 h
SLEEP_SCORES = (100.0, 90.0, 10.0, 30.0)  # at 3 h, 5 h, 7–8 h, 10 h

# screen time (hours) → sub-score: ≤ 2.5 h → 10, ≥ 8 h → 90, linear between
SCREEN_LOW_HOURS, SCREEN_HIGH_HOURS = 2.5, 8.0
SCREEN_LOW_SCORE, SCREEN_HIGH_SCORE = 10.0, 90.0

# steps → sub-score: ≤ 2,000 → 90, ≥ 10,000 → 10, linear between
STEPS_LOW, STEPS_HIGH = 2_000, 10_000
STEPS_LOW_SCORE, STEPS_HIGH_SCORE = 90.0, 10.0

# ---------------------------------------------------------------- M3 combine (SRDS, §11.4)
# S = wQ·Q + wD·D + wH·H, weights re-balanced over the parts that exist (FR3.4).
# Q is always present. Starting values — agree the final ones with the supervisor.
COMBINE_SCORING_VERSION = "combine-v1"
BASE_WEIGHTS = {"q": 0.5, "d": 0.3, "h": 0.2}

# SHAP reference point (the "middle of the scale") for every part.
SHAP_REFERENCE = 50.0

RESULT_SCORING_VERSION = (
    f"{COMBINE_SCORING_VERSION}+{HABITS_SCORING_VERSION}+{QUESTIONNAIRE_SCORING_VERSION}"
)
