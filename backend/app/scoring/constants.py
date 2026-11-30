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
