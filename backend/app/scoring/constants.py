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
