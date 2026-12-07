# MindEase — Master Plan

**AI-Driven Stress Detection, Recovery & Support for Students — Final Year Project**
COMSATS University Islamabad, Wah Campus · Department of Computer Science
Supervisor: Ma'am Seema Islam
Team: Muhammad Rehan Khalid (CIIT/FA23-BCS-140/WAH) · Umayya Wahid (CIIT/FA23-BCS-172/WAH)
Version 1.0 · 28 November 2026 · Based on the approved proposal (12 modules) and the SRDS

---

## How to use this document

- This is the **full specification**. `CLAUDE.md` in the repo root is the short
  rule sheet and the current status. Read `CLAUDE.md` first, then the part of
  this plan you are working on.
- Both members should read **Parts 1 to 3 fully** (sections 1–13). They explain
  how the whole system works: the check-in, the scoring, the SHAP explanation,
  login, roles and consent. The examiners will ask both of you about them.
- Section 15 has one spec per module. Read your own modules in detail and skim
  the others.
- The SRDS is the approved design. This plan adds the **how** (exact rules,
  tables, routes, tests) without changing the **what**. If something here
  disagrees with the SRDS, the SRDS wins until the supervisor agrees to change
  it; write the change in `docs/DECISIONS.md` and update both.
- Numbers marked **starting value** (weights, thresholds, time limits) are our
  own choices. They are written here so the code has one source of truth. Tune
  them with the supervisor and record the final values in `docs/DECISIONS.md`.

## Table of contents

**Part 1 — The project**
1. What we are building and why
2. What the proposal and the supervisor asked for, and where each answer lives
3. One full story: from sign-up to a finished counselor session

**Part 2 — Foundations**
4. Technology stack and why
5. System architecture
6. Repository layout and module boundaries
7. Database design

**Part 3 — Core engines**
8. Login, roles and consent
9. AI and ML: speech, the ML stress model, the language model and datasets (9.8: why these models)
10. The check-in pipeline
11. Stress scoring (question bank, diary, habits, weighted combine)
12. Explainable AI with SHAP
13. Personal baseline, trends and exam comparison

**Part 4 — Platform and modules**
14. Security design (protecting the backend when the app is bypassed)
15. Every module (all 12, plus accounts and consent)
16. Appointments, sessions and payments
17. Admin portal and privacy-preserving insights
18. Safety: danger signals and the help message
19. API conventions
20. Frontend design

**Part 5 — Delivery**
21. Testing strategy
22. Deployment
23. Build plan: how to start, the work workflow, and the phases
24. Teamwork process
25. Decisions already made and mistakes to avoid
26. Risks and how we handle them
27. Glossary

**Appendix A** — Question bank (60 items)

---

# PART 1 — THE PROJECT

## 1. What we are building and why

### 1.1 The problem in plain words

University students in Pakistan face stress from exams, assignments, family
expectations, money worries and too little sleep. Many notice it only when it
already hurts their studies. Some feel shy about visiting a counselor. Most
stress apps give a number or general tips, rarely support Urdu, and do not say
**why** the result came out that way or **what to do next**.

### 1.2 What MindEase does

1. **Checks** stress with 10 questions picked and shuffled from the **60-question
   MindEase bank** every time (six areas: academic workload and exams; mind, body
   and sleep; feelings and worries; coping and motivation; people, money and life
   outside; overall impact), scored the same way as PSS-10. Each question can be
   seen in English, Urdu or Roman Urdu. A student can tap an
   option or write an answer in their own words; for a written answer, AI
   suggests a score and the student confirms or changes it.
2. **Listens**: the student can type or speak about the day. **Whisper** turns
   speech into text, the student corrects it, our own **ML stress model**
   (trained on the Dreaddit dataset and our own Urdu / Roman Urdu set) gives a
   diary score, AI finds the topics (studies, sleep, family…), and a safety
   check looks for danger signals.
3. **Adds habits**: sleep (typed), screen time and steps (automatic from the
   phone, typed, or skipped).
4. **Scores**: the backend combines the available parts with a weighted
   average (re-balanced when a part is missing) into a score from 0 to 100, and
   sets the level: **Low** (below 35), **Moderate** (35 to below 67.5) or
   **High** (67.5 and above).
5. **Explains**: exact SHAP values show how much each area of the
   questionnaire, the diary, sleep, screen time and steps pushed the score up or
   down, in a bar chart and easy sentences ("Today's stress is High mainly
   because of…"), each linked to a helpful action. SHAP also shows which words in
   the diary made it sound stressed.
6. **Tracks**: a personal baseline from the first check-ins, a trend (up, down,
   about the same), weekly and monthly graphs, a weekly summary, and a
   comparison around exam dates.
7. **Helps**: suggested content (music, stories, videos, recitations, short
   relaxation exercises) ranked by what helped this student before, saved to
   favourites and played again any time, plus the student's own relaxing items
   added to My Collection; a study plan
   with short sessions and breaks, lighter when stress is High; an AI chatbot
   for general support; a moderated community; and counselor appointments.
8. **Connects to people**: verified counselors set free time slots, accept
   requests, run chat, voice or video sessions, keep private notes, and — only
   with the student's consent — see the student's records. One appointment after
   a High result is free; later ones are paid through Polar test mode.
9. **Protects privacy**: the admin manages content, accounts, reported posts
   and appointment records, but sees **counts only**, never diaries, chats,
   counselor notes or an individual student's results.

### 1.3 What makes it different

| | Typical stress app | Paper questionnaire | MindEase |
|---|---|---|---|
| Languages | Usually English | One language per copy | English, Urdu, Roman Urdu |
| Written answers | No | No | Yes, our trained text model suggests a score, student confirms |
| Diary by voice | Rarely | No | Yes, with topics and a safety check |
| Habits in the score | Rarely | No | Optional sleep, screen time, steps |
| Says **why** | No | No | Exact SHAP contribution per part |
| Personal baseline and exam view | Rarely | No | Yes |
| Next steps | General tips | None | Content ranked by what helped **this** student, study plan, chatbot, counselor |
| Counselor with consent | Rarely | No | Yes, consent can be withdrawn any time |
| Admin sees private data | Often | — | Never; counts only |

Our own contributions (what we design, not what a library does):
- A transparent stress score: the level comes from written rules, not a black
  box, and every point of it can be explained with exact SHAP values.
- Machine learning where it helps: Whisper for Urdu/English speech and our own
  trained text stress model for the diary, both measured honestly per language.
- A rotating question bank in three languages, so check-ins stay fresh while
  still covering every area.
- AI is used only to **understand language**, and the student confirms every
  AI-suggested score.
- A personal baseline and exam-time comparison that speak in "possible links",
  never in causes.
- Recommendation effectiveness: before/after stress ratings decide which
  activities are suggested first.
- Privacy by design: private schema, RLS, consent per counselor, admin counts only.

### 1.4 Who uses it

| User | Portal | Uses it for |
|---|---|---|
| Student | Flutter Android app | Check-ins, results, progress, suggestions, planner, chatbot, community, booking |
| Counselor | Flutter Android app (Counselor portal) | Profile, free slots, requests, sessions, notes, shared records, community replies |
| Administrator | Flutter Web (Admin portal) | Content, accounts, counselor verification, reported posts, appointments, activity log, counts |
| Polar (external system) | — | Takes test payments and sends payment events |

### 1.5 What MindEase is not

- Not a diagnosis tool. It never names an illness.
- Not an emergency service. In danger it shows who to contact.
- Not a replacement for a counselor. It points to one when needed.
- Not handling real money in the FYP (Polar sandbox only). No iOS build.

---

## 2. What the proposal and the supervisor asked for, and where each answer lives

| Asked for | What we do | Where in this plan |
|---|---|---|
| Questions in English, Urdu and Roman Urdu | Bank of 60 in three languages, 10 shuffled per check-in, EN / UR / Roman switch and "show all three" | §11.1, §15 M1, Appendix A |
| AI understands written answers | Our trained text model suggests an option score, student confirms or changes it | §9.3, §11.1 |
| Low / Moderate / High from answers and rules | Weighted average with re-balancing; fixed thresholds | §11 |
| Explain the main reasons in simple words | Exact SHAP per part, chart, sentences, linked actions | §12 |
| Voice-based check-in with a proper speech model | Whisper (Hugging Face) → student corrects → ML score | §9.2, §15 M2 |
| Machine learning for stress detection, with datasets | Diary text model chosen by measurement on our own Urdu / Roman Urdu test set (v1: TF-IDF + Logistic Regression, trained on Dreaddit + own set; see `ml/MODEL_CARD.md`); tabular model C on our own pilot data | §9.3, §9.7 |
| SHAP explanation in easy words (why Low or High) | Area-level and word-level SHAP with plain sentences | §12 |
| Save, replay and add relaxing content | Favourites, play again, recently played, own items in My Collection | §15 M6 |
| Sleep, screen time, steps, all optional | Sleep typed; screen time and steps Automatic / Manual / Skip | §11.3, §15 M3 |
| Personal baseline | Built from the first 5 check-ins | §13.1 |
| Trigger and pattern detection (exams, weekly summary) | Exam windows, trend, weekly summary, topic counts | §13 |
| Recommendation effectiveness tracking | Before/after ratings rank activities | §15 M6 |
| Adaptive recovery and study planner | Short sessions, lighter when High, carry tasks forward | §15 M8 |
| Chatbot with consent to use the result | Context includes the result only with consent | §9.5, §15 M7 |
| Counselor booking, free and paid | One free after a High result, then Polar test mode | §16 |
| Records shared only with consent | Consent per counselor, withdrawable, enforced in API and RLS | §8.4, §14 |
| Privacy-preserving admin insights | Counts only, no private content, no per-student result | §17 |
| Community with anonymous option and reporting | Posts, replies, reactions, report → hidden until review | §15 M11 |
| Three separate portals | Student, Counselor (mobile) and Admin (web), role-checked | §8, §20 |
| Not a medical diagnosis | Notice on every result, diary and chat screen | §18, CLAUDE.md rule 2 |
| Both members understand the whole system | Walkthroughs, cross-review, swap test | §24 |

---

## 3. One full story: from sign-up to a finished counselor session

This is the whole system in one example. Both members should be able to tell
this story without notes. (Names are made up.)

**Day 1, minute 0 — Sign up.** Ayesha installs MindEase, skips the intro
screens and picks **Student** on the role selector. She enters her name,
university email, department and password, and ticks **Consent to Wellness
Support**. Supabase Auth creates her account and sends a verification email.
After she verifies, the backend creates her profile with role `student`, saves
her default sharing preference, and shows the one-time notice: *"MindEase gives
general support and is not a medical diagnosis."* She chooses **Roman Urdu**.

**Minute 3 — Start a check-in.** She taps **Start Check-in**. The backend picks
10 questions from all 60 in the bank — at least one from each of the six
areas — and shuffles them (her classmate who checks in a minute later gets a
different 10). They appear one per screen in Roman Urdu, each with the five
answers Never · Rarely · Sometimes · Often · Very Often; on question 6 she taps
**اردو** to read the Urdu version of a word she is unsure about. For question 3 she does
not tap an option; she writes: *"Har waqt tension rehti hai, neend bhi nahi
aati."* The backend runs **only that sentence** through our trained text model
on our own server (nothing leaves it). It suggests option **5 (Very Often)**. Ayesha sees
"Suggested: Very Often" and taps **Confirm**. (She could tap **Change**.)
The questionnaire cannot be submitted until all 10 answers are confirmed.

**Minute 6 — Diary by voice.** She taps the microphone and speaks for 40
seconds about her exams. Whisper turns the audio into Urdu text and the app shows
it; she fixes one word and taps **Analyse**. The safety check runs first
(keywords in three languages): nothing found. Our ML model gives a
stress probability of 0.70 → diary score **70**; the keyword lists find the
topics **exams, sleep**.

**Minute 7 — Habits.** She types **5 hours** of sleep. Screen time is set to
**Automatic** (the phone reports **8 hours**) and steps to **Manual**: she types
**3,000**.

**Minute 7 — Result.** The backend calculates (details in §11 and §12):

```
10 answers (1–5) − 1 each, added = 29 / 40  → Q = 72.5   (PSS-10 style)
diary score                       → D = 70
habits: sleep 5 h → 50, screen 8 h → 75, steps 3,000 → 62.5   → H = 62.5
weights (all parts present)       → Q 0.5 · D 0.3 · H 0.2
S = 0.5×72.5 + 0.3×70 + 0.2×62.5 = 36.25 + 21 + 12.5 = 69.75   → HIGH (≥ 67.5)
```

SHAP (reference value 50 for her first check-in):

```
starting point (reference)        50.00
diary                             +6.00
academic workload and exams       +3.75
mind, body and sleep              +2.50
feelings and worries              +2.50
screen time                       +1.67
coping and motivation             +1.25
overall impact and control        +1.25
steps                             +0.83
people/money/outside, sleep hours +0.00
                          total = 69.75
```

The Result screen shows **High** in red **and** the word "High", the bar chart,
and an easy headline: *"Today's stress is High mainly because of what you wrote
about exams and your answers about academic workload and exams."* *"Your screen time (8 h)
added a little."* Tapping **Why this diary score?** highlights the words that
made the diary sound stressed. Each reason has an action:
"Take a 10-minute break every hour", "Try putting the phone away 1 hour before
sleep". The "not a diagnosis" line is shown. Everything — component scores,
weights used, SHAP values, reference — is saved with the result.

**Minute 8 — Help.** Because the level is High, the result offers three
buttons: **Suggestions**, **Lighter study plan** and **Talk to a counselor
(first appointment free)**.

**Minute 9 — Suggestions.** The backend picks content tagged for High stress
and her top reasons (exams, screen time), in her language. She opens a
5-minute breathing exercise, rates her stress **8/10** before and **5/10**
after. That before/after drop is saved and will push this exercise up for her
next time. She taps the heart to save it to **Favourites** so she can play it again
later, and adds her own calming nasheed link to **My Collection**.

**Minute 12 — Study plan.** She adds three tasks (Data Structures revision,
3 hours, due in 2 days; a lab report, 1 hour; a quiz, 1 hour). Because her
latest level is High, the planner makes **25-minute sessions with 10-minute
breaks**, a calming activity after every two sessions, and stops at 4 hours of
study for the day. The leftover hour moves to tomorrow.

**Minute 20 — Chatbot.** She opens the chatbot. Her consent to "use my latest
result in the chatbot" is on, so the backend adds only *"latest level: High;
top reasons: diary, academic workload and exams"* to the context — no name, no email,
no diary text. The reply gives general tips and suggests a counselor. It is
labelled AI-generated and shows the "not a diagnosis" line.

**Minute 25 — Booking (free).** She opens Counselors, sees two verified
counselors and picks Dr. Sana's free slot tomorrow at 4 pm, **video**. The
backend checks: slot still free; Ayesha has a High result in the last 14 days;
she has never used her free appointment → the appointment is created as
**Requested**, `is_free = true`, and her sharing consent for Dr. Sana is
switched on (pre-ticked from her sign-up choice, and she can switch it off).

**Day 1, evening — Counselor accepts.** Dr. Sana (role `counselor`,
`verified = true`) opens the Counselor portal, sees the request and taps
**Accept**. The appointment becomes **Accepted** and a meeting link is created.

**Day 2, 4 pm — Session.** Dr. Sana opens Ayesha's records from the
appointment. The backend checks the **active consent** for this counselor →
returns results, graphs, habits, diary topics and chat history. (If Ayesha had
withdrawn consent, Dr. Sana would see *"Student has not shared records."*)
They talk by video. Dr. Sana writes a **private note**, which only she can
read, and marks the appointment **Completed**.

**Day 9 — Paid appointment.** Ayesha books a second session. The free one is
used, so the appointment is **Payment Pending** and the slot is held for 30
minutes. The backend creates a **Polar sandbox checkout**; she pays with a
Polar test card on the Polar page. Polar sends `order.paid` to the webhook. The
backend **verifies the signature**, matches the checkout to the appointment,
saves status `paid`, amount and Polar reference (never the card), and moves the
appointment to **Requested**.

**Day 14 — Progress.** After five check-ins on five days her **baseline** is
ready (average 61). Her last-7-day average is 54 → *"Your reported stress is
going down compared with your usual."* She had added her exam dates; the exam
view says: *"During exams your reported stress was on average 12 points higher
than in the week before. This may be linked to exams."* The weekly summary lists
her most common topics and the activity that helped most.

**Any day — Community and admin.** Ayesha posts anonymously; Dr. Sana replies
with a **Counselor** label. Another student reports an unkind post; it is hidden
at once (**Under Review**). The admin opens the web portal: the dashboard shows
only totals (students, counselors, active this week, open reports, upcoming
appointments, a donut of Low/Moderate/High totals). The admin restores or
removes the reported post. At no point can the admin open Ayesha's diary, chats
or results — there is no screen and no API for that.

---

# PART 2 — FOUNDATIONS

## 4. Technology stack and why

### 4.1 The stack

| Layer | Technology | Why this one |
|---|---|---|
| Mobile app | **Flutter** (stable) + **Dart** | One code base for the Android app and the web admin portal; the existing UI is already Flutter |
| Admin portal | **Flutter Web** | Same widgets, theme and API client as the app (SRDS FR10.1) |
| State management | **flutter_riverpod** | Simple, testable, no context juggling |
| Navigation | **go_router** | Route guards per role (student / counselor / admin) |
| HTTP | **dio** | Interceptors add the JWT and refresh once on 401 |
| Login | **supabase_flutter** (Auth only) | Sign up, email verification, sessions, password reset |
| Charts | **fl_chart** | Factor bar chart, weekly/monthly line charts, admin donut |
| Languages | **flutter_localizations** + **gen-l10n** (ARB files) | English, Urdu (RTL), Roman Urdu |
| Voice | **record** | Records the voice check-in / voice chat as an audio file |
| Phone data | **health** (Health Connect, steps) and an Android usage-stats plugin (screen time) — chosen in the phone-data spike | Automatic steps and screen time, only with permission |
| Backend | **Python 3.12** + **FastAPI** | Async, automatic validation, OpenAPI docs; Python is where the scoring and AI code lives |
| Validation | **Pydantic v2** (`extra="forbid"`) | Every input checked; unknown fields rejected |
| Database access | **SQLAlchemy 2 (async)** + **asyncpg** | Real transactions; lets us set the RLS context per request |
| Database | **Supabase PostgreSQL** | Relational data, RLS, SQL functions for counts |
| Auth | **Supabase Auth** + **PyJWT** (JWKS) in the backend | Hashed passwords, email verification, signed tokens checked on every request |
| Migrations | **Supabase CLI** (SQL files) | Tables, RLS policies and functions are all SQL and live in git |
| Scoring / XAI | Plain Python (+ `numpy`) and the **`shap`** library | Exact SHAP for the score (§12.1); `shap.LinearExplainer` / Partition explainer for diary words (§12.5) |
| Speech to text | **Whisper** through Hugging Face `transformers` / `faster-whisper` | Urdu + English, language detection, Urdu fine-tuned models available (§9.2) |
| ML text model | **scikit-learn**, chosen by measurement on our own test set (§9.3, §9.8). v1 = TF-IDF + Logistic Regression; candidates include `paraphrase-multilingual-MiniLM-L12-v2` embeddings (sentence-transformers) | Our own trained diary stress model, three languages (§9.3, `ml/MODEL_CARD.md`) |
| Datasets | **Dreaddit** (main) + our own Urdu / Roman Urdu labelled set; public student-stress survey datasets optional for model C | §9.3, §9.7 |
| Language model | One `AIProvider` adapter; **provider chosen in the Phase 0 spike** | **Chatbot replies only** (SRDS). Transliteration / post checks: later option |
| Payments | **Polar sandbox** (checkout sessions, `order.paid` webhook) | Test payments without real money (proposal M12) |
| Sessions | In-app chat + **Jitsi Meet** link (confirm in Spike) | Free video/voice without building our own media server |
| Background jobs | **APScheduler** inside the API process | Only a few small jobs (expire holds, carry tasks); no queue server needed |
| Rate limits | **slowapi** (in-memory, one server) | Stops spamming AI and login; enough for one instance |
| Quality | pytest, ruff, flutter analyze, flutter test, GitHub Actions | Same checks on every pull request |

### 4.2 Why two languages (plus SQL)

- **Dart** (Flutter) for every screen, because one code base gives the Android
  app and the web portal.
- **Python** for the backend, because scoring, SHAP and AI client libraries
  are best there.
- **SQL** for tables, RLS policies and the admin count functions.

### 4.3 Decisions we already made (do not reopen without a reason)

- **Modular monolith.** One FastAPI app split into module folders with strict
  boundaries. Easier for two people to build, test and deploy.
- **The app never talks to tables directly.** Supabase is used from Flutter for
  login only. All data goes through FastAPI (SRDS 3.3.5). Tables live in
  schema `app`, which the Supabase Data API does not expose.
- **The level comes from rules; ML feeds one part of it.** The stress level is a
  transparent weighted average (proposal, SRDS FR3.4–3.5). Our trained ML model
  gives the diary score D, Whisper gives the text. SRDS 5.6 must be updated to
  say this (§9.1).
- **Exact SHAP for the score.** Because the score is linear in its parts, SHAP
  values are exact and cheap (§12). The `shap` library proves our numbers match
  and explains the diary words.
- **No Redis, no Celery.** The few background jobs run in APScheduler. If we
  ever run more than one API instance, revisit this.
- **No Firebase.** Supabase covers login and data (proposal: DBMS = Supabase).

### 4.4 External services

| Service | Used for | Key stored where | Notes |
|---|---|---|---|
| Supabase Auth | Sign up, login, tokens, email verification | Publishable/anon key in the app (safe); service role key **backend only** | Service role key only for admin user actions (suspend, delete) |
| Supabase PostgreSQL | All data | Database URL for role `mindease_api` **backend only** | Schema `app` not exposed |
| AI language model API | Chatbot replies only | **Backend only** | Provider to be confirmed (Phase 0 spike) |
| Hugging Face | Download Whisper and transformer models (or a hosted inference endpoint) | HF token **backend only** if needed | Check each model's licence before use |
| Polar (sandbox) | Test checkout and payment events | Access token and webhook secret **backend only** | Sandbox base URL `https://sandbox-api.polar.sh/v1` |
| Jitsi Meet | Voice/video room per appointment | none | Check current sign-in rules for room creation in the spike |

### 4.5 Licences and content rules

- Flutter packages and Python libraries: MIT, BSD or Apache-2.0. Record each
  one with its version in `docs/DECISIONS.md` when added.
- **Questionnaire:** the 60 items are the team's own (no licence needed). The
  scoring method follows PSS-10 (Cohen et al.) — cite PSS-10 in the report as the
  model for the scoring. If any item from a published scale is added later,
  check its licence first.
- **Datasets:** Dreaddit — cite Turcan & McKeown (2019) and follow its terms.
- **Models:** Whisper and Hugging Face models — note each model's licence in
  `docs/DECISIONS.md`.
- Content library items (music, videos, recitations) are **links** to sources
  that allow sharing, or items we have permission to use. Record the source of
  each item in the `source` field.

---

## 5. System architecture

### 5.1 The big picture

```
   Student / Counselor                      Administrator
   Flutter Android app                      Flutter Web (browser)
          │  HTTPS (JSON + JWT)                    │
          └────────────────┬───────────────────────┘
                           ▼
                  ┌──────────────────┐        login only
                  │ FastAPI backend  │◄──────────────────────┐
                  │  app/modules/*   │                       │
                  │  app/scoring/*   │              Supabase Auth
                  │  app/ai/*        │              (JWT, JWKS)
                  └───┬────┬────┬────┘                       ▲
                      │    │    │                            │ sign up / log in
       SQL (RLS on)   │    │    │  HTTPS                     │
                      ▼    │    ▼                    Flutter apps
          Supabase PostgreSQL   AI language model API
          schema "app"     │    (provider TBC)
                           ▼
                     Polar sandbox  ──webhook──►  FastAPI /payments/polar/webhook
```

### 5.2 The parts

| Part | Runs where | Talks to |
|---|---|---|
| Flutter app (`main_mobile.dart`) | Android phone | Supabase Auth (login), FastAPI (everything else), Jitsi (session link) |
| Flutter web (`main_admin.dart`) | Browser | Supabase Auth (login), FastAPI |
| FastAPI backend | One server (hosting TBC) | Supabase Postgres, Supabase Auth admin API, AI API, Polar |
| Supabase | Supabase cloud | — |
| AI API | Provider cloud | — |
| Polar | Polar cloud | FastAPI webhook |

### 5.3 Two database roles, on purpose

```
mindease_api     → used for every user request.
                   Logs in, then runs:  SET LOCAL ROLE authenticated
                   + request.jwt.claims  → all RLS policies apply (auth.uid()).
mindease_system  → used only by: the Polar webhook, the scheduled jobs,
                   and the admin count functions' owner.
                   Has exactly the grants those jobs need, nothing more.
```

The Supabase `postgres` superuser and the `service_role` key are **never** used
by request handlers. (Superusers and `service_role` bypass RLS.)

### 5.4 Background jobs (APScheduler, inside the API)

| Job | Every | Does |
|---|---|---|
| `expire_payment_holds` | 5 min | Payment Pending older than 30 min → Expired; slot freed |
| `expire_unanswered_requests` | 15 min | Requested appointments whose slot start has passed → Expired; free credit restored |
| `carry_over_tasks` | daily 00:10 PKT | Unfinished planner tasks move to the next day (also done lazily when the planner opens) |
| `cleanup_audio` | hourly | Deletes temporary audio files older than 1 hour |

Jobs take a Postgres advisory lock so they never run twice at the same time.

### 5.5 Why a modular monolith

- One code base, one deploy, one database transaction for a whole check-in.
- Modules still have hard boundaries (§6.2), so each person can change their
  module without breaking the other's.
- Microservices would add network calls and separate deploys for no benefit at
  our size. We can explain this choice in the viva.

---

## 6. Repository layout and module boundaries

### 6.1 Layout

```
mindease/
├── CLAUDE.md
├── .env.example
├── .gitattributes                  (* text=auto eol=lf)
├── docs/
│   ├── MASTER-PLAN.md
│   ├── DECISIONS.md
│   └── SRDS.pdf
├── supabase/
│   ├── config.toml
│   ├── migrations/
│   │   ├── 0001_schema_and_roles.sql
│   │   ├── 0002_users_profiles_consents.sql
│   │   ├── 0003_checkin_tables.sql
│   │   ├── …
│   │   └── 00xx_rls_policies.sql
│   └── seed.sql                    (60 questions ×3 languages, demo content)
├── backend/
│   ├── pyproject.toml
│   ├── app/
│   │   ├── main.py                 (creates app, includes routers, starts scheduler)
│   │   ├── core/
│   │   │   ├── config.py           (pydantic-settings, reads .env)
│   │   │   ├── db.py               (engine, user_session(), system_session())
│   │   │   ├── auth.py             (JWT check against Supabase JWKS)
│   │   │   ├── deps.py             (current_user, require_role, require_verified_counselor)
│   │   │   ├── consent.py          (has_active_share, has_chatbot_consent)
│   │   │   ├── activity_log.py     (the only writer of activity_logs)
│   │   │   ├── ratelimit.py
│   │   │   └── errors.py
│   │   ├── ml/
│   │   │   ├── speech.py           (Whisper: trim silence, transcribe)
│   │   │   ├── text_model.py       (loads the embedding model + stress_text_vN, predict, word SHAP)
│   │   │   └── models/             (versioned model files + metrics_vN.json)
│   │   ├── ai/
│   │   │   ├── provider.py         (AIProvider base + the chosen provider)
│   │   │   ├── prompts.py          (all prompts in one place)
│   │   │   ├── safety.py           (keyword lists ×3 languages + AI flag merge)
│   │   │   └── redact.py           (removes emails, phone numbers, names we know)
│   │   ├── scoring/
│   │   │   ├── constants.py        (weights, thresholds, habit rules — one place)
│   │   │   ├── pss10.py
│   │   │   ├── habits.py
│   │   │   ├── combine.py
│   │   │   ├── shap_explain.py
│   │   │   └── baseline.py
│   │   └── modules/
│   │       ├── accounts/           (FR0: profile, consent, role routing)
│   │       ├── questionnaire/      (M1)
│   │       ├── diary/              (M2)
│   │       ├── habits/             (M3)
│   │       ├── results/            (M3 combine + M5 explain)
│   │       ├── progress/           (M4)
│   │       ├── recommendations/    (M6)
│   │       ├── chatbot/            (M7)
│   │       ├── planner/            (M8)
│   │       ├── counselors/         (M9: profiles, slots, appointments, sessions, notes, shared records)
│   │       ├── admin/              (M10)
│   │       ├── community/          (M11)
│   │       └── payments/           (M12)
│   └── tests/
├── app/                            (Flutter)
│   ├── pubspec.yaml
│   ├── l10n/  app_en.arb  app_ur.arb  app_ur_Latn.arb
│   └── lib/
│       ├── main_mobile.dart
│       ├── main_admin.dart
│       ├── core/  api/  auth/  theme/  router/  widgets/  l10n/
│       └── features/
│           ├── onboarding/  auth/  profile_consent/
│           ├── checkin/ (M1+M2+M3 screens)  result/ (M5)
│           ├── progress/ (M4)  suggestions/ (M6)  chatbot/ (M7)  planner/ (M8)
│           ├── counselors_student/ (M9 student side)  counselor_portal/ (M9)
│           ├── community/ (M11)  payments/ (M12)
│           └── admin/ (M10: dashboard, content, accounts, reports, appointments, activity)
├── ml/                             (training: notebooks, train_lr.py, train_tf.py, evaluate.py; data/ not in git)
└── scripts/
    ├── create_admin.py
    ├── seed_demo.py               (demo students, counselors, results — demo only)
    └── check_rls.py               (tries cross-user reads and must fail)
```

Each backend module folder has the same files:

```
schemas.py   → Pydantic request/response models (extra="forbid")
service.py   → the module's logic; the ONLY thing other modules may call
router.py    → FastAPI routes (thin: check, call service, return)
```

### 6.2 The module boundary rule

```python
# ALLOWED — call another module's service
from app.modules.results import service as results_service
latest = await results_service.latest_level(session, student_id)

# FORBIDDEN — query another module's tables from outside that module
await session.execute(text("select * from app.analysis_results where ..."))  # not from planner/
```

Why: when every module talks through a few functions, one person can change
their module without breaking the other person's.

---

## 7. Database design

### 7.1 Rules

1. All tables live in schema **`app`**. Supabase's exposed schemas stay
   `public` (empty of our data) — so the app cannot reach our tables through the
   Data API even with a valid token.
2. Primary keys are UUIDs (`gen_random_uuid()`).
3. Every table has `created_at timestamptz default now()`; tables that change
   also have `updated_at`.
4. Times are `timestamptz` in UTC. "Today" for a student means the calendar day
   in **Asia/Karachi**; the backend converts.
5. JSONB only for data with no fixed shape (SHAP values, AI topics). Anything we
   filter on gets a real column.
6. Every table with personal data has an owner column (`student_id`,
   `counselor_id` or `author_id`) and RLS with `FORCE`.
7. Table names follow the ERD in the SRDS (USER → `users`, JOURNAL_ENTRY →
   `journal_entries`, BEHAVIOUR_DAILY → `behaviour_daily`, …). Small supporting
   tables (answers, messages, replies) are added as the SRDS says.

### 7.2 Tables

Grouped by module. Columns listed are the important ones.

**Accounts and consent** (Umayya: schema + consent · Rehan: auth checks)

| Table | Key columns |
|---|---|
| `users` | id (= `auth.users.id`), role (`student`/`counselor`/`admin`), full_name, email, status (`active`/`suspended`/`deleted`), preferred_language (`en`/`ur`/`ur_latn`), created_at |
| `student_profiles` | user_id, university, department, semester, default_share_consent (bool, from the sign-up checkbox), notice_accepted_at |
| `counselors` | user_id, professional_title, qualification, bio, fee_pkr, verified (bool), verified_at, verified_by, polar_product_id |
| `consents` | id, student_id, kind (`chatbot_uses_result` / `share_records`), counselor_id (NULL for chatbot), active (bool), given_at, withdrawn_at · unique(student_id, kind, counselor_id) |
| `activity_logs` | id, actor_user_id, actor_role, action, target_type, target_id, details (JSONB, **never private text**), created_at |

**Check-in** (Rehan: M1, M2, M5 · Umayya: M3)

| Table | Key columns |
|---|---|
| `question_bank` | id (`Q1`…`Q60`), area (`A`…`F`), text_en, text_ur, text_ur_latn, source, version, active — 60 rows (Appendix A) |
| `answer_options` | value (1–5), label_en, label_ur, label_ur_latn |
| `assessment_questions` | assessment_id, student_id, position (1–10), question_id — the 10 picked for this check-in |
| `assessments` | id, student_id, checkin_date (local date), language, raw (0–40), q_score (0–100), area_scores (JSONB), self_rating (0–10, optional), status (`draft`/`submitted`), submitted_at · unique(student_id, checkin_date) |
| `assessment_answers` | id, assessment_id, student_id, question_id, shown_language, answer_type (`option`/`written`), written_text (NULL for options), ai_suggested_option (1–5 or NULL), confirmed_option (1–5), changed_by_student (bool) |
| `journal_entries` | id, student_id, checkin_date, source (`text`/`voice`), text, language, topics (JSONB list), d_score (0–100), stress_prob, model_version, word_shap (JSONB: top words up/down), stt_model, safety_flag (bool), created_at |
| `behaviour_daily` | id, student_id, day, sleep_hours, screen_hours, screen_source (`auto`/`manual`/`skip`), steps, steps_source (`auto`/`manual`/`skip`) · unique(student_id, day) |
| `analysis_results` | id, student_id, assessment_id, journal_id, behaviour_id, checkin_date, q_score, d_score, h_score, h_parts (JSONB: sleep/screen/steps sub-scores), weights_used (JSONB), final_score (0–100), level (`low`/`moderate`/`high`), reference (JSONB: base value + per-part reference), shap_values (JSONB), reasons (JSONB: sentence keys + actions), scoring_version |

**Progress** (Umayya: M4)

| Table | Key columns |
|---|---|
| `baselines` | student_id, ready (bool), results_used (int), mean_score, std_score, mean_q, mean_d, mean_h, mean_sleep, mean_screen, mean_steps, computed_at |
| `exam_periods` | id, student_id, title, start_date, end_date |

**Recommendations and content** (Umayya: M6 and the admin side in M10)

| Table | Key columns |
|---|---|
| `content_items` | id, type (`music`/`story`/`video`/`recitation`/`exercise`), title, description, language, url, duration_min, levels (array of `low`/`moderate`/`high`), factor_tags (array: `workload_exams`/`mind_body`/`feelings`/`coping`/`people_money`/`overall`/`diary`/`sleep`/`screen`/`steps`/`exams`/`general`), source, active (bool), created_by |
| `recommendations` | id, student_id, result_id, content_id, rank, reason_key, created_at |
| `favourites` | student_id, content_id, created_at · primary key (student_id, content_id) |
| `user_content` | id, student_id, title, type, url, note, created_at — the student's own relaxing items, private, never suggested to others |
| `play_history` | id, student_id, content_id or user_content_id, played_at — for "Recently played" and "Play again" |
| `activity_ratings` | id, student_id, content_id, before (1–10), after (1–10), effect (= before − after), created_at |

**Chatbot** (Rehan: M7)

| Table | Key columns |
|---|---|
| `chat_sessions` | id, student_id, title, use_result (bool, copy of consent at start), created_at |
| `chat_messages` | id, session_id, student_id, role (`user`/`assistant`), content, source (`text`/`voice`), safety_flag, provider, latency_ms, created_at |

**Planner** (Umayya: M8)

| Table | Key columns |
|---|---|
| `study_tasks` | id, student_id, subject, title, estimated_min, remaining_min, deadline, priority (1–3), status (`open`/`done`) |
| `study_plans` | id, student_id, plan_date, mode (`normal`/`light`), level_used, created_at · unique(student_id, plan_date) |
| `plan_items` | id, plan_id, student_id, kind (`study`/`break`/`calming`), task_id, content_id, start_time, minutes, done (bool) |

**Counselors and appointments** (Umayya: M9 · Rehan: payments M12)

| Table | Key columns |
|---|---|
| `availability_slots` | id, counselor_id, starts_at, ends_at, status (`free`/`held`/`booked`) |
| `appointments` | id, student_id, counselor_id, slot_id, session_type (`chat`/`voice`/`video`), is_free (bool), status (`payment_pending`/`requested`/`accepted`/`declined`/`completed`/`cancelled`/`expired`), meeting_url, hold_expires_at, created_at |
| `free_credits` | student_id, used (bool), used_on_appointment_id, restored_count |
| `session_messages` | id, appointment_id, sender_id, content, created_at |
| `counselor_notes` | id, appointment_id, counselor_id, student_id, note, created_at |
| `payments` | id, appointment_id, student_id, amount_pkr, currency, status (`pending`/`paid`/`failed`/`refunded`/`refund_needed`), polar_checkout_id, polar_order_id, created_at, paid_at |
| `webhook_events` | id (Polar `webhook-id`), type, received_at, processed (bool) — makes the webhook idempotent |

**Community** (Rehan: M11 · Umayya: moderation screen in M10)

| Table | Key columns |
|---|---|
| `community_posts` | id, author_id, anonymous (bool), text, status (`published`/`under_review`/`removed`), safety_checked (bool), created_at |
| `post_replies` | id, post_id, author_id, anonymous, text, status, is_counselor_reply (bool) |
| `post_reactions` | post_id, user_id, kind (`support`) · primary key (post_id, user_id) |
| `post_reports` | id, post_id, reply_id, reporter_id, reason, status (`open`/`closed`), decision (`restored`/`removed`), decided_by, decided_at |

### 7.3 Row Level Security

Every table above has:

```sql
alter table app.analysis_results enable row level security;
alter table app.analysis_results force row level security;
```

Helper functions (in schema `app`, `security definer`, `stable`, owned by
`mindease_system`, search_path fixed):

```sql
app.my_role()                         -- role of auth.uid() from app.users
app.is_verified_counselor()           -- counselor and verified and active
app.has_active_share(student uuid)    -- active share_records consent from student to auth.uid()
```

Policies (the important ones):

```sql
-- students see and write only their own rows
create policy own_rows on app.analysis_results
  using (student_id = auth.uid())
  with check (student_id = auth.uid());

-- a verified counselor may READ a student's rows only with active consent
create policy counselor_shared_read on app.analysis_results
  for select using (app.is_verified_counselor() and app.has_active_share(student_id));
-- same counselor_shared_read on: journal_entries, behaviour_daily, chat_sessions,
-- chat_messages, baselines (FR9.6). NOT on assessment_answers written_text.

-- counselor notes: only the author, nobody else (no admin policy at all)
create policy author_only on app.counselor_notes
  using (counselor_id = auth.uid()) with check (counselor_id = auth.uid());

-- admin: NO policy on journal_entries, chat_messages, counselor_notes,
-- assessment_answers, analysis_results. Admin counts come from app.admin_counts().
```

The admin dashboard numbers come from `security definer` functions that return
**aggregates only** and check `app.my_role() = 'admin'` first, e.g.
`app.admin_counts()`, `app.admin_level_totals(period)`,
`app.admin_active_students(days)`.

**Lesson to remember:** the Supabase `postgres` user and `service_role` skip
RLS. Tests and request handlers must use `mindease_api` + `SET LOCAL ROLE
authenticated`, or the RLS tests prove nothing.

### 7.4 The activity log

- `activity_log.record(session, action, target_type, target_id, details)` is
  the only code that writes `activity_logs`. `mindease_api` has INSERT and
  SELECT on it only (no UPDATE, no DELETE).
- `details` never contains diary text, chat text, answers, notes or scores.
- Logged actions: login, logout, failed login (from the backend's view), role
  denied, consent given/withdrawn, counselor verified, account suspended/
  deleted, content added/edited/removed, post reported, report decided,
  appointment created/accepted/declined/completed/expired, payment paid/
  failed/refunded.
- The admin **Activity log** screen lists these with filters (date, action,
  role). It shows the actor's role and the action, not private content.

---
# PART 3 — CORE ENGINES

## 8. Login, roles and consent

### 8.1 Sign up (Supabase Auth + backend profile)

1. On the role selector the user picks **Student**, **Counselor** or
   **Admin**; the form changes (SRDS 3.3.1).
   - Student: full name, university email, department (dropdown), password,
     **Consent to Wellness Support** checkbox.
   - Counselor: full name, institutional email, professional title, password.
   - Admin: full name, email, password — **only when `APP_ENV=demo`**. In real
     use admin accounts are created by the system owner with a script; the
     admin tab is hidden.
2. Flutter calls `supabase.auth.signUp(email, password, data: {role, full_name})`.
   Supabase sends the verification email.
3. After the first login, Flutter calls `POST /api/v1/accounts/bootstrap`. The
   backend reads the role from the **verified token's metadata**, but trusts it
   only for `student` and `counselor` (never `admin`), and creates `users` +
   `student_profiles` or `counselors` (`verified = false`).
4. Students see the one-time notice ("general support, not a diagnosis") and
   must tap **I understand** before the first check-in (FR0.6).

Password rules: at least 8 characters (Supabase setting), email must be
verified before the app opens any portal.

### 8.2 Log in and role routing

```
Flutter: supabase.auth.signInWithPassword(email, password)
      → access token (JWT) + refresh token (kept by supabase_flutter)
Flutter: GET /api/v1/accounts/me   (Authorization: Bearer <JWT>)
Backend: verify JWT → load app.users row → return {role, status, verified, language}
Flutter router:
   student                         → Student portal
   counselor and verified          → Counselor portal
   counselor and not verified      → "Waiting for admin verification" screen
   admin  (web build only)         → Admin portal
   suspended / deleted             → "Your account is suspended" + log out
   role does not match this build  → "Please use the MindEase app / admin website"
```

The router decides **which screens exist**; the backend decides **what is
allowed**. Even if someone edits the app, every API route checks the role
again (FR0.2, FR0.3).

### 8.3 JWT check in FastAPI

```python
# core/auth.py
JWKS = PyJWKClient(f"{SUPABASE_URL}/auth/v1/.well-known/jwks.json", cache_keys=True)

def verify(token: str) -> Claims:
    if SUPABASE_JWT_SECRET:              # legacy HS256 project
        payload = jwt.decode(token, SUPABASE_JWT_SECRET, algorithms=["HS256"], audience="authenticated")
    else:                                # signing keys (ES256/RS256)
        key = JWKS.get_signing_key_from_jwt(token).key
        payload = jwt.decode(token, key, algorithms=["ES256", "RS256"], audience="authenticated",
                             issuer=f"{SUPABASE_URL}/auth/v1")
    return Claims(sub=UUID(payload["sub"]), email=payload.get("email"))
```

- Check which signing method the Supabase project uses (Project Settings → JWT
  keys) in Phase 0 and set only the matching setting.
- Expired or bad token → `401`. The app's dio interceptor refreshes the session
  once and retries; if that fails, it logs the user out.

### 8.4 FastAPI dependencies

```python
async def current_user(token = Depends(bearer), db = Depends(user_session)) -> User:   # → 401
    # verifies JWT, runs SET LOCAL ROLE authenticated + request.jwt.claims,
    # loads app.users; suspended/deleted → 403 "account suspended"

def require_role(*roles):                       # → 403 if role not in roles
def require_verified_counselor():               # → 403 "waiting for verification"
```

Routers attach these at **router level**, so a new route is protected by
default:

```python
router = APIRouter(prefix="/api/v1/planner",
                   dependencies=[Depends(require_role("student"))])
```

### 8.5 The per-request database session

```python
async with engine.begin() as conn:                        # one transaction per request
    await conn.execute(text("set local role authenticated"))
    await conn.execute(text("select set_config('request.jwt.claims', :c, true)"),
                       {"c": json.dumps({"sub": str(user_id), "role": "authenticated"})})
    ...                                                   # every query now runs under RLS
```

`SET LOCAL` ends with the transaction, so it cannot leak into the next request
that reuses the pooled connection. If the claims are missing, `auth.uid()` is
NULL and every policy matches **nothing** — safe by default.

`system_session()` (webhook, jobs) runs `SET LOCAL ROLE mindease_system` and is
never available to user routes.

### 8.6 Consent

Two kinds, both stored in `consents` and both changeable any time in
**Profile → Privacy** (FR0.5):

| Kind | Meaning | Default |
|---|---|---|
| `chatbot_uses_result` | The chatbot may see the latest level and top reasons | Off until the student switches it on (asked the first time the chatbot opens) |
| `share_records` (per counselor) | This counselor may see results, graphs, habits, diary and chat history | When a student books a counselor, it is **pre-ticked from the sign-up checkbox** and shown on the booking screen; the student can untick it |

Rules:
- Consent is per counselor. Sharing with Dr. Sana does not share with anyone else.
- Withdrawing sets `active = false, withdrawn_at = now()`; the next request by
  the counselor gets "Student has not shared records" (RLS + API both check).
- Every change writes an activity log row (`consent_given` /
  `consent_withdrawn`) with no private content.
- A counselor can open shared records only from an appointment with that
  student (`View Shared Student Records` precondition).

### 8.7 Log out

`supabase.auth.signOut()` → tokens removed from the device (FR0.7), local
drafts of unfinished check-ins are kept only on that device and cleared on
logout too. The backend logs `logout`.

---

## 9. AI and ML: speech, the ML stress model, the language model and datasets

### 9.1 The idea in one line

**Machine learning reads the text, a language model writes the chat replies,
rules decide the level, and SHAP explains everything.** Each piece has one job
(as in SRDS 2.5.2, 3.3.4 and 5.6):

| Piece | Job | Where it is used |
|---|---|---|
| **Speech to text (Whisper)** | Turn a voice note into text in Urdu or English | M2 voice diary, M7 voice chat |
| **ML text stress model** (our own trained model, §9.3) | Read diary text → diary score D; read a written questionnaire answer → **suggest an option 1–5** (the student confirms or changes it) | M1, M2, and as a signal in M7 |
| **ML model C** (tabular, our own trained model) | Learn which factors lead to Low / Moderate / High from student-stress datasets, then from MindEase's own data | ML chapter now; optional second line on the result later (§9.7) |
| **Keyword lists** (EN / Urdu / Roman) | Diary topics | M2 |
| **Language model API** (provider to be confirmed) | **Chatbot replies only** | M7 |
| **Safety keywords + flags** | Spot danger signals, even when AI is down | M1, M2, M7, M11 (§18) |
| **Scoring rules** | Combine Q, D, H into S and set Low / Moderate / High | M3 (§11) |
| **SHAP** | Explain the result (parts) and the diary score (words) | M5 (§12) |

> **SRDS note:** the updated SRDS (2.5.2, 3.3.4, 5.6) matches this table: the
> level is set by the rules, a trained text model (picked after testing) scores
> written answers and diary text, Whisper turns speech into text, and the
> language model API writes chatbot replies.
>
> **Later options (not used now):** Urdu ↔ Roman Urdu transliteration and AI
> checks of community posts with the language model. They would need an SRDS
> change and the redaction rules of §9.5 before use.
> and tell the supervisor, so the document and the code match.

### 9.2 Voice: speech to text with Whisper (Modules 2 and 7)

The supervisor suggested a proper speech model so that what the student says is
written correctly. We use **Whisper** (OpenAI's open-source speech recognition
model), loaded through the **Hugging Face `transformers` library** (or the
faster `faster-whisper` runtime). *(If the supervisor named a different model,
swap it in the same adapter — nothing else changes.)*

**Why Whisper:** it handles Urdu and English, detects the language by itself,
and Urdu fine-tuned versions are already published on Hugging Face. For example,
one Urdu model fine-tuned from Whisper large-v3 reports a word error rate (WER)
of 21.8 on the FLEURS test set, and a fine-tuned Whisper-small Urdu model
reports 35.44% WER. These are the model authors' numbers on their test sets;
**we measure our own** on our clips (below).

**Pipeline (backend, `ai/speech.py`):**

```
1. App records with the `record` package: 16 kHz, mono, max 2 minutes
2. Upload to POST /diary/transcribe  (or /chat/.../voice)
3. Trim silence (voice activity detection, e.g. silero-vad) → shorter, cleaner audio
4. Whisper: language = auto (ur / en). Output text in Urdu script or English
5. Roman Urdu speakers: Whisper writes Urdu script. The app shows it as is;
   the student may correct or retype it in Roman Urdu. (A "Show in Roman Urdu"
   button needs transliteration — a later option, not used now.)
6. The student reads and corrects the text (FR2.3) → only then it is analysed
7. The audio file is deleted (kept at most 1 hour, never in the database)
```

**Spike (Phase 0):** record **20 clips** (10 Urdu, 10 English, some mixed
Urdu-English, phone microphone, a quiet and a noisy room). Compare 2–3 models
(for example Whisper small, Whisper medium / large-v3-turbo, and one Urdu
fine-tuned model from Hugging Face). Write down WER, time per clip on our
server and memory use in `docs/DECISIONS.md`. Pick the best one the server can
run within the 10-second target; if none fits, use a hosted inference endpoint.

### 9.3 The ML stress model for text (Module 2) — our own trained model

**Why ML here.** The proposal says MindEase uses AI to understand what the
student writes or says and to estimate stress from it. The diary is the one
place where a trained ML model fits naturally: it reads free text in three
languages and gives a stress probability. `D = round(100 × p, 1)`. The final
level is still set by the transparent rules (§11.4), and SHAP explains both.

**How Model A is chosen: by measurement, not in advance.** Five candidates
(§9.8) are trained on the same data and split, and the rules in §9.8 — main
measure: macro-F1 on **our own Urdu + Roman Urdu test set** — pick the one the
app uses. The result, the numbers and why the others lost are in
[`ml/MODEL_CARD.md`](../ml/MODEL_CARD.md); every number comes from
`ml/models/metrics_v1.json`. When the own set grows or is corrected, the
comparison is run again and the winner may change (new `stress_text_vN`).

**Current Model A (`stress_text_v1`, measured 2026-11-30): TF-IDF + Logistic Regression**

```
diary text (English / Urdu / Roman Urdu)
   → TF-IDF features: word 1–2-grams + character 2–5-grams (scikit-learn)
   → Logistic Regression (scikit-learn), trained by us
   → p = probability that the text expresses stress   → D = round(100 × p, 1)
```

Why it won (numbers in the model card):
- **Best on our own test set** (macro-F1 0.868) and the only candidate that
  works on **Roman Urdu** (0.868 vs 0.57–0.60 for every embedding model).
  Character n-grams cope with the many Roman Urdu spellings; the multilingual
  embedding model knows Urdu script, not Urdu in English letters.
- **Gives a real probability**, about 2 ms per entry on CPU, a ~2 MB file, no
  paid API, no student text leaving our server.
- **Exactly explainable:** SHAP `LinearExplainer` gives every word its own
  value (§12.5).
- Embeddings + LR / MLP were better on English Dreaddit (0.75–0.77 vs 0.73),
  but our users write Urdu and Roman Urdu, so rule 1 of §9.8 puts them behind.

**Honest caveat:** the own test set is small (76 sentences) and still a draft
written by the team, so the interval is wide (0.79–0.93). The numbers go in the
report only after both members have checked and grown the set and the
comparison has been re-run.

**Second use — suggesting an option for a written answer (M1, SRDS 5.6).** When
a student writes their own words instead of tapping an option, the same model
reads only that answer (nothing leaves our server) and gives p. The suggestion is

```
suggested option = 1 + min(4, floor(5 × p))
   p < 0.2 → 1 Never · < 0.4 → 2 Rarely · < 0.6 → 3 Sometimes · < 0.8 → 4 Often · ≥ 0.8 → 5 Very Often
```

The bands are **starting values** (they live in `app/scoring/constants.py`; a
change follows the scoring-change rule). The student always taps **Confirm** or
**Change**, and only the confirmed option is scored. We store the suggestion,
the confirmed option and whether it was changed, and report how often students
change it (§15 M1). Honest limit: the model was trained on "stress / not
stress", not on "how often" — it judges how stressed the answer sounds, which is
why it only suggests.

**Datasets:**

| Dataset | What it is | How we use it |
|---|---|---|
| **Dreaddit** (Turcan & McKeown, 2019) | Reddit posts from five categories; 3.5K segments from 3K posts labelled by people as stress / not stress | Main training data (English) |
| **MindEase own set** | 200–300 short sentences written by the team in **Urdu and Roman Urdu** (half stressed, half calm, about studies, exams, sleep, family, money), each labelled by both members; disagreements removed | Added to training (most of it) and kept for testing (a held-out part, never trained on) |

**Roman Urdu note:** Roman Urdu is Urdu written in English letters, which
multilingual models handle less well than Urdu script — our measurement
confirmed this (embedding models: 0.57–0.60 macro-F1 on Roman Urdu). That is
why our own Roman Urdu sentences are in the training data, and why results are
reported **per language**.

**Training workflow (`ml/` folder):**

```
ml/
  seed/urdu_roman_sentences.csv  our own labelled set (in git; draft until checked)
  data/            (NOT in git: Dreaddit, from download_data.py)
  cache/           (NOT in git: cached embeddings)
  download_data.py → Dreaddit from Hugging Face
  train_compare.py → trains all 5 candidates, picks the winner by §9.8,
                     writes models/metrics_v1.json (in git) and
                     backend/app/ml/models/stress_text_v1.joblib (NOT in git)
  MODEL_CARD.md    → data, results per language, decision, limits
```

1. Split Dreaddit train into train / validation **by post**; keep its own test
   file. Split our own set 70 / 30 **by group** (an Urdu sentence and its Roman
   Urdu translation stay on the same side).
2. Encode all texts once with the embedding model (cached) for the embedding
   candidates.
3. Train every candidate; tune its one setting on the Dreaddit validation split.
4. Test on Dreaddit test **and** our own test set, separately per language, with
   bootstrap 95% intervals. Every number goes to `metrics_v1.json` and from there
   to the report. Never report a number we did not measure.
5. The backend loads `stress_text_v1.joblib` at start-up (and the embedding
   model only if the winner uses one). Each journal entry stores
   `model_version`. If the file is missing, D is missing — never invented.

**Honesty rules for the report:** the model learned mostly from English Reddit
text plus our own small Urdu / Roman Urdu set; give per-language results; the
diary score is an **estimate** that the student can see explained word by word.

### 9.4 The language model adapter

The hosted language model is used **only for chatbot replies** (SRDS). Every
call goes through one adapter:

```python
class AIProvider(ABC):
    name: str
    async def chat(self, system: str, history: list[Msg], user_msg: str) -> ChatReply: ...
        # → {text: str, suggest_counselor: bool, safety_flag: bool}
```

Option suggestions for written answers and diary scores come from our trained
text model (§9.3); diary topics come from keyword lists. **Later options, not
used now:** `transliterate()` (Urdu ↔ Roman Urdu) and `moderate()` (AI check of
community posts) could be added to this adapter if the SRDS is changed.

- Replies requested as **JSON** and parsed with Pydantic; a reply with the
  wrong shape is rejected and the fallback is used.
- Timeout **10 seconds** (SRDS 4.1), one retry for network errors only.
- `.env`: `AI_PROVIDER`, `AI_API_KEY`, `AI_MODEL`. Model names change; never
  hard-code them.
- **Spike (Phase 0):** 30 made-up chat messages (10 English, 10 Urdu, 10
  Roman Urdu), including a few danger signals. Record reply quality, the chat
  `safety_flag`, speed, limits and whether the provider's terms allow sending
  student text. Pick one and record it.

**Prompt shapes** (all in `ai/prompts.py`):

```
CHAT (system prompt, short version)
System: You are MindEase's supportive assistant for university students.
        Reply in the student's language (English, Urdu or Roman Urdu).
        Never diagnose, never name an illness, never give medicine advice.
        Suggest talking to a counselor when it may help.
        safety_flag is true if the student may be in danger of harming
        themselves or others.
        Reply with JSON only: {"text": "...", "suggest_counselor": <bool>, "safety_flag": <bool>}
```

### 9.5 What AI and ML may and may not see (redaction)

| Call | Sent | Never sent |
|---|---|---|
| Whisper | the audio clip (on our own server, or a hosted endpoint) | anything else |
| ML text model | the corrected diary text, or one written answer (runs on our server, nothing leaves it) | — |
| Diary topics (keywords) | the diary text (on our server) | — |
| chat | system prompt, the session's last 10 messages, and **only with consent**: "latest level: High; top reasons: diary, academic workload and exams" | name, email, diary text, notes, other sessions |

Transliteration and AI post checks are not used, so no other text is sent out.
`redact()` removes email addresses, phone numbers and the student's own name
before text leaves our server. A unit test plants these and checks none reach
a prompt.

### 9.6 Checks on every AI answer

- JSON shape and ranges validated.
- Chat replies scanned for diagnosis words ("you have depression", "you are
  bipolar", "take medicine", drug names). If found, replaced with a safe
  general reply and logged without the text.
- Every AI output in the app carries the label **"AI-generated"**.
- Rate limits: 30 chat messages per student per hour, 10 diary analyses per
  student per day, 20 option suggestions per check-in.
- Fallbacks: option suggestion (ML model missing or slow) → "Please choose an
  option"; diary → "Please try
  again", text kept, and the check-in can finish without the diary; chat →
  "The assistant is busy, please try again in a minute."; Whisper down → "Please
  type your diary instead".

### 9.7 ML model C — a stress-level model on survey answers (tabular ML)

The supervisor wants ML in **finding stress**, not only in reading text. Model C
does that, in two stages, without breaking the SRDS rule that the level the
student sees comes from transparent rules:

**Stage 1 — learn from public student-stress datasets (for the 40–50% stage and
the ML chapter).**
- Train on **Student Stress Factors** (1,100 rows) and test on the **University
  Student Stress Dataset** (3,000 rows) where features can be matched (sleep,
  study load, anxiety, peer pressure, family support…).
- Models compared: Logistic Regression, Random Forest, and Gradient Boosting
  (XGBoost or LightGBM). 5-fold cross-validation; accuracy, macro-F1 and a
  confusion matrix for Low / Moderate / High.
- Explain the best model with **SHAP TreeExplainer**: which factors push
  students to High stress (a summary plot for the report).
- Output: a chapter showing that the factors MindEase asks about (workload,
  sleep, worry, support, money) are the ones ML finds important — evidence that
  our questionnaire areas and habits make sense.

**Stage 2 — learn from MindEase's own data (after the pilot).**
- Features per check-in: the 6 area scores, D, sleep / screen / steps
  sub-scores, which parts were skipped. Label: the student's own **self-rating
  slider** (0–10 → Low 0–3 / Moderate 4–6 / High 7–10).
- When at least **200 check-ins with a self-rating** exist (volunteers,
  consent), train Gradient Boosting, compare its agreement with the slider
  against the rule-based level, and explain it with SHAP.
- **If** it agrees with students clearly better than the rules (and the
  supervisor agrees), it can be shown as a second line on the result screen:
  "ML estimate: Moderate (based on students like you)". Until then the rules
  stay the only level shown, and Model C stays in the report.

**Notes:** the public datasets come from other countries and some may contain
generated rows — check each dataset's description and say so in the report;
never mix their students with ours; files go in `ml/data/` (not in git).

### 9.8 Why these models and not others (what we tell the examiners)

Every ML choice is made **by measuring**, not by guessing. Prompt 5 trains
several candidates on the same data and the same split, and the numbers in
`ml/models/metrics_v1.json` decide. This section is the reasoning we write in
the report and say in the viva.

**A. The diary text model — candidates compared**

| Candidate | What it is | Why we tried it | Expected weakness | Decision rule |
|---|---|---|---|---|
| 1. TF-IDF + Logistic Regression | Word / character counts → linear classifier | Classic, fast, exactly explainable | Does not understand meaning; Urdu ≠ English words, so poor transfer | **Baseline** — every other model must beat it. **Measured winner of v1** (own set 0.868) |
| 2. TF-IDF + Linear SVM | Same features, margin-based classifier | Often a little stronger than LR on text | Same language problem; no probabilities without extra calibration | Report only |
| 3. Multilingual embeddings + **Logistic Regression** | `paraphrase-multilingual-MiniLM-L12-v2` → LR | Understands meaning in 50+ languages; gives a real probability (we need 0–100); small and fast on CPU | Roman Urdu weaker → fixed with our own set | Expected choice — **lost in v1**: Roman Urdu 0.574, own set 0.697 |
| 4. Multilingual embeddings + Random Forest | Same embeddings → tree ensemble | Checks whether a non-linear model helps | Usually no gain on embeddings; bigger file; less stable probabilities | Report only |
| 5. Multilingual embeddings + small neural net (MLP) | Same embeddings → 1 hidden layer | Checks a slightly stronger learner | Needs more data; easier to overfit our small own set | Report only |
| 6. Fine-tuned transformer (XLM-RoBERTa / mBERT) | Whole model re-trained on our data | Highest possible accuracy | Needs a GPU, hours of training, a large file, slow on our server; overfits small data | **Not used** — too heavy for the benefit; mention as future work |
| 7. LLM API "rate this text" (zero-shot) | Ask the language model for a score | No training needed | Not our own model, costs money, sends student text out, results change between versions, cannot be measured fairly | **Not used for D** (the language model only writes chat replies) |

**How the winner is picked (written before seeing results):**
1. Main measure: **macro-F1 on our own Urdu + Roman Urdu test set** (that is
   who uses the app), then macro-F1 on the Dreaddit test set.
2. It must give a **probability** (we need D from 0 to 100) and answer in
   **under 1 second** on the server's CPU.
3. It must be **explainable with SHAP** at word level.
4. If two models are within 0.02 F1, choose the **simpler / faster** one.
5. Write the result table, the confusion matrices and the decision in
   `ml/MODEL_CARD.md` and in the report — including the models that lost.

**Why TF-IDF + Logistic Regression (the short viva answer, for v1):**
"We decided the rules before training: the main measure is macro-F1 on our own
Urdu and Roman Urdu test sentences, because those are our users. We trained five
candidates on the same split. The multilingual embedding models were a little
better on English Reddit text, but they failed on Roman Urdu — about 0.57 F1 —
because the embedding model knows Urdu script, not Urdu in English letters.
TF-IDF with character n-grams handled the Roman Urdu spellings and scored 0.87
on our own set. It gives a probability for the diary score, runs in about 2 ms,
and SHAP explains it exactly word by word. Our own test set is still small, so
we report the confidence interval and will re-run when it grows."
(Update this answer if a re-run picks a different winner.)

**B. Other AI / ML choices**

| Choice | Picked | Not picked, and why |
|---|---|---|
| Speech to text | **Whisper** (open source, Hugging Face) | Google / Azure speech APIs: paid, send audio outside, not our model. Android on-device speech: weak Urdu, different per phone |
| Explanation method | **SHAP** | LIME: random sampling gives different answers each run; our final score is linear so SHAP is **exact** and always adds up to the score. Feature-weights only: do not explain one student's single result |
| Final stress level | **Transparent weighted rules** (+ ML diary score as one input) | A pure ML classifier for the level: no labelled Pakistani student data yet, and the proposal/SRDS promise a level that can be explained point by point. Model C (§9.7) tests ML for the level once our own pilot data exists |
| Model C learner (later) | **Gradient Boosting** (with SHAP TreeExplainer) | Deep learning: far too little tabular data; Random Forest and LR are compared and reported |
| Language model (topics, chat, written-answer suggestion) | **API through one adapter** (provider chosen in the spike) | Our own chatbot model: impossible to train well in FYP time; local LLM: too slow on a normal server |

**C. What goes in `ml/MODEL_CARD.md`** (one page, kept up to date)
- Purpose, inputs, output (D = 100 × p), version
- Data: sources, sizes per language, how our own set was written and labelled
- Results table for all candidates, per language, and the winner
- Known limits (Reddit English bias, small Roman Urdu set, not a diagnosis)
- How to retrain and how to reproduce every number

---

## 10. The check-in pipeline

### 10.1 Steps and order

```
STUDENT (Flutter)                       BACKEND (FastAPI)
1. Start check-in  ───────────────────► create draft assessment for today
                                         (or reopen today's draft)
   ← pick 10 of 60 (§11.1), shuffled
2. For each of 10 questions (EN / UR / Roman switch on screen):
   option tapped   ───────────────────► save answer (confirmed)
   or written      ───────────────────► ML text model suggests 1–5 → return suggestion
   Confirm/Change  ───────────────────► save confirmed_option
3. Submit questionnaire ──────────────► all 10 confirmed? → raw, Q, area scores (+ optional slider)
4. Diary (optional):
   voice ─► upload audio ─────────────► Whisper → return text
   student corrects text
   Analyse ───────────────────────────► safety keywords → ML stress model (D)
                                         → keyword topics
                                         → safety_flag? return HELP first
5. Habits (optional): sleep typed; screen/steps auto/manual/skip ─► save behaviour_daily
6. View Result ───────────────────────► ONE TRANSACTION:
                                         load parts → combine → level → SHAP → reasons
                                         → save analysis_results → update baseline
                                         → recommendations → return everything
```

### 10.2 Rules

- **One check-in per day** (Asia/Karachi date). If today's result exists, the
  app shows it and says "You have already checked in today". The diary and
  habits can still be edited until midnight; editing them creates a new result
  version for today and the old one is kept as history (`scoring_version`
  and `created_at` tell them apart; graphs use the latest per day).
- Only the questionnaire is required. Diary and each habit can be skipped
  (FR3.3).
- Drafts: Flutter keeps unsent answers locally and retries when the network
  returns (SRDS 4.3.1). The backend accepts the same answer twice without
  creating duplicates (unique on `assessment_id, question_id`).
- The final save (step 6) is **all or nothing**: if any insert fails, nothing
  is saved and the app can retry safely.

### 10.3 Response time targets (SRDS 4.1)

| Step | Target | If slower |
|---|---|---|
| Normal screens | ≤ 3 s on 4G | show loading, never a blank screen |
| View Result (scoring + SHAP) | ≤ 5 s | pure Python, should be well under 1 s |
| Diary analysis (≤ 500 words) | ≤ 10 s | "Please try again", text kept |
| Chatbot reply | ≤ 10 s | "Assistant is busy", message kept |

These are **targets**. Measure them in Phase 5 and write the real numbers in
the report.

---

## 11. Stress scoring (question bank, diary, habits, weighted combine)

All rules live in `app/scoring/` as pure functions, and all numbers in
`app/scoring/constants.py`. Changing any number means a new `SCORING_VERSION`,
a line in `docs/DECISIONS.md`, and green tests.

### 11.1 Questionnaire score Q (Module 1) — the 60-question MindEase bank

**The questions.** For now MindEase uses the team's own **Student Stress
Detection Questionnaire** (60 items, Appendix A). Every item asks "How often
have you…" and is answered on a 5-point scale:

```
1 Never · 2 Rarely · 3 Sometimes · 4 Often · 5 Very Often
```

All 60 items are worded in the **stress direction** (a higher answer always
means more stress), so **no item is reversed**. The items are grouped into six
areas so that SHAP can say *which area* added the most:

| Area | Code | Items | Count |
|---|---|---|---|
| Academic workload and exams | A | Q1–Q10 | 10 |
| Mind, body and sleep | B | Q11–Q22 | 12 |
| Feelings and worries | C | Q23–Q30 | 8 |
| Coping and motivation | D | Q31–Q40 | 10 |
| People, money and life outside | E | Q41–Q49 | 9 |
| Overall impact and control | F | Q50–Q60 | 11 |

**Which questions a student sees — shuffled from all 60 every time.** Each
check-in shows **10 questions**. The other 50 stay in the back. Every time any
student starts a check-in, the backend picks again **from the full 60**:

```
pick_questions(student):
  previous = the 10 ids from this student's last check-in (empty if none)
  take 1 random question from each of the 6 areas                   → 6
  take 4 more random questions from all remaining items              → 10
  if more than 3 of the 10 are in previous → re-pick those extra ones
  shuffle the order of the 10
  save the chosen ids and order with the assessment (assessment_questions)
```

- Every student gets a different mix, and the same student gets a new mix each
  time — nobody can learn the questions by heart.
- Every check-in covers all six areas, so results are comparable from day to day.
- At most 3 questions repeat from the student's previous check-in.
- The same rule works for 60 items or more; adding questions later needs only
  new rows in `seed.sql`.

**Three languages on one screen.** The question opens in the student's
language with a small switch **EN | اردو | Roman**; tapping it shows the same
question in that language at once. **"Show all three"** shows the three
versions under each other. Urdu is right-to-left. The language shown is saved
with each answer. *(The English text comes from the questionnaire; the Urdu and
Roman Urdu versions are drafted by the team, checked by both members and a
third person, and approved by the supervisor before user testing.)*

**Scoring — the same way as PSS-10.** PSS-10 scores each item 0–4 and adds up
10 items (0–40). We do exactly the same with our 1–5 answers:

```
item_score = answer − 1                                  (1…5  →  0…4)
raw        = sum of the 10 item scores                   (0 … 40)
Q          = raw / 40 × 100                              (0 … 100)
area_score(c) = average item_score of the questions from area c × 25   (0 … 100)
```

Example: Ayesha's 10 answers give item scores that add up to 29 → Q = 72.5.
Her two "Academic workload and exams" items scored 3 and 4 → average 3.5 →
area score 87.5.

The levels stay the SRDS levels (Low < 35, Moderate 35 to < 67.5, High ≥ 67.5),
applied to the combined score S in §11.4. The area scores do not set the level;
SHAP uses them to explain it (§12).

**Optional "how do you feel" slider.** After the 10 questions the student can
move one slider: *"Overall, how stressed do you feel right now?"* (0–10). It is
**not** part of the score. It is saved as `self_rating` and used to (1) check
how well our score agrees with how students feel, and (2) train the ML model C
in §9.7.

**Time frame.** The paper questionnaire says "during the past 4 weeks". Because
MindEase repeats check-ins, the app's instruction says "**recently**". Agree
this wording with the supervisor.

**Validity — what the questionnaire itself says.** Its own scoring note says
the items are newly drafted for this project, that reliability and validity
must be established with the student sample and ethical/research approval
obtained before use, and that it must not be called a validated diagnostic
instrument until that is done. So the plan includes a **pilot** (§21.4):
- volunteers answer **all 60** once (consent form first);
- compute **Cronbach's alpha** for each area and overall (target ≥ 0.70),
  item–total correlations, and drop or rewrite items that do not fit;
- correlate Q with the `self_rating` slider;
- write all results honestly in the report.

### 11.2 Diary score D (Module 2)

- D = 100 × the stress probability from the **ML text model** (§9.3) on the
  corrected diary text. Topics and the safety flag come from §9.4 and §18.
- If the diary is skipped, D is **missing** (not 0).
- The diary score is an estimate; the student can see which words pushed it up
  (§12.5).

### 11.3 Habit score H (Module 3) — starting values

Each habit gives a sub-score from 0 (no stress signal) to 100:

```
sleep_score(h)  = 0                         if 7 ≤ h ≤ 9
                = min(100, (7 − h) × 25)    if h < 7        (5 h → 50, 3 h → 100)
                = min(100, (h − 9) × 20)    if h > 9        (11 h → 40)

screen_score(s) = 0                         if s ≤ 3
                = min(100, (s − 3) × 15)    if s > 3        (8 h → 75)

steps_score(n)  = 0                         if n ≥ 8000
                = (8000 − n) / 8000 × 100   if n < 8000     (3,000 → 62.5)

H = average of the habit sub-scores that are present (missing ones are left out)
H is missing if all three habits are skipped.
```

Input limits (validation): sleep 0–16 h, screen 0–20 h, steps 0–60,000.
Automatic screen time = yesterday's total from Android usage stats; automatic
steps = yesterday's total from Health Connect. The app shows the value and lets
the student correct it before saving.

### 11.4 Combined score S and level (Module 3) — weights are starting values

```
base weights:  wQ = 0.5   wD = 0.3   wH = 0.2

available = parts that are present (Q is always present)
w'_i = w_i / sum(w_j for j in available)        ← re-balancing (FR3.4)
S    = sum(w'_i × part_i)                        (0 … 100, rounded to 2 decimals)

level = Low       if S < 35
        Moderate  if 35 ≤ S < 67.5
        High      if S ≥ 67.5                    (FR3.5)
```

Re-balancing examples:

| Parts present | Weights used | Example |
|---|---|---|
| Q, D, H | 0.5 · 0.3 · 0.2 | Ayesha: 69.75 → High |
| Q, H (no diary) | 0.714 · — · 0.286 | Q 72.5, H 62.5 → 69.64 → High |
| Q, D (no habits) | 0.625 · 0.375 · — | Q 72.5, D 70 → 71.56 → High |
| Q only | 1.0 | Q 72.5 → 72.5 → High |

Why these starting weights: the questionnaire is the validated instrument and
is always present, so it gets the largest share; the diary is an AI estimate,
so it gets less; habits are only indirect signals, so they get the least.
**Agree the final weights with the supervisor.**

Edge tests that must pass: S = 34.99 → Low; 35.00 → Moderate; 67.49 →
Moderate; 67.50 → High; all weights used sum to 1.0.

---

## 12. Explainable AI with SHAP (Module 5)

SHAP is used in **two places**:
1. **Why is today's level Low, Moderate or High?** — how much each of the six
   questionnaire areas, the diary, and each habit pushed the score up or down (§12.1–12.4).
2. **Why did the diary get this score?** — which words in the diary pushed the
   ML model's stress estimate up or down (§12.5).

Both are shown in easy words. Bars and sentences, never formulas, on screen.

### 12.1 Why SHAP is exact for the final score

SHAP gives each input a share of "how far this result is from a reference
result", and the shares always add up exactly to that difference. For a
**weighted sum** like ours, each share has an exact formula — no sampling:

```
φ_part = w'_part × (value_part − reference_part)
sum of all φ = S − S_ref        where S_ref = Σ w'_part × reference_part
```

To give **specific** reasons, the questionnaire and the habits are split into
their pieces. Because Q is the average of the area scores weighted by how
many questions came from each area (n_c of 10), and H is the average of the
habit sub-scores (k of them present):

```
φ_area(c)   = w'_Q × (n_c / 10) × (area_score(c) − ref_c)       for each of the 6 areas
φ_diary     = w'_D × (D − ref_D)
φ_habit(j)  = w'_H × (1 / k)    × (habit_score(j) − ref_j)      for sleep, screen time, steps
```

The pieces still add up exactly to S − S_ref.

### 12.2 The reference (the "starting point")

- **Before the baseline is ready** (fewer than 5 results): every reference is
  **50**, the middle of the scale. The screen says "compared with the middle of
  the scale".
- **After the baseline is ready**: each reference is the student's own
  baseline mean for that piece. The screen says "compared with your usual".
- The reference used is saved with the result, so old explanations never
  change (FR5.4).

Worked example (Ayesha, first check-in, reference 50; her 10 questions came
from A ×2, B ×2, C ×2, D ×1, E ×1, F ×2):

```
piece                            weight used          value   ref   φ
academic workload and exams      0.5 × 2/10 = 0.10    87.5    50    +3.75
mind, body and sleep             0.5 × 2/10 = 0.10    75      50    +2.50
feelings and worries             0.5 × 2/10 = 0.10    75      50    +2.50
coping and motivation            0.5 × 1/10 = 0.05    75      50    +1.25
overall impact and control       0.5 × 2/10 = 0.10    62.5    50    +1.25
people, money and life outside   0.5 × 1/10 = 0.05    50      50    +0.00
diary                            0.3                  70      50    +6.00
screen time                      0.2 × 1/3            75      50    +1.67
steps                            0.2 × 1/3            62.5    50    +0.83
sleep hours                      0.2 × 1/3            50      50    +0.00
                                                             total = +19.75
S_ref = 50     S = 50 + 19.75 = 69.75 → High   ✔
```

### 12.3 From numbers to easy words (FR5.2, FR5.3)

1. Sort pieces by φ (largest positive first).
2. Bar chart: bars to the right push stress up (warm colour), bars to the left
   pull it down (cool colour), each with its number and label (colour is never
   the only signal).
3. One headline in plain words, for every level:
   - **High:** "Today's stress is High mainly because of what you wrote in your
     diary and your answers about academic workload and exams."
   - **Moderate:** "Today's stress is Moderate. Your answers about feelings and
     worries added the most, but your sleep helped keep it lower."
   - **Low:** "Today's stress is Low. Your answers about coping and your sleep
     helped the most."
4. For the top 3 positive pieces, a sentence and an action (fixed table, three
   languages), for example:

| Piece | Sentence (EN) | Action |
|---|---|---|
| academic workload and exams | "Your answers about studies, assignments and exams added the most." | "Break revision into 25-minute blocks in the Planner." |
| mind, body and sleep | "Tiredness, poor focus or poor sleep from studies added to it." | "Take a 10-minute break and drink some water." |
| feelings and worries | "Feeling frustrated or worried about results added to it." | "Try the 5-minute breathing exercise." |
| coping and motivation | "Putting tasks off or losing motivation added to it." | "Start with one small task for 10 minutes." |
| people, money and life outside | "Pressure from people, money or things outside university added to it." | "Talk to someone you trust, or try the community." |
| overall impact and control | "Feeling that stress is affecting your daily life added to it." | "Talking to a counselor can help — the first session after a High result is free." |
| diary | "What you wrote about {topics} added to the result." | "Writing three small wins can help." |
| sleep hours | "Your sleep ({h} h) was outside 7–9 hours." | "Aim for a regular bedtime tonight." |
| screen time | "Your screen time ({s} h) was high." | "Put the phone away 1 hour before sleep." |
| steps | "You walked less than usual ({n} steps)." | "A 10-minute walk may help." |

5. Pieces with negative φ get one positive line: "Your sleep helped keep your
   stress lower today."
6. Words used: "added to", "helped", "may". Never "caused by".

### 12.4 Cross-check with the SHAP library (tests only)

A test builds a `shap.LinearExplainer` for the same linear function with the
same weights and reference, and checks our φ values match to 4 decimal places
for 100 random inputs. This is our evidence in the viva that the explanation
really is SHAP.

### 12.5 Word-level SHAP for the diary score

- **Model A v1 (TF-IDF + Logistic Regression, the measured winner):**
  `shap.LinearExplainer` gives an exact value for every word / character
  n-gram; n-gram values are added back to the words they came from. It runs
  when the student taps **"Why this diary score?"**, with a 10-second limit.
  Show the top 5 words that pushed the estimate up and the top 3 that pulled it down.
- **If a later re-run picks an embedding model:** `shap.Explainer` with a text
  masker (Partition explainer) on the whole pipeline (text → probability),
  same limit and display.
- On screen: the diary text with the important words lightly highlighted, and
  one easy line: *"Words like 'exam', 'neend nahi' and 'tension' made the diary
  sound more stressed. 'Shukar' and 'acha din' made it sound calmer."*
- The highlighted words are computed on our server; the diary text never leaves
  it for this step.
- Counselors with consent see the same view; the admin never does.

---

## 13. Personal baseline, trends and exam comparison (Module 4)

### 13.1 Baseline

- Built from the student's **first 5 results on 5 different days** (starting
  value; FR4.1 "first few").
- Stores the mean and standard deviation of S, and the mean of each part.
- Until ready, Progress shows "Building your baseline: 3 of 5 check-ins".
- The baseline is **not** updated after it is ready, so "compared with your
  usual" stays stable. A student can reset it in Profile (for example after a
  long break); a reset starts a new 5-check-in baseline.

### 13.2 Trend (FR4.2)

```
recent = average S of results in the last 7 days (needs at least 2 results)
diff   = recent − baseline.mean_score
"going up"         if diff ≥ +5
"going down"       if diff ≤ −5
"about the same"   otherwise                   (±5 points: starting value)
```

### 13.3 Graphs and weekly summary (FR4.5)

- Weekly graph: one point per day (latest result that day), coloured band for
  Low/Moderate/High.
- Monthly graph: daily points for the last 30 days plus the baseline line.
- Weekly summary (Monday–Sunday, Asia/Karachi), built on request and cached:

```
check-ins done: 5 of 7
average score: 58.4 (Moderate) — 6.1 lower than last week
levels: Low 1 · Moderate 3 · High 1
most common diary topics: exams (3), sleep (2)
part that added most often: questionnaire
activity that helped most: "5-minute breathing" (average drop 2.5 points)
```

### 13.4 Exam comparison (FR4.3, FR4.4, FR4.6)

- The student adds exam periods (title, start date, end date); can edit and
  delete them.
- Windows: **before** = 7 days before the start · **during** = start to end ·
  **after** = 7 days after the end (starting values).
- A window needs at least 2 results to be compared; otherwise "Not enough
  check-ins around this exam to compare."
- Text: "During {title} your reported stress was on average {x} points higher
  than in the week before. This **may be linked** to exams." Never "exams caused
  your stress".

---
# PART 4 — PLATFORM AND MODULES

## 14. Security design (protecting the backend when the app is bypassed)

An examiner may ask: *if someone skips the app and calls the API directly, or
edits the app, how is student data protected?* Answer: **the backend never
trusts the app.** Every check happens on the server, on every request.

### 14.1 Layers, in the order a request meets them

```
1. HTTPS (TLS)                                    → nobody reads tokens or text in transit
2. Rate limit (slowapi) per IP and per user       → no brute force, no AI spamming
3. Authentication: valid Supabase JWT             → 401 if missing, expired or forged
4. Account status: active, not suspended/deleted  → 403
5. Role: student / counselor / admin for this route → 403 if wrong portal (FR0.3)
6. Verified counselor (counselor routes)          → 403 "waiting for verification"
7. Ownership / consent checked in the service     → 404 if not yours (do not reveal it exists)
8. Validation: Pydantic, extra="forbid", ranges   → 422 on bad input
9. Database RLS under the user's identity         → even a bug in our code cannot read another student's rows
10. Private schema "app" not exposed by Supabase  → the Data API cannot be used to skip the backend
11. Activity log                                  → sensitive actions recorded
```

Even if a developer forgets step 7 in one route, step 9 still blocks other
students' data. That is **defence in depth**.

### 14.2 Roles and what they can do

| Action | Student | Counselor (verified) | Admin |
|---|:-:|:-:|:-:|
| Check-ins, own results, progress, suggestions, planner, chatbot | ✓ | | |
| Book and pay for appointments | ✓ | | |
| Community: post, reply, react, report | ✓ | ✓ (reply with label, report) | |
| Set profile, fee, free slots; accept/decline; run sessions | | ✓ | |
| Private notes (own only) | | ✓ | |
| See a student's records (only with active consent, only from an appointment) | | ✓ | |
| Content library | read | read | add / edit / remove |
| Accounts: view, edit, suspend, delete; verify counselors | | | ✓ |
| Reported posts: restore / remove | | | ✓ |
| Appointment records (no notes, no diary) and totals | own | own | ✓ (all, counts and statuses only) |
| Read diaries, chats, notes, individual results | own only | with consent only | **never** |

### 14.3 The "no open doors" test

A test walks `app.routes` and calls each one without a token. Every route must
return 401 except the public list: `/health`, `/api/v1/payments/polar/webhook`
(protected by its signature instead) and `/api/v1/content/public` (if we keep a
public content preview). A new unprotected route fails CI.

Other tests:
- a student token on any `/counselor/*` or `/admin/*` route → 403;
- student A asking for student B's result by id → 404;
- an unverified counselor → 403 on every counselor route;
- a counselor with **no** consent asking for a student's records → "not shared";
- a counselor after consent is **withdrawn** → "not shared" on the next call;
- an admin token on any route that returns diary, chat, notes or one student's
  results → no such route exists (test lists admin routes and checks their
  response models contain none of those fields);
- direct SQL as `mindease_api` with student A's claims cannot select student
  B's rows from any table (`scripts/check_rls.py` and a pytest version).

### 14.4 Other protections (checklist)

- CORS allows only the admin web origin (the mobile app is not a browser).
  CORS does not stop direct API calls — the checks above do.
- `/docs` and `/openapi.json` are off when `APP_ENV=production`.
- The Supabase **service role key**, database passwords, AI key and Polar keys
  live only in the backend `.env`. The Flutter app contains only the Supabase
  URL and the publishable (anon) key, which are safe to ship.
- Audio files from voice check-ins are kept only until transcribed (max 1 hour)
  and are never stored in the database.
- Log lines never contain diary text, chat text, written answers, notes or
  tokens. Errors log the route, the user id and the error type only.
- Demo access buttons and demo accounts work only when `APP_ENV=demo`; the app
  refuses to start in production with demo mode on.
- Account deletion (admin): removes the Supabase Auth user (service role, from
  the backend), deletes the student's personal rows (cascade), keeps anonymous
  counts and the activity log row "account deleted".
- Dependencies checked monthly (`flutter pub outdated`, `pip list --outdated`).

---

## 15. Every module (all 12, plus accounts and consent)

Format for each module: **Owner** · **What it does** · **How** · **Tables** ·
**API** · **Screens** · **Done when**. FR numbers refer to the SRDS.

### FR0 — Accounts, Login and Privacy Consent — shared (Rehan: auth checks · Umayya: profile, consent)
- **What:** sign up, verify email, role-based login, profile, consent,
  "not a diagnosis" notice, log out (FR0.1–FR0.7).
- **How:** §8.
- **Tables:** `users`, `student_profiles`, `counselors`, `consents`, `activity_logs`.
- **API:** `POST /accounts/bootstrap`, `GET /accounts/me`, `PATCH /accounts/me`,
  `GET/PUT /accounts/me/consents`, `POST /accounts/me/notice-accepted`.
- **Screens:** intro (3), role selector + three sign-up forms, login, waiting
  for verification, profile, privacy and consent.
- **Done when:** a student, a counselor and an admin each land in the right
  portal on a real phone/browser; a student token is refused on counselor and
  admin routes; withdrawing consent hides records at once.

### Module 1 — Multilingual Stress Questionnaire and Scoring — Rehan
- **What:** stress questions in English, Urdu or Roman Urdu; option or own
  words; our trained text model suggests a score for written answers; student
  confirms; score saved
  (FR1.1–FR1.6).
- **How:** the 60-question bank in 6 areas (Appendix A); every check-in picks
  10 from all 60 (one per area + 4 more, at most 3 repeats from the previous
  check-in) and shuffles them (§11.1). Each question screen has the **EN | اردو | Roman**
  switch and **Show all three**. Written answer → trained text model (§9.3,
  "second use") → show the suggestion with **Confirm** / **Change** → save `confirmed_option`, the
  language shown, and whether the student changed it. Submit only when all 10
  are confirmed. Optional "how stressed do you feel" slider. Score: answer − 1,
  raw → Q (PSS-10 style), area scores.
- **Tables:** `question_bank` (60 rows), `answer_options` (1–5), `assessments`,
  `assessment_questions`, `assessment_answers`.
- **API:** `POST /checkins/today` (create or reopen draft; returns the 10 picked
  questions with all three texts), `PUT /checkins/{id}/answers/{qid}`,
  `POST /checkins/{id}/answers/{qid}/suggest`, `POST /checkins/{id}/submit`.
- **Screens:** one question per screen, progress bar "3 of 10", language switch,
  five large option buttons, "write in my own words" box, suggestion card,
  Back / Next.
- **Extra we measure:** how often students change the model's suggestion.
- **Done when:** two students (and one student on two days) get different
  shuffled sets from all 60 that still cover all six areas, with at most 3
  repeats (tests); all three languages show correctly (Urdu RTL); answers 1–5
  become item scores 0–4 and Q is right (tests); submit blocked with an
  unanswered question; adding or editing a question needs only `seed.sql`.

### Module 2 — Voice and Text Check-in (Daily Diary) — Rehan
- **What:** typed or spoken diary; speech to text; student corrects text;
  topics and diary score; danger check with help message; private by default
  (FR2.1–FR2.7).
- **How:** record (max 2 minutes) → `POST /diary/transcribe` → **Whisper**
  (§9.2) → text back (Urdu script / English) → student edits →
  `POST /diary` → `safety.check(text)` **first** (keywords) → **ML stress
  model** gives D (§9.3) → keyword topics → save with `model_version` and the
  top words from SHAP. Help message shown before anything else. No diary text
  goes to the language model API.
- **Tables:** `journal_entries`.
- **API:** `POST /diary/transcribe`, `POST /diary`, `GET /diary?from=&to=`,
  `GET /diary/{id}/why` (word-level SHAP), `DELETE /diary/{id}`.
- **Screens:** diary box with microphone, recording timer, editable transcript,
  topics chips, diary score with **Why this diary score?**, help sheet.
- **ML work (also Rehan):** `ml/` scripts, five candidates compared on one
  split, Model A chosen by measurement (v1: TF-IDF + Logistic Regression, see
  `ml/MODEL_CARD.md`), our own Urdu / Roman Urdu set, metrics per language.
- **Done when:** a voice note in each language becomes editable text (WER
  measured on our 20 clips); the ML model's metrics file exists and its numbers
  are in the report; a clearly dangerous made-up sentence shows the help message
  with no network at all (keyword check); the admin has no way to read entries.

### Module 3 — Habit Tracking and Stress Level Detection — Umayya
- **What:** sleep (typed), screen time and steps (Automatic / Manual / Skip),
  weighted combine with re-balancing, Low/Moderate/High, saved results
  (FR3.1–FR3.6).
- **How:** §11.3 and §11.4. Automatic values read on the phone (only with
  permission) and shown for correction before saving. Results saved in one
  transaction with everything needed to show them again.
- **Tables:** `behaviour_daily`, `analysis_results`.
- **API:** `PUT /habits/{date}`, `GET /habits?from=&to=`,
  `POST /checkins/{id}/result` (combine + explain + save; calls M5 service),
  `GET /results/{id}`, `GET /results?from=&to=`.
- **Screens:** habits form with three-way toggles, permission explainer, result
  level card (colour **and** word).
- **Done when:** every row in the re-balancing table (§11.4) and all threshold
  edge cases pass as tests; refusing every permission still allows a check-in.

### Module 4 — Personal Baseline and Trigger Analysis — Umayya
- **What:** baseline, trend, exam dates, exam comparison, weekly/monthly graphs,
  weekly summary, "possible link" wording (FR4.1–FR4.6).
- **How:** §13.
- **Tables:** `baselines`, `exam_periods` (reads `analysis_results`, `journal_entries` topics through services).
- **API:** `GET /progress?period=week|month`, `GET /progress/weekly-summary?week=`,
  `GET/POST/PUT/DELETE /exams`, `GET /progress/exams/{id}`, `POST /progress/baseline/reset`.
- **Screens:** Progress (week/month toggle, line chart, baseline status, trend
  sentence), weekly summary card, exam dates list and comparison.
- **Done when:** with seeded results for 30 days the baseline, trend, weekly
  summary and exam comparison show the numbers we calculated by hand; no
  sentence uses "caused".

### Module 5 — Explainable AI (XAI) and Insights — Rehan
- **What:** SHAP contribution per part, simple sentences, bar chart, linked
  actions, explanation saved with the result (FR5.1–FR5.4).
- **How:** §12.
- **Tables:** stored inside `analysis_results` (`shap_values`, `reference`, `reasons`).
- **API:** part of `POST /checkins/{id}/result` and `GET /results/{id}`.
- **Screens:** Result: level, factor chart, top reasons with actions,
  "compared with the middle of the scale / your usual", "not a diagnosis" line.
- **Done when:** φ values sum exactly to S − S_ref for every test case; they
  match the `shap` library within 0.0001; reopening an old result shows the
  same explanation.

### Module 6 — Recommendations and Content Library — Umayya
- **What:** suggestions by level and main reasons, My Collection (favourites and
  the student's own items), play again, before/after ratings, ranking by
  usefulness (FR6.1–FR6.4).
- **How:**
  ```
  candidates = active content_items where
               level in item.levels and language in (student language, "any")
  score(item) = 2 × (item tags ∩ top-2 positive SHAP pieces and diary topics)
              + personal_effect(item)        (average before−after for this student, if ≥ 2 ratings)
              + 0.5 × global_effect(item)    (average over all students, if ≥ 5 ratings)
              + 1 if the student marked it as a favourite
              − 3 if used by this student in the last 24 h
  return top 5, at least 2 different types
  ```
  Ratings 1–10 before and after; `effect = before − after`. A student's own
  ratings matter most (this is the "effectiveness tracking" the supervisor
  asked for).
- **My Collection** has three tabs:
  - **Favourites** — tap the heart on any item; it stays here so the student
    can **play it again** whenever they feel stressed.
  - **My own** — the student adds their own relaxing item (title, type, link,
    note). Private to that student, never suggested to others, never seen by
    the admin.
  - **Recently played** — the last 20 items played, with **Play again**.
- **Tables:** `content_items` (managed in M10), `recommendations`, `favourites`,
  `user_content`, `play_history`, `activity_ratings`.
- **API:** `GET /recommendations?result_id=`, `POST/DELETE /favourites/{content_id}`,
  `GET/POST/PUT/DELETE /my-content`, `POST /plays`, `GET /plays/recent`,
  `POST /activities/{content_id}/rating`, `GET /content?type=&lang=`.
- **Screens:** Suggestions (type icon, duration, "suggested because…"), player
  / link opener with heart button, before/after rating sheet, My Collection
  (Favourites · My own · Recently played).
- **Done when:** a High result with academic workload and exams as top reason
  suggests items tagged `exams`; after two good ratings an item moves up
  for that student; a favourite can be played again after app restart; an own
  item is invisible to other students and the admin.

### Module 7 — AI Chatbot and Conversational Support — Rehan
- **What:** text or voice chat in three languages; uses latest result only
  with consent; suggests a counselor for high stress or serious concerns;
  history saved; no diagnosis (FR7.1–FR7.5).
- **How:** new or existing session → user message (voice → transcribe first) →
  `safety.check` → if danger: help message **and** "Talk to a counselor"
  button, AI reply still general → build context (§9.5) → `chat()` → output
  check (§9.6) → save both messages → reply with `suggest_counselor` flag
  (true when level is High, the AI says so, or safety flag).
- **Tables:** `chat_sessions`, `chat_messages`.
- **API:** `POST /chat/sessions`, `GET /chat/sessions`, `GET /chat/sessions/{id}`,
  `POST /chat/sessions/{id}/messages`, `DELETE /chat/sessions/{id}`.
- **Screens:** session list, chat window with mic button, consent switch at the
  top, "AI-generated" label, Book Counselor button when suggested.
- **Done when:** with consent off, the prompt contains no result (test); with
  consent on, only level and top reasons; a reply containing a diagnosis phrase
  is replaced; history reloads after app restart.

### Module 8 — Adaptive Study and Recovery Planner — Umayya
- **What:** tasks with subject, time and deadline; short sessions with breaks;
  lighter when High; rest and calming activities; done / carry forward
  (FR8.1–FR8.5).
- **How (starting values):**

| Latest level | Study block | Break | Calming activity | Max study per day |
|---|---|---|---|---|
| Low | 50 min | 10 min | after every 3 blocks | 6 h |
| Moderate | 40 min | 10 min | after every 2 blocks | 5 h |
| High (light plan) | 25 min | 10 min | after every 2 blocks | 4 h |

  ```
  order tasks by deadline, then priority, then remaining time
  start at the student's chosen start time (default 9:00)
  fill blocks until the daily maximum; split long tasks across blocks/days
  calming activity = top recommended exercise (M6) or a 5-minute breathing default
  tasks due today that do not fit → warning "This task may not fit today"
  end of day (or next open): unfinished blocks → task.remaining_min, moved to tomorrow's plan
  ```
- **Tables:** `study_tasks`, `study_plans`, `plan_items`.
- **API:** `GET/POST/PUT/DELETE /planner/tasks`, `POST /planner/plans/today`,
  `GET /planner/plans/{date}`, `PATCH /planner/items/{id}` (done).
- **Screens:** task list and form, day timeline (study / break / calming in
  different colours and icons), "Light plan because your latest level is High"
  banner, tick to mark done.
- **Done when:** the same tasks make a normal plan at Low and a light plan at
  High (tests), and unfinished work appears tomorrow.

### Module 9 — Counselor Portal and Professional Support — Umayya
- **What:** verified counselor profiles and slots; student requests a slot;
  counselor manages profile and slots, accepts or declines; chat/voice/video
  sessions; records only with consent; private notes (FR9.1–FR9.7).
- **How:** §16 for the appointment flow. Sessions: chat inside the app
  (`session_messages`, polled every 3 s while open); voice/video via a meeting
  link created when the appointment is accepted (random room name, opened with
  the Jitsi SDK or the browser). Shared records come from other modules'
  service functions **after** `has_active_share` passes.
- **Tables:** `counselors`, `availability_slots`, `appointments`,
  `session_messages`, `counselor_notes`, `free_credits`.
- **API (student):** `GET /counselors`, `GET /counselors/{id}/slots`,
  `POST /appointments`, `GET /appointments`, `POST /appointments/{id}/cancel`.
  **API (counselor):** `GET/PUT /counselor/profile`, `GET/POST/DELETE /counselor/slots`,
  `GET /counselor/appointments`, `POST /counselor/appointments/{id}/accept|decline|complete`,
  `GET/POST /appointments/{id}/messages`, `GET/POST /counselor/appointments/{id}/notes`,
  `GET /counselor/students/{student_id}/records`.
- **Screens:** student: counselor list and profile, slot picker, session type,
  consent tick, my appointments. Counselor: profile and fee, availability
  calendar, requests (Accept / Decline), session screen (chat, Join call),
  notes box, shared records (results, graphs, habits, diary topics and text,
  chat history) or "Student has not shared records".
- **Done when:** the §3 story works with two real accounts on two devices; a
  second counselor cannot see Ayesha's records; notes are invisible to the
  student, other counselors and the admin.

### Module 10 — Admin Portal and Content Management — Umayya
- **What:** Flutter Web portal: content, accounts, counselor verification,
  reported posts, appointment records, activity totals; no routine access to
  private data (FR10.1–FR10.6).
- **How:** §17.
- **Tables:** reads through counts functions; writes `content_items`,
  `users.status`, `counselors.verified`, `post_reports`, `community_posts.status`.
- **API:** `GET /admin/dashboard`, `GET/POST/PUT/DELETE /admin/content`,
  `GET /admin/accounts?role=&q=`, `PATCH /admin/accounts/{id}`,
  `POST /admin/counselors/{id}/verify`, `POST /admin/accounts/{id}/suspend|delete`,
  `GET /admin/reports`, `POST /admin/reports/{id}/decide`,
  `GET /admin/appointments?from=&to=&status=`, `GET /admin/activity`.
- **Screens:** sidebar (Dashboard, Content, Accounts, Reported posts with a
  badge, Appointments, Activity log), dashboard cards and charts (SRDS 3.3.1),
  privacy banner, each management screen with search and filters.
- **Done when:** every admin screen works in Chrome; the response models of all
  admin routes contain no private fields (test); a suspended user is logged out
  on their next request.

### Module 11 — Community Support — Rehan
- **What:** posts and replies, anonymous option, supportive reaction, report →
  hidden under review, counselor label (FR11.1–FR11.5).
- **How:** before publishing: `safety.check` (the safety keyword list); a
  match → not published, the writer sees the help message and "Your post was
  not published". Everything else is published and kept safe by **user
  reports** (below) and admin review. AI checks of posts (`moderate()`) are a
  later option, not used now. Anonymous
  posts show "Anonymous student"; the author id is stored for safety but never
  returned to other users or shown in admin lists. One report → status
  `under_review` (hidden from the feed) until the admin decides. Max 5 reports
  per user per day (stops abuse). Replies by verified counselors get the
  **Counselor** label.
- **Tables:** `community_posts`, `post_replies`, `post_reactions`, `post_reports`.
- **API:** `GET /community/posts?page=`, `POST /community/posts`,
  `POST /community/posts/{id}/replies`, `PUT /community/posts/{id}/reaction`,
  `POST /community/posts/{id}/report`, `DELETE /community/posts/{id}` (own).
- **Screens:** feed, compose (anonymous switch, community rules line), post
  with replies, report sheet with reasons.
- **Done when:** a reported post disappears from every feed at once and comes
  back only if the admin restores it; anonymous authors are not visible in any
  API response.

### Module 12 — Payments and Appointment Billing (Polar) — Rehan
- **What:** one free eligible appointment after a High result; Polar test
  checkout for paid ones; confirmed only after verified payment; status and
  reference only; payment history (FR12.1–FR12.5).
- **How:** §16.3–§16.5.
- **Tables:** `payments`, `webhook_events`, `free_credits` (shared with M9).
- **API:** `POST /payments/checkout` (appointment id → checkout URL),
  `POST /payments/polar/webhook` (public, signature checked),
  `GET /payments` (student history), `GET /payments/{id}/status`.
- **Screens:** payment summary (counselor, time, fee, "Test mode — no real
  money"), opens Polar checkout, success / failed / expired screens, payment
  history.
- **Done when:** a sandbox payment moves the appointment to Requested only
  after the webhook; a forged webhook (bad signature) changes nothing; the
  same webhook sent twice is processed once; no card data exists anywhere in
  our database.

---

## 16. Appointments, sessions and payments

### 16.1 Appointment states

```
                    ┌────────────── expired (hold over 30 min, no payment)
                    │
student books ──► payment_pending ──(order.paid verified)──► requested
     │                                                           │
     └─(free credit available)──────────────────────────────────►┤
                                                                 ├──► declined (by counselor)
                                                                 ├──► expired (slot time passed, no answer)
                                                                 ├──► cancelled (by student, before accepted)
                                                                 ▼
                                                             accepted ──► completed
                                                                 └──► cancelled (by student ≥ 24 h before; by counselor any time)
```

| Status | Slot | Free credit | Payment |
|---|---|---|---|
| payment_pending | held | — | pending |
| requested | booked | used (if free) | paid (if paid) |
| declined / expired from requested / cancelled by counselor | free again | **restored** | refund (if paid) |
| cancelled by student before accepted | free again | restored | refund (if paid) |
| expired from payment_pending | free again | — | failed |
| completed | booked | used | paid |

### 16.2 The free appointment rule (FR12.1) — interpretation to confirm

```
eligible_for_free(student) =
      free_credits.used is false
  and the student has a High result in the last 14 days        (14 days: starting value)
```

- Each student has **one** free credit for the whole FYP period.
- If a free appointment is declined, cancelled by the counselor or expires
  unanswered, the credit is restored.
- **Open point:** the use case diagram shows Book Appointment «include» Pay for
  Appointment. With a free appointment, payment does not always happen. Agree
  with the supervisor whether the free rule stays (then change «include» back to
  «extend» with the condition "[appointment is not free]") or every appointment
  is paid (then remove FR12.1). Do not build both.

### 16.3 Paid booking with Polar (sandbox)

Setup (once, in the Polar sandbox dashboard): organisation, access token,
webhook endpoint pointing to `<public backend URL>/api/v1/payments/polar/webhook`
with event `order.paid` (and `checkout.updated` for status), webhook secret in
`.env`.

Counselor fee → Polar product: when a verified counselor saves a fee, the
backend creates (or updates) one Polar product for that counselor with a fixed
price and stores `polar_product_id`. (Alternative if Polar's price rules make
this awkward: a few fixed fee tiers as products. Decide in the Polar spike.)

```
1. POST /payments/checkout {appointment_id}
   - appointment is payment_pending, belongs to the student, hold not expired
   - create Polar checkout: product = counselor's product,
     metadata = {appointment_id, student_id}, success_url = mindease://payment/done?checkout_id={CHECKOUT_ID}
   - save payments row: pending, polar_checkout_id
   - return checkout URL → app opens it in the browser / in-app browser
2. Student pays on the Polar page with a sandbox test card.
3. Polar → POST /payments/polar/webhook  (order.paid)
4. Backend:
   a. verify the Standard Webhooks signature (webhook-id, webhook-timestamp,
      webhook-signature) with the secret; reject if wrong or older than 5 minutes
   b. if webhook-id already in webhook_events → return 200, do nothing (idempotent)
   c. find the payment by checkout id / metadata; check amount and currency match
   d. one transaction: payment → paid (order id, paid_at); appointment → requested;
      slot → booked; activity log "payment_paid"
   e. return 200 quickly
5. The app's payment screen polls GET /payments/{id}/status every 2 s (max 60 s)
   and shows success, or "Still waiting for confirmation" with a refresh button.
```

The app **never** marks anything paid by itself. The success URL only brings
the student back; the webhook decides (FR12.3).

### 16.4 Refunds

If a paid appointment is declined, cancelled by the counselor or expires
unanswered, the backend asks Polar (sandbox) for a refund and marks the
payment `refunded`. If the refund call fails, the payment becomes
`refund_needed` and appears in the admin Appointments screen with a flag.

### 16.5 Local development of webhooks

Polar cannot reach `localhost`. Run `cloudflared tunnel --url
http://localhost:8000` (or ngrok), put the public URL in the Polar sandbox
webhook settings, and keep a saved real webhook body in
`backend/tests/fixtures/polar/` for tests (signature computed in the test).

---

## 17. Admin portal and privacy-preserving insights

### 17.1 Dashboard (Flutter Web, SRDS Figure 9)

All numbers come from `app.admin_*` SQL functions that return aggregates only:

| Card / chart | Source |
|---|---|
| Students, counselors (total, verified, waiting) | `admin_counts()` |
| Students active this week | `admin_active_students(7)` — count of students with ≥ 1 check-in |
| Open reported posts | `admin_counts()` |
| Upcoming appointments | `admin_counts()` |
| Active students per day, last 7 days (line) | `admin_active_students_by_day(7)` |
| Stress levels Low / Moderate / High (donut) | `admin_level_totals(period)` — totals of latest result per student in the period |
| Appointments panel | latest 5: date, counselor name, status, type — **no student diary, notes or results** |
| Activity log panel (bar chart of recent sessions) | `admin_sessions_by_day(7)` |

Privacy rules for counts:
- No filter can narrow a count to one student (no filter by student, no
  department filter with fewer than **5** students — small groups show "fewer
  than 5").
- The privacy banner is always visible: "Only totals are shown. Diaries, chats
  and individual stress results stay private to each student."

### 17.2 Management screens

| Screen | Can do | Cannot see |
|---|---|---|
| Content | add / edit / deactivate items (type, title, language, levels, tags, URL, source) | — |
| Accounts | search, view name/email/role/status/joined date, edit details, suspend, delete; verify counselors | results, diaries, chats, notes |
| Reported posts | read the reported post and report reasons; restore or remove | the anonymous author's identity |
| Appointments | list with date, counselor, student name, type, status, payment status, refund flags | notes, session messages, shared records |
| Activity log | events with time, role, action, target type | private content (never stored there) |

### 17.3 Creating the first admin

`scripts/create_admin.py <email>` (run on the server with the service role key)
creates the Supabase user and the `users` row with role `admin`. There is no
way to become admin from the app outside demo mode.

---

## 18. Safety: danger signals and the help message

### 18.1 Where checks run

| Place | Check |
|---|---|
| Diary entry (M2) | keywords |
| Chat message (M7) | keywords + AI `safety_flag` in the chat reply |
| Community post/reply (M11) | keywords before publishing + user reports → admin review |
| Written questionnaire answers (M1) | keywords |

### 18.2 Keyword lists

`ai/safety.py` holds three lists (English, Urdu script, Roman Urdu) of phrases
that may signal danger to self or others. The lists are reviewed by both
members and the supervisor, kept in the repo, and tested with made-up
sentences. Matching is case-insensitive and also checks common Roman Urdu
spelling variants. **The keyword path works even when the AI is down.**

### 18.3 The help message

Shown as a full sheet that the student must close by hand:

```
You matter, and you do not have to face this alone.
• Talk to someone you trust right now — a friend or family member.
• Talk to a counselor: [Book a counselor] (first appointment free after a High result)
• Call a helpline: <helpline name and number>   ← stored in settings, editable by admin
• If you are in immediate danger, call emergency services.
MindEase is not an emergency service.
```

- Helpline names and numbers are **checked by both members before the demo**
  and kept in a settings table so they can be corrected without a new app build.
- A safety event is logged as `safety_help_shown` with the module name only —
  never the text.
- Safety events do **not** notify the admin or a counselor automatically (the
  proposal does not include that, and it would break privacy). This is written
  in the report as a limitation and future work.

---

## 19. API conventions

- Base path `/api/v1`. JSON in and out, `snake_case`.
- Lists: `?page=1&page_size=20` (max 100) → `{ "items": [...], "total": 57, "page": 1, "page_size": 20 }`.
- Dates: `YYYY-MM-DD` for days, ISO 8601 with time zone for times.
- Errors always look the same:

```json
{ "error": { "code": "not_shared", "message": "Student has not shared records." } }
```

- Status codes: 200/201 success, 400 bad request, 401 not logged in, 403 wrong
  role / suspended / not verified, 404 not found (also for "not yours"),
  409 conflict (slot taken, already checked in today), 422 validation,
  429 rate limited, 503 AI service busy.
- Error messages are translated in the app from the `code`; the backend
  message is English.
- Every write that changes something important writes an activity log row
  (§7.4).

Main route groups:

```
/health
/api/v1/accounts      bootstrap, me, me/consents, me/notice-accepted
/api/v1/questionnaire
/api/v1/checkins      today, {id}/answers/{qid}, {id}/answers/{qid}/suggest, {id}/submit, {id}/result
/api/v1/diary         transcribe, (list/create/delete)
/api/v1/habits
/api/v1/results
/api/v1/progress      weekly-summary, exams/{id}, baseline/reset
/api/v1/exams
/api/v1/recommendations  /favourites  /activities/{id}/rating  /content
/api/v1/chat/sessions
/api/v1/planner       tasks, plans, items
/api/v1/counselors    /appointments   (student side)
/api/v1/counselor     profile, slots, appointments, students/{id}/records   (counselor side)
/api/v1/community
/api/v1/payments      checkout, polar/webhook, {id}/status
/api/v1/admin         dashboard, content, accounts, counselors/{id}/verify, reports, appointments, activity
```

---

## 20. Frontend design

### 20.1 Two entry points, one code base

```
lib/main_mobile.dart  → Student and Counselor portals (Android). Admin login is refused here.
lib/main_admin.dart   → Admin portal (web). Student/counselor login is refused here.
```

Both share `lib/core` (API client, auth, theme, widgets, localisation).

### 20.2 Student navigation (bottom bar)

```
Home · Check-in · Progress · Support · Profile
Support → Suggestions · My Collection · Planner · Chatbot · Community · Counselors · Payments
```

Home: Start Check-in button, latest level card, quick links (SRDS 3.3.1).

### 20.3 Counselor navigation

```
Requests · Appointments · Availability · Community · Profile
```

### 20.4 UI rules

- Keep the existing MindEase look: green and cream theme, rounded cards, the
  logo, intro screens, role colours on the role selector (green Student,
  purple Counselor, red Admin), full-width dark green main button (SRDS 3.3.2).
- Languages: `app_en.arb`, `app_ur.arb` (Urdu script, right-to-left),
  `app_ur_Latn.arb` (Roman Urdu, left-to-right). Check in Phase 0 that Roman
  Urdu really shows left-to-right; if Flutter picks right-to-left for `ur`, wrap
  those screens in `Directionality(textDirection: TextDirection.ltr)`.
- Low / Moderate / High always show **colour and word** (and an icon).
- Every screen has a loading state, an empty state that says what to do next,
  and an error state that shows the backend's message — never a blank screen.
- Save, Cancel, Back and Submit are always in the same place.
- Errors appear in red next to the field.
- Result, diary and chat screens show the "not a medical diagnosis" line.
- Large tap targets (at least 48 px), labels on every input, screen-reader
  labels on icon buttons, text scales with the phone's font size.
- Dates and times in the phone's local time, with relative time where helpful
  ("2 hours ago").
- Demo access buttons only in demo builds.

---

# PART 5 — DELIVERY

## 21. Testing strategy

### 21.1 Backend (pytest)

| Kind | What | Examples |
|---|---|---|
| Unit — question bank | Picking | 10 per check-in from all 60, one per area, at most 3 repeats from the previous check-in, different sets for different students, order shuffled |
| Unit — questionnaire scoring | PSS-10 style | answer 1→0 … 5→4; all 1s → Q 0; all 5s → Q 100; Ayesha example → 72.5; area scores |
| ML — model C | Metrics | cross-validation scores, confusion matrix, SHAP summary plot saved in `ml/models/`; numbers in the report come only from these files |
| ML — text model | Metrics | `evaluate.py` produces accuracy / precision / recall / F1 per language; CI checks the saved model loads and predicts 0–1 |
| Speech | WER | our 20 clips transcribed; WER per language written in DECISIONS.md |
| Unit — scoring | Pure functions | raw→Q; habit sub-scores at every boundary; re-balancing table §11.4; thresholds 34.99/35/67.49/67.5; weights sum to 1 |
| Unit — SHAP | Exactness | φ (areas + diary + habits) sum = S − S_ref for 100 random inputs; match `shap` within 1e-4; reference 50 vs baseline; word SHAP for model A sums to the model's logit difference (exact for v1, TF-IDF + LR) |
| Unit — baseline and trend | Rules | not ready below 5 days; ±5 boundaries; exam windows with too few results |
| Unit — planner | Rules | Low vs High plan from same tasks; daily max; carry-over |
| Unit — recommendations | Ranking | tag match; personal effect beats global; 24 h repeat penalty |
| Unit — safety | Keyword lists | made-up danger sentences in 3 languages flagged; ordinary sentences not flagged |
| Unit — AI adapter | Parsing | invalid JSON rejected; option 5 rejected; unknown topic rejected; timeout → fallback |
| Unit — redaction | Privacy | planted email, phone, own name never reach the prompt; no result in chat prompt without consent |
| API | Access rules | no-open-doors test; role matrix §14.2; 404 for other students' ids; consent on/off/withdrawn |
| Integration — RLS | Real Postgres as `mindease_api` | student A cannot read B; counselor without consent cannot read; admin role cannot select diaries |
| Integration — payments | Webhook | valid signature → paid; bad signature → 401 and no change; duplicate → once; amount mismatch → not paid |
| Integration — check-in | Whole flow | answers → submit → diary (fake AI) → habits → result saved in one transaction; failure in the middle saves nothing |

Tests never call the real AI or Polar. A `FakeAIProvider` returns fixed JSON;
Polar calls use saved fixtures.

### 21.2 Flutter

- `flutter analyze` and `flutter test` in CI.
- Widget tests for: question screen (option and written paths), result screen
  (colour + word + chart), consent switches, planner timeline.
- Golden tests (optional) for the result screen in all three languages.

### 21.3 End-to-end (manual, required)

Before any feature is called done:
1. Run it on a real Android phone (or emulator) against the real Supabase
   project; admin features in Chrome.
2. A **human** clicks through: empty state, loading, real data, error (switch
   off Wi-Fi), and each language.
3. Write one line in `CLAUDE.md` status: what was run and what was seen.

### 21.4 User testing (volunteers)

- Only volunteers who have read and signed a short consent form (what is
  collected, that it is not a diagnosis, that they can stop any time).
- Test accounts with made-up names. No real diary text in the report.
- Collect: time to finish a check-in (target about 5 minutes, SRDS 4.3.2), how
  often the model's option suggestions were changed, a short usability questionnaire (for
  example SUS), and comments.

### 21.5 CI (GitHub Actions)

On every pull request: ruff, pytest (with a Postgres service, migrations
applied, tests connected as `mindease_api`), flutter analyze, flutter test,
`flutter build web -t lib/main_admin.dart`. `main` must stay green.

---

## 22. Deployment

### 22.1 Environments

| | Development | Demo / evaluation |
|---|---|---|
| Supabase | one dev project (or `supabase start` locally) | a separate project with demo seed data |
| Backend | `uvicorn --reload` on the laptop | one small server (hosting TBC: a cloud app host or a VPS) behind HTTPS |
| Mobile app | `flutter run` on emulator/phone | release APK installed on demo phones |
| Admin portal | `flutter run -d chrome` | `flutter build web` hosted on any static host |
| Polar | sandbox + tunnel | sandbox + the public backend URL |
| `APP_ENV` | development | demo |

### 22.2 Steps

1. Create the Supabase project; set exposed schemas to `public` only; run
   migrations; create roles `mindease_api` and `mindease_system` with
   passwords; run `seed.sql`.
2. Create the first admin with `scripts/create_admin.py`.
3. Deploy the backend with `.env` (Supabase URL, DB URL for `mindease_api`,
   service role key, AI key, Polar token and webhook secret, `APP_ENV`).
4. Point the Polar sandbox webhook to the backend URL.
5. Build the APK with the backend URL and Supabase publishable key; build and
   host the admin web.
6. Deploy **early** (end of Phase 1) and redeploy every week, so deployment is
   never a last-week surprise.
7. Before a demo: open the Supabase project (free projects can be paused when
   inactive — check the current plan rules), run one full check-in, one booking
   and one payment.

### 22.3 Backups

Weekly database export (`supabase db dump`) kept outside the repo. Test a
restore once on a scratch project.

---

## 23. Build plan: how to start, the work workflow, and the phases

### 23.1 What "40–50% done" means for MindEase

For the first evaluation we show a **working check-in from start to end**, plus
the first screens of every module. Counted per module:

| Module | Owner | What must work for the 40–50% stage | Weight |
|---|---|---|---|
| FR0 Accounts and consent | both | sign up, login, three portals, consent switches | — (base) |
| M1 Questionnaire | Rehan | the 60-question bank, 10 shuffled from all 60 each time, EN / UR / Roman switch, answers 1–5, written answer + ML suggestion, PSS-10-style Q score | full |
| M2 Diary | Rehan | typed diary, ML model A score (chosen by measurement; v1 TF-IDF + LR), safety help; voice with Whisper if the spike is done | most |
| M3 Habits and level | Umayya | habits form (manual), combine with re-balancing, level saved | full |
| M4 Baseline and trends | Umayya | weekly graph, baseline counter | half |
| M5 SHAP | Rehan | part-level SHAP chart + easy sentences on the result screen | full |
| M6 Recommendations | Umayya | suggestions by level, favourites, play again | half |
| M7 Chatbot | Rehan | text chat with safety check | half |
| M8 Planner | Umayya | tasks + normal / light plan | half (already started) |
| M9 Counselor | Umayya | counselor list and profiles | start |
| M10 Admin | Umayya | dashboard counts, content library add/edit | half (already started) |
| M11 Community | Rehan | feed, post, reply, anonymous | start |
| M12 Payments | Rehan | Polar sandbox checkout in a test screen | start |

### 23.2 The work workflow (how ONE feature goes from idea to done)

Every feature, by either member, follows the same 10 steps:

```
 1. CARD      Pick a card on the GitHub board (module + FR numbers in the title).
 2. READ      Read the module spec in §15 and the FRs in the SRDS. Write the
              "done when" line on the card.
 3. BRANCH    git checkout -b rehan/m1-question-bank   (or umayya/…)
 4. DATABASE  If a table changes: supabase migration new <name> → SQL → RLS
              policy in the same file → supabase db push (dev project).
 5. LOGIC     Write the pure function / service first (app/scoring, service.py)
              with its unit tests. Run pytest until green.
 6. API       Add the route in router.py (thin), schemas with extra="forbid",
              role dependency at router level. Try it in /docs.
 7. SCREEN    Flutter: data/ (API call), state/ (Riverpod provider), ui/
              (screen). Loading, empty and error states. All three languages.
 8. RUN       Run on the phone/emulator (admin in Chrome) against the dev
              Supabase. Click through: empty, real data, error (Wi-Fi off),
              each language.
 9. PR        Open a pull request. The other member reviews, writes one
              sentence on what it does, runs it once, then merges.
10. STATUS    Add one line to CLAUDE.md §8: what was run and what was seen.
              Move the card to Done.
```

**Daily rhythm (15 minutes, every day):** what I finished, what I do today,
what blocks me. **Seam rule:** when a feature needs the other person's module
(e.g. M3 needs Q from M1), agree the function name and return shape **first**
and use a stub until the real one is merged.

### 23.3 Fast start — the first 14 days to 40–50%

Umayya has already started **M3, M8 and M10**. Day 1 begins by moving that work
into the new structure (§6.1), not by starting again.

| Days | Rehan | Umayya |
|---|---|---|
| **1** | Repo skeleton, `.env.example`, FastAPI `/health`, CI (ruff + pytest) | Supabase project, schema `app`, roles; move existing M3/M8/M10 work and the current UI into `app/lib/features` and `core/theme` |
| **2** | JWT check (JWKS), `current_user`, `require_role`, no-open-doors test | Migrations: `users`, `student_profiles`, `counselors`, `consents`; RLS on all; `/accounts/bootstrap` + `/accounts/me` together with Rehan |
| **3** | `question_bank` migration + `seed.sql` with the 60 items (English now; Urdu and Roman Urdu drafted in parallel), `pick_questions()` + tests | Flutter: real Supabase login, role routing to three portals, two entry points |
| **4** | M1 API: today's check-in, answers, submit, Q score + tests (answer − 1, raw → Q, area scores) | M3: `behaviour_daily`, habit scores + tests, habits form (manual) |
| **5** | M1 screens: one question per screen, EN / UR / Roman switch, "show all three", options | M3: `combine.py` + re-balancing + thresholds tests; `/checkins/{id}/result` saving in one transaction (Q from Rehan's service) |
| **6** | Chatbot AI spike (§9.4) on 30 samples; ML option suggestion for written answers + Confirm / Change screen | Result screen shell: level card (colour + word + icon) |
| **7** | **Pair day:** full check-in (questions → habits → result) on a phone. Fix what breaks. **First deploy.** | ← same |
| **8** | ML: download Dreaddit, write our own Urdu / Roman Urdu set, train model A (diary) + baseline; metrics files | M10: admin dashboard count functions (`app.admin_counts()`…) + dashboard screen with real numbers |
| **9** | M2: typed diary API + ML score + safety keywords + help sheet | M10: content library add / edit / deactivate; seed 20 demo items |
| **10** | M5: SHAP per piece + easy sentences + bar chart on the result screen | M6: suggestions by level and top reasons, favourites, play again, "add my own" |
| **11** | Whisper spike (20 clips); voice diary if it passes | M8: tasks + normal / light plan (finish what was started) |
| **12** | M7: chat sessions, text chat, safety check, consent switch | M4: weekly graph + "baseline 3 of 5" counter; M9: counselor list and profiles |
| **13** | M11: feed, post, reply, anonymous; M12: Polar sandbox test checkout screen | M10: accounts list + counselor verify |
| **14** | **Pair day:** demo seed, full run in all three languages, swap test (each explains the other's modules), fix list | ← same |

**Exit of day 14:** a student finishes a check-in in any language and sees
level + SHAP reasons + suggestions; diary by text (voice if the spike passed);
weekly graph; planner; chat; admin sees counts and manages content. Both can
explain every module.

### 23.4 Phases after the fast start

| Phase | Weeks | Rehan | Umayya | Exit |
|---|---|---|---|---|
| **3 — Support features** | 3–5 | M2 voice (Whisper) final, word-level SHAP; M7 voice chat, consent context; M5 "compared with your usual"; ML model B experiment | M4 exams, exam comparison, weekly summary, monthly graph; M6 before/after ratings + effectiveness ranking, My Collection own items; M8 carry-over, calming activities | Chat, planner, progress and suggestions complete on a phone |
| **4 — Counselors, payments, community, admin** | 6–8 | M12 checkout, webhook, idempotency, refunds, history; M11 reactions, reports, moderation check, counselor label | M9 slots, booking, free-credit rule, accept / decline, sessions, notes, shared records with consent; M10 reported posts, appointments, activity log, accounts suspend / delete | The full story in §3 works on two phones + admin web |
| **5 — ML experiment, hardening, evaluation** | 9–10 | Model C stage 2 on pilot data; final metrics per language | RLS script, privacy checks, response-time measurements | Volunteer testing, demo seed, backup video, final report, swap test |

**Pair work on the seams:** check-in pipeline (M1/M2 → M3 → M5), booking ↔
payment (M9 ↔ M12), counselor label (M9 ↔ M11), reported posts (M11 ↔ M10),
admin counts (M10 ↔ every module).

If time runs short, cut in this order (last first): model C stage 1 on public
datasets, voice/video sessions (keep chat sessions), refunds
(manual flag), automatic screen time (keep manual), monthly graph. **Never
cut:** the safety help message, login and role checks, consent, admin privacy,
scoring + SHAP, the question bank in three languages, payment verification by
webhook.

---

## 24. Teamwork process

1. **Shared board:** GitHub Projects with one card per module and per task,
   owner on each card.
2. **Branches and pull requests:** `rehan/<feature>`, `umayya/<feature>`.
   Every pull request is reviewed by the other member. The reviewer writes at
   least one sentence on what the change does — if they cannot, the author
   explains it before merge.
3. **Weekly walkthrough (1 hour):** each person demos their week and explains
   one piece of the other person's code. Decisions go into `docs/DECISIONS.md`.
4. **Pair sessions on the seams:** check-in pipeline (M1/M2 → M3 → M5), booking
   ↔ payment (M9 ↔ M12, Umayya ↔ Rehan), counselor label (M9 ↔ M11),
   reported posts (M11 ↔ M10, Rehan ↔ Umayya), admin counts (M10 ↔ all).
5. **Swap test before every evaluation:** Rehan presents Umayya's modules and
   Umayya presents Rehan's, without notes, using §3 as the backbone.
6. **Both can run everything:** each member can start the backend, run the app
   on a phone, run tests, apply migrations and deploy. Write any setup gotcha
   into `CLAUDE.md`.
7. **Commit history shows both:** each person commits their own work under
   their own GitHub account.

---

## 25. Decisions already made and mistakes to avoid

### 25.1 Already decided (in the proposal, SRDS or supervisor reviews)

| Decision | Where it came from |
|---|---|
| 12 modules, 6 each: Rehan M1, M2, M5, M7, M11, M12 · Umayya M3, M4, M6, M8, M9, M10 (M10 and M11 swapped from the proposal on 28 Nov 2026 — tell the supervisor) | Proposal + team decision |
| Team's 60-question Student Stress Detection Questionnaire, 10 shuffled from all 60 per check-in, PSS-10-style scoring, three languages on screen | Team decision (30 Nov 2026) |
| Whisper for speech to text; own ML text model (Dreaddit + own set) for the diary score | Supervisor advice + team decision |
| Three portals: Student and Counselor (Android), Admin (Flutter Web) | Supervisor, SRDS |
| Level from a weighted average of questionnaire, diary and habits (rules); ML gives the diary score | Final proposal, SRDS FR3.4 (SRDS 5.6 to be updated) |
| Levels: Low < 35, Moderate 35 to < 67.5, High ≥ 67.5 | SRDS FR3.5 |
| SHAP for explanations | Proposal M5, SRDS FR5.1 |
| Sleep always typed; screen time and steps Automatic / Manual / Skip | Supervisor review, SRDS FR3.1–3.2 |
| Admin sees counts only | SRDS FR10.6 |
| Polar test mode only; card numbers never stored | Proposal M12, SRDS FR12.4 |
| Not a diagnosis notice on result, diary and chat screens | SRDS 3.3.2, 4.2 |
| Keep the existing MindEase UI theme and screens | Team decision |
| Use case diagram: Book Counselor Appointment «extend» View Stress Result [stress is High], «include» Pay for Appointment | Supervisor review (see the open point in §16.2) |

### 25.2 Mistakes to avoid

| Mistake | Rule |
|---|---|
| Letting the AI or the ML model decide the stress level | Level only from `app/scoring/` (CLAUDE.md rule 5) |
| Reporting model accuracy only on English Dreaddit | Report per language on our own test set too |
| Committing datasets or model files to git | `ml/data/` is in `.gitignore`; only a README on how to get them |
| Showing the same 10 questions every day | `pick_questions()` with the recent-history rule; tested |
| Calling Supabase tables directly from Flutter "because it is quicker" | Login only from Flutter; data through FastAPI; schema `app` not exposed |
| Testing RLS while connected as `postgres` or with the service role | Tests connect as `mindease_api` with `SET LOCAL ROLE authenticated` |
| Treating a skipped habit as 0 | Missing ≠ 0; re-balance weights |
| Recomputing old results with new weights | Save weights, reference and SHAP with each result; never overwrite |
| Writing "your stress is caused by exams" | "may be linked"; tests check wording keys |
| Showing only colour for levels | Colour + word + icon |
| Confirming a payment from the success URL | Only the verified webhook confirms |
| Logging diary or chat text while debugging | Log ids and error types only |
| Putting AI or Polar keys in the Flutter app | Keys only in the backend `.env` |
| Leaving demo admin sign-up in a real build | Demo features only when `APP_ENV=demo` |
| Building every screen before the check-in works end to end | Phase order in §23 |

---

## 26. Risks and how we handle them

| Risk | Impact | What we do |
|---|---|---|
| AI is weak on Urdu / Roman Urdu or speech | Wrong suggestions, poor transcripts | Language-model spike with 30 samples, Whisper spike with 20 clips; student always confirms; text can be corrected; diary is optional |
| AI provider limits, cost or downtime | Chat and diary stop | Adapter; fallbacks; check-in still works without diary; safety keywords work without AI |
| Danger signal missed | Harm to a student | Keywords **and** AI; help message always visible from the result and chat screens; report states the tool is not an emergency service |
| Weights or thresholds questioned by examiners | Weak defence | Written reasons (§11.4), all numbers in one file, SHAP shows exactly how each point was made |
| Newly drafted questionnaire, not yet validated | Validity questioned | Pilot with all 60 items, Cronbach's alpha per area, item–total correlations, compare with the self-rating slider; state it honestly; ethics approval first |
| ML model trained mostly on English Reddit text | Weak on Urdu / Roman Urdu | Multilingual embeddings, own Urdu / Roman Urdu set in training, per-language metrics, baseline fallback |
| Whisper too slow on the server | Voice diary slow | Smaller model, faster-whisper, or hosted endpoint; typing always works |
| Phone permissions refused or plugins fail on some phones | No automatic habits | Manual entry and Skip always available |
| Polar sandbox changes or webhook not reaching localhost | Payments not testable | Tunnel; saved fixtures; Polar spike early |
| Jitsi room rules change | Video sessions fail | Chat sessions always work; video is on the cut list |
| Supabase free project paused before demo | Demo breaks | Open it the day before; demo seed; recorded backup video |
| 12 modules for two people | Unfinished modules | Phase order; cut list; honest FULL / WORKING / BASIC table |
| One member cannot explain the other's modules | Evaluation concern | Weekly walkthrough, cross-review, swap test |
| Real student data in testing | Privacy problem | Volunteers with written consent; made-up names; no real text in the report |

---

## 27. Glossary

| Term | Meaning |
|---|---|
| PSS-10 | Perceived Stress Scale: 10 items scored 0–4 and added (0–40). MindEase uses the same scoring method on its own items |
| Question bank | The 60 questions in six areas; 10 are picked and shuffled from all 60 at every check-in |
| Cronbach's alpha | A number (0–1) showing whether items in a group measure the same thing; 0.70 or more is usually acceptable |
| Self-rating | The optional 0–10 "how stressed do you feel" slider; used to check the score and to train ML model C |
| Whisper | Open-source speech recognition model used for Urdu/English voice notes |
| WER | Word error rate: how many words the speech model got wrong, in percent |
| Dreaddit | Public Reddit dataset labelled stress / not stress, our main ML training data |
| Sentence embedding | A list of numbers that stands for the meaning of a sentence; similar meanings get similar numbers, across languages |
| Logistic Regression | A simple classifier that turns numbers into a probability (here: stress or not) |
| TF-IDF + Logistic Regression | Word-count based baseline text classifier, used for comparison |
| Check-in | One day's questionnaire, plus optional diary and habits, giving one result |
| Q, D, H | Questionnaire, diary and habit scores, each 0–100 |
| S | Combined stress score 0–100 |
| Re-balancing | Dividing the weights of the parts that exist by their sum, so they add up to 1 |
| SHAP | SHapley Additive exPlanations: each part's share of how far S is from the reference; the shares add up exactly |
| Reference (base value) | The starting point for SHAP: 50, or the student's baseline after 5 check-ins |
| Baseline | The student's usual level, from their first 5 results |
| Consent | The student's permission: chatbot may use the result; a counselor may see records |
| RLS | Row Level Security: PostgreSQL rules that limit each user to the rows they may see |
| JWT | Signed login token from Supabase Auth, checked by the backend on every request |
| JWKS | The public keys Supabase publishes so the backend can check JWT signatures |
| Webhook | A message Polar sends to our backend when a payment changes |
| Idempotent | Handling the same message twice has the same effect as handling it once |
| Free credit | The one free appointment a student may use after a High result |
| Modular monolith | One code base split into modules with strict boundaries, deployed as one app |

---

## Appendix A — The 60-question MindEase bank (Student Stress Detection Questionnaire)

Answer scale for every item: **1 Never · 2 Rarely · 3 Sometimes · 4 Often · 5 Very Often**.
All items are in the stress direction (no reverse scoring). Item score = answer − 1.
Source: the team's *Student Stress Detection Questionnaire* (FYP, newly drafted —
see the validity note in §11.1). Urdu and Roman Urdu versions to be added in `seed.sql`.

**A — Academic workload and exams (Q1–Q10)**

| Id | Item |
|---|---|
| Q1 | How often have you felt overwhelmed by the amount of academic work you had to complete? |
| Q2 | How often have you felt that you had too many academic tasks to handle at the same time? |
| Q3 | How often have you felt unable to keep up with your classes or coursework? |
| Q4 | How often have you worried about completing assignments or projects on time? |
| Q5 | How often have you felt stressed because of upcoming examinations or tests? |
| Q6 | How often have you worried excessively about your academic performance? |
| Q7 | How often have you felt pressure to achieve higher grades than you currently receive? |
| Q8 | How often have you compared your academic performance with that of other students? |
| Q9 | How often have you felt that your academic responsibilities interfere with your personal life? |
| Q10 | How often have you felt that you do not have enough time to study effectively? |

**B — Mind, body and sleep (Q11–Q22)**

| Id | Item |
|---|---|
| Q11 | How often have you had difficulty concentrating because of academic stress? |
| Q12 | How often have you found it difficult to remember information when you were under academic pressure? |
| Q13 | How often have you felt mentally exhausted after studying or attending classes? |
| Q14 | How often have you felt physically tired because of your academic workload? |
| Q15 | How often have you had difficulty relaxing after completing academic activities? |
| Q16 | How often have you felt restless or unable to stay calm because of study-related concerns? |
| Q17 | How often have you experienced headaches, muscle tension, or other physical discomfort during stressful academic periods? |
| Q18 | How often have you noticed changes in your appetite when you were under academic stress? |
| Q19 | How often has academic stress disturbed your sleep? |
| Q20 | How often have you stayed awake thinking about academic problems or responsibilities? |
| Q21 | How often have you felt that your sleep was not refreshing because of stress? |
| Q22 | How often have you experienced a racing heartbeat, sweating, trembling, or similar physical reactions when facing academic pressure? |

**C — Feelings and worries (Q23–Q30)**

| Id | Item |
|---|---|
| Q23 | How often have you felt irritable because of academic demands? |
| Q24 | How often have you become easily frustrated when dealing with academic problems? |
| Q25 | How often have you felt emotionally drained by your studies? |
| Q26 | How often have you felt anxious when thinking about your academic future? |
| Q27 | How often have you worried about failing a course, examination, or assignment? |
| Q28 | How often have you feared disappointing your teachers, parents, or other important people because of your academic performance? |
| Q29 | How often have you felt that your academic problems are difficult to control? |
| Q30 | How often have you felt helpless when your academic workload became too demanding? |

**D — Coping and motivation (Q31–Q40)**

| Id | Item |
|---|---|
| Q31 | How often have you avoided academic tasks because they made you feel stressed? |
| Q32 | How often have you delayed starting assignments because you felt overwhelmed by them? |
| Q33 | How often have you found it difficult to make decisions about your academic responsibilities because of stress? |
| Q34 | How often have you had difficulty organizing your study schedule when you were under pressure? |
| Q35 | How often have you felt that small academic problems become difficult to manage when you are stressed? |
| Q36 | How often have you lost motivation to study because of stress? |
| Q37 | How often have you felt less interested in activities that you normally enjoy because of academic pressure? |
| Q38 | How often have you withdrawn from friends or classmates when you were experiencing academic stress? |
| Q39 | How often have you avoided asking teachers or classmates for help even when you were struggling? |
| Q40 | How often have you felt that you have insufficient support when dealing with academic stress? |

**E — People, money and life outside (Q41–Q49)**

| Id | Item |
|---|---|
| Q41 | How often have conflicts with classmates or group members increased your stress? |
| Q42 | How often have problems with teachers or instructors increased your stress? |
| Q43 | How often have financial concerns affected your stress as a student? |
| Q44 | How often have family expectations about your education increased your stress? |
| Q45 | How often have responsibilities outside university or college increased your academic stress? |
| Q46 | How often have transportation, attendance, or commuting difficulties increased your stress? |
| Q47 | How often have social media or online distractions made it harder for you to manage your academic responsibilities? |
| Q48 | How often have you felt stressed because you could not balance studies, family responsibilities, and personal activities? |
| Q49 | How often have you felt that you are constantly under pressure to meet other people's expectations? |

**F — Overall impact and control (Q50–Q60)**

| Id | Item |
|---|---|
| Q50 | How often have you felt that you have little control over situations that affect your academic performance? |
| Q51 | How often have you felt that the demands placed on you are greater than your ability to manage them? |
| Q52 | How often have you felt that your academic workload is negatively affecting your emotional well-being? |
| Q53 | How often have you felt that stress is negatively affecting your academic performance? |
| Q54 | How often have you felt that stress is affecting your relationships with friends, classmates, or family? |
| Q55 | How often have you experienced difficulty maintaining your usual daily routine because of stress? |
| Q56 | How often have you felt physically or emotionally exhausted even after taking time to rest? |
| Q57 | How often have you felt unable to cope effectively with your current academic demands? |
| Q58 | How often have you felt that your stress has been increasing over the past few weeks? |
| Q59 | How often have you felt that stress is interfering with your ability to function effectively as a student? |
| Q60 | Overall, how often have you felt stressed by your student life during the past 4 weeks? |

`question_bank` columns: id (`Q1`…`Q60`), area (`A`…`F`), text_en, text_ur,
text_ur_latn, source ("MindEase Student Stress Detection Questionnaire v1"),
version, active. `answer_options`: value 1–5 with labels in three languages.
