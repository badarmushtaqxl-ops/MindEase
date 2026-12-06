# MindEase — 2-day plan to show one working flow (~40%)

Goal for the demo: **one student check-in from start to end**, built by both of
us in the same repo:

```
Login → Home → Start check-in
   → 10 questions shuffled from the 60 (EN / UR / Roman)      M1  Rehan
   → typed diary (ML score + safety help)                     M2  Rehan
   → habits: sleep, screen time, steps (manual / skip)        M3  Umayya
   → Result: level (Low/Moderate/High) + score                M3  Umayya
             + SHAP chart and easy reasons                    M5  Rehan
   → Planner (normal or light plan by level)                  M8  Umayya
Admin web: dashboard counts + content                         M10 Umayya
```

Left for after the demo (say so honestly if asked): voice diary (Whisper), AI
score suggestion for written answers, chatbot, community, payments,
counselors, ML model C, full RLS tests, CI.

---

## Rule 1 — link the code NOW, not at the end

Both of us work in **one GitHub repo** (`badarmushtaqxl-ops/MindEase`, private),
each on our own branch, and we merge into `main` **at least twice a day**.
Merging two separate projects at the end always breaks things (different
folders, different packages, different API shapes). Linking now costs 10 minutes.

```
main                  ← always working; only merged code
rehan/checkin         ← Rehan: M1, M2, M5
umayya/habits-planner ← Umayya: M3, M8, M10
```

## Rule 2 — the contract (agree this first, then build separately)

Backend (FastAPI) functions each person exposes in their module's `service.py`:

```python
# Rehan — M1  (app/modules/questionnaire/service.py)
async def questionnaire_result(session, assessment_id) -> dict:
    # {"q_score": 72.5, "raw": 29,
    #  "area_scores": {"A": 87.5, "B": 75, ...},
    #  "n_by_area":   {"A": 2, "B": 2, ...}}

# Rehan — M2  (app/modules/diary/service.py)
async def diary_for_day(session, student_id, day) -> dict | None:
    # {"d_score": 70.0, "topics": ["exams", "sleep"], "safety_flag": False}  or None if skipped

# Umayya — M3 (app/modules/habits/service.py)
async def habits_for_day(session, student_id, day) -> dict | None:
    # {"h_score": 62.5, "parts": {"sleep": 50, "screen": 75, "steps": 62.5}}  or None

# Umayya — M3 (app/scoring/combine.py) — pure function
def combine(q: float, d: float | None, h: float | None) -> dict:
    # {"final_score": 69.75, "level": "high", "weights_used": {"q": 0.5, "d": 0.3, "h": 0.2}}

# Rehan — M5 (app/scoring/shap_explain.py) — pure function
def explain(q_part: dict, d: float | None, h_parts: dict | None,
            weights_used: dict, reference: float = 50) -> dict:
    # {"pieces": [{"key": "diary", "label": "...", "phi": 6.0}, ...],
    #  "headline": "Today's stress is High mainly because of ...",
    #  "reasons":  [{"text": "...", "action": "..."}, ...]}
```

The result route `POST /api/v1/checkins/{id}/result` (Umayya) calls all of the
above, saves `analysis_results` in one transaction, and returns:

```json
{ "final_score": 69.75, "level": "high",
  "weights_used": {"q":0.5,"d":0.3,"h":0.2},
  "explanation": { "pieces": [...], "headline": "...", "reasons": [...] } }
```

Until the other person's part is merged, use a **stub** that returns the
example values above. Replace the stub when the real code lands.

Flutter: one app (Umayya's existing project, with her theme). Rehan adds
`lib/features/checkin/`, `lib/features/diary/`, `lib/features/result_explain/`.
Umayya owns `lib/features/habits/`, `result` level card, `planner/`, `admin/`.
Screens pass data by IDs (`assessment_id`, date), never by sharing widgets
across features.

---

## Day 1

| Time | Rehan | Umayya |
|---|---|---|
| Morning | Connect local folder to the GitHub repo (prompt R-A). Backend skeleton + Supabase login check (R-B). | Push her Flutter project into `app/` on her branch; add the theme files; Supabase project + tables for her modules |
| Midday | Question bank: 60 questions in `seed.sql`, Urdu + Roman Urdu drafts, picking + scoring + API (R-C) | Habits API + `combine()` + result route with stubs for Rehan's parts |
| Afternoon | Question screens in her app, with her theme (R-D) | Habits screen, level card, planner (finish) |
| Evening | **Merge both branches into main.** Run the flow on a phone up to the habits screen. | ← same |

## Day 2

| Time | Rehan | Umayya |
|---|---|---|
| Morning | ML model A (multilingual embeddings + LR on Dreaddit + own Urdu / Roman set) + typed diary + safety help (R-E) | Admin dashboard counts + content list (M10) |
| Midday | SHAP `explain()` + result explanation widget (R-F) | Planner reads the latest level (normal / light plan) |
| Afternoon | **Merge.** Full flow on a phone. Fix only what breaks (R-G). | ← same |
| Evening | Demo seed data, rehearse the story twice, each explains the other's modules | ← same |

---

## Rehan's prompts for Claude Code (paste one at a time)

**R-A — connect to GitHub**
```
My partner created a private GitHub repo: https://github.com/badarmushtaqxl-ops/MindEase
(it has only README.md on main). Connect this folder to it: if git is not
initialised, init it; add the remote as origin; pull main (allow unrelated
histories); keep both README.md and our CLAUDE.md/docs; commit; push main.
Then create and push branch rehan/checkin. Explain each command in one line.
If git asks me to log in, tell me exactly what to do.
Read docs/TWO-DAY-PLAN.md — it replaces the 14-day plan for the next 2 days.
```

**R-B — backend skeleton (fast)**
```
Following docs/TWO-DAY-PLAN.md and MASTER-PLAN §6.1 and §8.3–8.4: create the
FastAPI backend skeleton (config, /health, JWT check of the Supabase token,
current_user, require_role("student")), requirements, .env.example and a test
for /health. Keep it minimal — no CI yet. Show me the Windows commands to run it.
```

**R-C — question bank, picking and scoring (M1 backend)**
```
Build M1 backend from MASTER-PLAN §11.1 and Appendix A, with the contract in
docs/TWO-DAY-PLAN.md: SQL for question_bank (Q1–Q60, area A–F, text_en, text_ur,
text_ur_latn), answer_options (1–5), assessments, assessment_questions,
assessment_answers; seed all 60 English questions exactly from Appendix A, and
draft Urdu and Roman Urdu versions (mark them "draft" in source); pick_questions()
(one per area + 4 more from all 60, max 3 repeats from the previous check-in,
shuffled); scoring item = answer − 1, Q = raw/40×100, area scores; routes
POST /api/v1/checkins/today, PUT /checkins/{id}/answers/{qid},
POST /checkins/{id}/submit; questionnaire_result() as in the contract. Tests for
picking and scoring (all 1s → 0, all 5s → 100, example → 72.5).
```

**R-D — question screens (in Umayya's app and theme)**
```
In the Flutter app under app/, add lib/features/checkin/: one question per
screen, "3 of 10" progress, five answer buttons (Never … Very Often), the
EN | اردو | Roman switch and "Show all three", Urdu right-to-left, Back / Next,
Submit, then go to the diary screen. Use the app's existing theme and widgets —
do not create new colours or fonts. Call the M1 API.
```

**R-E — typed diary with ML model A**
```
Build M2 typed diary from MASTER-PLAN §9.3, §15 M2 and §18 with the contract in
docs/TWO-DAY-PLAN.md: in ml/, train model A exactly as MASTER-PLAN §9.3
(multilingual sentence embeddings + Logistic Regression, Dreaddit + our own
Urdu / Roman Urdu set, TF-IDF baseline), save models/stress_text_v1.joblib and
metrics_v1.json per language and explain the numbers to me; backend app/ml/text_model.py,
app/ai/safety.py (keyword lists EN / UR / Roman — show me the list to review),
journal_entries table, POST /api/v1/diary (safety first, then D = 100 × p),
diary_for_day(); Flutter diary screen with a Skip button and the help sheet.
Topics can be a simple keyword match for now.
```

**R-F — SHAP explanation (M5)**
```
Build explain() from MASTER-PLAN §12.1–12.3 exactly as the contract in
docs/TWO-DAY-PLAN.md (φ per area, diary and each habit, reference 50, headline
for High / Moderate / Low, top-3 reasons with actions). Test that the φ values
add up to S − 50 and match the Ayesha example (+19.75). Flutter: a result
explanation widget (horizontal bar chart with fl_chart + headline + reasons)
placed under Umayya's level card on the result screen.
```

**R-G — merge day**
```
We merged rehan/checkin and umayya/habits-planner into main. Run the backend
tests, then help me run the full flow on an Android phone/emulator:
login → questions → diary → habits → result with SHAP → planner. Find what
breaks and fix one thing at a time. Do not add new features.
```

## Umayya's first prompt for Claude Code

```
Read CLAUDE.md, docs/TWO-DAY-PLAN.md and MASTER-PLAN §11.3–11.4, §15 M3, M8, M10.
I am Umayya. My existing Flutter project is at <path>. Move it into app/ in this
repo on branch umayya/habits-planner without changing any screen or the theme,
then build habits_for_day(), combine() and POST /api/v1/checkins/{id}/result
exactly as the contract in docs/TWO-DAY-PLAN.md, using stubs for Rehan's
questionnaire_result(), diary_for_day() and explain() until his code is merged.
```
