# ml/ — the diary stress model (Model A)

- `seed/urdu_roman_sentences.csv` — our own Urdu / Roman Urdu labelled set (draft, in git)
- `download_data.py` — Dreaddit from Hugging Face → `data/` (NOT in git)
- `train_compare.py` — trains 5 candidates on one split, picks the winner by
  MASTER-PLAN §9.8, writes `models/metrics_v1.json` (in git) and
  `backend/app/ml/models/stress_text_v1.joblib` (NOT in git)
- `MODEL_CARD.md` — data, results, decision, limits

Never commit `data/`, `cache/` or model files (CLAUDE.md rule 8a). Commands:
see "Reproduce" in MODEL_CARD.md.
