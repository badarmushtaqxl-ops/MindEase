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

## Candidates and results (test sets, macro-F1, 95% bootstrap interval)

| Candidate | Own set (Urdu + Roman) | Urdu | Roman Urdu | English (Dreaddit) | All | Probability | CPU time / entry |
|---|---|---|---|---|---|---|---|
| **1. TF-IDF + Logistic Regression** ✅ | **0.868** [0.788, 0.934] | 0.868 | **0.868** | 0.726 [0.691, 0.756] | 0.740 | yes | 2 ms |
| 2. TF-IDF + Linear SVM | 0.855 [0.773, 0.933] | 0.868 | 0.842 | 0.708 [0.673, 0.739] | 0.723 | **no** | 2 ms |
| 3. Multilingual MiniLM embeddings + LR | 0.697 [0.580, 0.800] | 0.815 | 0.574 | 0.753 [0.720, 0.783] | 0.748 | yes | 33 ms |
| 4. Embeddings + Random Forest | 0.646 [0.526, 0.743] | 0.730 | 0.559 | 0.738 [0.703, 0.766] | 0.731 | yes | 86 ms |
| 5. Embeddings + MLP (1 hidden layer) | 0.711 [0.598, 0.814] | 0.815 | 0.603 | **0.767** [0.735, 0.796] | **0.761** | yes | 29 ms |

Embeddings: `sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2` (Urdu is
in its language list). TF-IDF: word 1–2-grams + character 2–5-grams. Times are
the median for one entry on our development laptop CPU, embedding included.

Winner confusion matrices (rows = true not-stress / stress, columns = predicted):
own test `[[34, 4], [6, 32]]`, Dreaddit test `[[224, 122], [72, 297]]`.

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
- **TF-IDF + SVM:** almost the same scores but no probability (rule 2), so no D.
- **Embeddings + LR** (the model the plan expected to win): best on paper for
  meaning across languages, and better on English (+0.03), but it **fails on
  Roman Urdu** (0.574). The multilingual model was trained on Urdu script, not
  Urdu in English letters, so "neend nahi aayi" does not land near "could not
  sleep". It is also 15× slower.
- **Embeddings + Random Forest:** worst on our own set; bigger and slower.
- **Embeddings + MLP:** best on English (0.767) but weak on Roman Urdu (0.603);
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
- **No topic similarity** with this model: the winner has no embedder, so diary
  topics use keywords only (`app/ai/topics.py`).
- Next step: re-run when the checked own set is bigger. If Roman Urdu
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
