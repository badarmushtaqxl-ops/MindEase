# Model card — MindEase diary stress model `stress_text_v1`

Every number on this page comes from [`models/metrics_v1.json`](models/metrics_v1.json),
written by [`train_compare.py`](train_compare.py) (CLAUDE.md rule 8a). Re-running
the script reproduces them exactly (fixed seed 42).

## Purpose

| | |
|---|---|
| Input | One diary entry (English, Urdu script or Roman Urdu), as typed by the student |
| Output | p = probability that the text expresses stress; **D = round(100 × p, 1)** (0–100) |
| Used for | D is **one input** to the fixed scoring rules (M3). It never sets the stress level by itself (CLAUDE.md rule 5) |
| Not for | Diagnosis of any condition. D is an **estimate** about one piece of text |
| Runs | Only on the MindEase backend (CPU). The text never leaves our server |
| Version | `stress_text_v1` (stored with every diary entry as `model_version`) |

## Data

| Set | What | Train | Validation | Test |
|---|---|---|---|---|
| **Dreaddit** (Turcan & McKeown, 2019), Hugging Face `andreagasparini/dreaddit` | English Reddit segments labelled stress / not stress by people | 2,393 | 445 (split off the train file **by post**) | 715 (the original test file) |
| **MindEase own set** (`seed/urdu_roman_sentences.csv`) | 256 short sentences written by the team: 128 Urdu script + 128 Roman Urdu, half stress / half calm, about studies, exams, sleep, family, friends, money, health | 180 | — | 76 (38 Urdu, 38 Roman) |

- The own set is a **draft** (`source = draft`): written by one member, **not yet
  checked** by both members as planned in MASTER-PLAN §9.3. Labels may change.
- Own set split 70 / 30 **by group**: an Urdu sentence and its Roman Urdu
  translation share a group and always land on the same side, so the test set
  never contains a translation of a training sentence.
- In training each own-set row is repeated 5 times (fixed before seeing test
  results), otherwise 180 rows would be lost next to 2,393 English rows.
- Hyper-parameters (C, alpha, trees) were tuned on the **Dreaddit validation
  split only**; the test sets were used once, at the end.
- **Text normaliser (since 2026-12-06).** Every text (train, validation, test
  and in the app) first goes through `backend/app/ai/normalise.py`: lower case,
  Urdu letters unified, short forms and chat spelling expanded
  (bcz → because, bht → bohot, tnsn → tension, nhi → nahi, exm → exam) and common
  misspellings fixed (accessive → excessive). The word lists are plain text,
  one per language: `backend/app/ai/wordlists/en.txt`, `ur_latn.txt`, `ur.txt`.
  The model file stores `normalised: true`, so the backend normalises before
  scoring and before word-level SHAP. The diary is still **saved as written**.

## Candidates and results (test sets, macro-F1, 95% bootstrap interval)

| Candidate | Own set (Urdu + Roman) | Urdu | Roman Urdu | English (Dreaddit) | All | Probability | CPU time / entry |
|---|---|---|---|---|---|---|---|
| **1. TF-IDF + Logistic Regression** ✅ | **0.868** [0.788, 0.934] | **0.868** | **0.868** | 0.729 [0.697, 0.759] | 0.743 | yes | 2 ms |
| 2. TF-IDF + Linear SVM | 0.868 [0.788, 0.934] | 0.868 | 0.868 | 0.729 [0.696, 0.760] | 0.743 | **no** | 1 ms |
| 3. Multilingual MiniLM embeddings + LR | 0.710 [0.598, 0.802] | 0.787 | 0.631 | **0.748** [0.715, 0.776] | **0.744** | yes | 24 ms |
| 4. Embeddings + Random Forest | 0.673 [0.553, 0.772] | 0.784 | 0.559 | 0.743 [0.707, 0.773] | 0.738 | yes | 97 ms |
| 5. Embeddings + MLP (1 hidden layer) | 0.703 [0.593, 0.802] | 0.815 | 0.582 | 0.741 [0.707, 0.769] | 0.740 | yes | 16 ms |

All rows are with the text normaliser. Compared with the run before the
normaliser (2026-11-30), the winner is unchanged: own set 0.868 → 0.868,
Dreaddit 0.726 → 0.729.

**Chat-spelling check** (`chat_spelling_check` in the metrics file): the own
test set rewritten with a fixed list of short forms (bohot → bht, nahi → nhi,
hai → h, ghar → ghr, بہت → بہوت, …; 34 of the 76 sentences change). The winner
gets **0.815 without the normaliser and 0.868 with it**: the normaliser
brings chat-style text back to the clean-text score. This is a made-up
rewrite, not real student text.

Embeddings: `sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2` (Urdu is
in its language list). TF-IDF: word 1–2-grams + character 2–5-grams. Times are
the median for one entry on our development laptop CPU, embedding included.

Winner confusion matrices (rows = true not-stress / stress, columns = predicted):
own test `[[34, 4], [6, 32]]`, Dreaddit test `[[227, 119], [73, 296]]`.

## Decision

Rules written **before** the results (MASTER-PLAN §9.8, also in the metrics file):
1. Main measure: macro-F1 on our own Urdu + Roman Urdu test set, then Dreaddit.
2. Must give a probability (D = 100 × p) and answer in under 1 s on CPU.
3. Must be explainable with SHAP at word level.
4. Within 0.02 macro-F1 → the simpler / faster model.

**Winner: TF-IDF + Logistic Regression** (`tfidf_lr`, C = 1).

- It has the best score on our own Urdu + Roman Urdu test (0.868), and is the
  only model that works well on **Roman Urdu** (0.868 vs 0.57–0.60 for all
  embedding models).
- It gives a real probability, takes about 2 ms, the file is about 2 MB, and SHAP
  explains it **exactly** (`LinearExplainer`): every word has its own weight.

**Why the others lost**
- **TF-IDF + SVM:** the same scores (with the normaliser) but no probability
  (rule 2), so no D.
- **Embeddings + LR** (the model the plan expected to win): best on paper for
  meaning across languages, and better on English (+0.02), but it **fails on
  Roman Urdu** (0.631). The multilingual model was trained on Urdu script, not
  Urdu in English letters, so "neend nahi aayi" does not land near "could not
  sleep". It is also about 15× slower.
- **Embeddings + Random Forest:** worst on our own set; bigger and slower.
- **Embeddings + MLP:** good on English (0.741) but weak on Roman Urdu (0.582);
  our users write Urdu / Roman Urdu, so rule 1 puts it behind.
- **Not tried** (§9.8): fine-tuned XLM-R / mBERT (needs a GPU, overfits small
  data) and an LLM "rate this text" (sends student text out, not our own model).

## Limits — say these in the report and the viva

- **Not a diagnosis.** D estimates how stressed one text *sounds*.
- **Small, self-written own set.** Only 76 test sentences, written by the same
  person in a similar style; the interval for the winner is wide
  (0.79–0.93). TF-IDF may partly be matching our own word choices
  ("tension", "shukar", "acha"). Real student diaries will be harder. The own
  set must be checked by both members and grown before the numbers go in the
  final report.
- **English is Reddit text.** Dreaddit posts are long and about personal
  problems; short calm English entries can still get a middle score
  (e.g. a made-up "Had a lovely day with my friends, feeling relaxed" gave D = 57).
- **Mixed-language entries** (English + Roman Urdu in one entry) were not tested separately.
- **Diary topics are not this model.** Topics use keywords (on the normalised
  text) and then the multilingual MiniLM embedder as a second step
  (`app/ai/topics.py`, `app/ml/embedder.py`). The embedding thresholds
  (similarity ≥ 0.50 and ≥ 0.20 above the text's average) were set by hand on
  a few made-up sentences — not measured on a labelled topic set. Roman Urdu
  text is close to every Roman example by style alone, which the margin rule
  works around; keywords carry Roman Urdu.
- **The normaliser word lists are hand-made.** A wrong rule can change meaning
  (e.g. Urdu نئی "new" ≠ نہیں "not"; Roman kiya "did" ≠ kya "what" — both were
  caught and removed). Both members should review the lists.
- **Guards around the model (2026-12-12, `backend/app/ml/text_guard.py`).**
  Measured on made-up robustness inputs, the model alone
  * gives a number for text with no meaning ("ok" 0.24, "123" 0.27, emoji only 0.27);
  * reads negation as stress ("tension nahi hai" 0.93, "I am not stressed today" 0.75,
    "پریشانی نہیں" 0.65), because TF-IDF sees the word, not the "not";
  * misses some clear Urdu-script stress ("آج امتحان تھا اور بہت دباؤ تھا" 0.20).

  So the backend applies fixed, documented rules after the model:
  1. **Too short / unsure → D not used.** Fewer than 3 real words (2+ letters,
     not one repeated letter; digits, emoji, punctuation do not count), or a
     text under 8 real words with 0.40 ≤ p < 0.60 → D is left out and the
     weights are re-balanced over Q and H (like a skipped diary). The app says
     "Your diary was too short to use in the score" (EN / UR / Roman). Written
     answers get no suggestion; the student picks.
  2. **Negation → calm.** If every stress word in a fixed list is negated
     (not / no / never … before it within 3 words, nahi / نہیں … after it),
     p is capped at 0.30.
  3. **Clear stress word → at least 0.62.** An un-negated stress word lifts a
     low p to 0.62 (upper half, still not "very high" on its own).
  Word reasons (SHAP) are shown only when D is the model's own number.
  The fixed set (40 cases: short / meaningless, negation in 3 languages,
  CAPS, typos, slang, emoji, numbers, mixed language, neutral, sarcasm-like,
  5000 chars, danger words, empty / spaces / 5001 chars, HTML) is in
  `backend/app/ml/robustness.py`; `scripts/robustness_check.py` prints the
  table (40 PASS / 0 FAIL with `stress_text_v1`, 2026-12-12). These rules
  are hand-made: a stress word the list does not know, or a negation further
  than 3 words away, is not caught. Sarcasm is not understood — it is only
  kept out of High by being short / unsure or neutral.
- **Mood rules (2026-12-12, replaces the guard list above).** The model alone
  read happy chat English and Roman Urdu as stress ("i am soo happy today …"
  → "General stress"). The backend now reads the mood from fixed cue lists
  (stress vs calm words and phrases in 3 languages, negation within the same
  clause, emoji) and keeps the model's number inside the mood's band: calm
  D <= 30, ordinary 35-55, stressed >= 62 (or the model's own p >= 0.70 when
  there are no cues). Fixed set `backend/app/ml/mood_cases.py`, measured
  with `stress_text_v1` (2026-12-12, `scripts/mood_check.py`):

  | group | n | model only (before) | with mood rules (after) |
  |---|---|---|---|
  | calm / happy | 40 | 0% | 100% |
  | neutral daily | 30 | 0% | 100% |
  | stressed (by topic) | 50 | 96% | 100% |
  | mixed language | 10 | 40% | 100% |
  | negation | 10 | 20% | 100% |
  | meaningless | 10 | 0% | 100% |
  | danger words (help first) | 6 | 100% | 100% |
  | **held-out** (34, written after the lists were frozen) | 34 | 26% | **94%** |

  "Before" counts a calm / neutral sentence as wrong because the old chips
  were always stress chips. The 156 sentences were written while the word
  lists were made, so 100% there is expected, not proof; the held-out 94%
  is the honest number. Its two misses are stress written with no cue word
  ("losing my mind", "everything is piling up"): they come out as an
  ordinary day (D 55), never High. Limits: a cue word the lists do not know,
  sarcasm ("oh great, another exam" reads as calm), and negation further than
  3 words away are not caught; the lists are hand-made and must be reviewed
  by both members. The model itself was not retrained.
- Next step: re-run when the checked own set is bigger; add calm and
  ordinary Roman Urdu sentences to the own set and retrain, so the model
  needs the rules less. If Roman Urdu
  transliteration to Urdu script is added (AI adapter), the embedding models
  should be compared again.

## Reproduce

```powershell
# from the repo root (HF_HOME on D:)
backend\.venv\Scripts\python -m pip install -r ml\requirements.txt
backend\.venv\Scripts\python ml\download_data.py      # Dreaddit → ml\data\ (not in git)
backend\.venv\Scripts\python ml\train_compare.py      # → metrics_v1.json + backend model file
```

The model file `backend/app/ml/models/stress_text_v1.joblib` is **not** in git;
each machine re-creates it with the commands above (about 3 minutes on CPU, most
of it for the embeddings the first time).

---

# Speech to text — Whisper (M2 voice diary)

`backend/app/ml/speech.py`: faster-whisper, CPU, int8, voice silence trimmed
(VAD), notes up to 2 minutes. Audio is written to a temp file, transcribed and
**deleted at once**; it is never stored. The student corrects the text before
the diary is saved and scored. Roman Urdu speech is sent to Whisper as `ur`.

First check (`ml/whisper_check.py`, numbers in `ml/models/whisper_check_*.json`):

| Model | Clips | WER | Median time / clip | Real-time factor |
|---|---|---|---|---|
| base (int8, CPU) | 6 EN, synthetic | 0.013 | 1.29 s | 0.33 |
| small (int8, CPU) | 6 EN, synthetic | 0.013 | 4.97 s | 1.21 |

**Partial.** These clips are Windows text-to-speech voices in English only
(`ml/make_tts_clips.ps1`) — a best case, not students, not Urdu, not a phone
mic. `small` stays the default until the real spike (20 phone clips: 10 Urdu /
Roman Urdu, 10 English) is run with both models; if Urdu WER is close, switch
to `base` for speed. On this CPU `small` cannot meet the 10 s AI target, so
speech to text has its own timeout (`STT_TIMEOUT_SECONDS`, 180 s).
