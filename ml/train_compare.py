"""Train and compare the diary stress-text candidates (MASTER-PLAN §9.3, §9.8).

Same data, same split, same metric for every candidate. The winner is picked
by the rules written BEFORE seeing results (§9.8 and WINNER_RULES below), saved
with joblib for the backend, and every number goes to ml/models/metrics_v1.json.

Run from the repo root (after ml/download_data.py):
    backend\\.venv\\Scripts\\python ml\\train_compare.py

Nothing here is committed except this script, the metrics JSON and MODEL_CARD.md:
ml/data/, ml/cache/ and *.joblib are in .gitignore (CLAUDE.md rule 8a).
"""

import hashlib
import json
import platform
import random
import statistics
import sys
import time
from datetime import UTC, datetime
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import sklearn
from sklearn.ensemble import RandomForestClassifier
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, confusion_matrix, f1_score
from sklearn.model_selection import GroupShuffleSplit
from sklearn.neural_network import MLPClassifier
from sklearn.pipeline import FeatureUnion, make_pipeline
from sklearn.svm import LinearSVC

ROOT = Path(__file__).resolve().parents[1]
ML = ROOT / "ml"
DATA = ML / "data" / "dreaddit"
OWN_CSV = ML / "seed" / "urdu_roman_sentences.csv"
CACHE = ML / "cache"
METRICS = ML / "models" / "metrics_v1.json"
MODEL_OUT = ROOT / "backend" / "app" / "ml" / "models" / "stress_text_v1.joblib"

# The backend's text normaliser (short forms, chat spelling, misspellings):
# training and the app must see text the same way.
sys.path.insert(0, str(ROOT / "backend"))
from app.ai.normalise import normalise_text  # noqa: E402

NORMALISE = True

VERSION = "stress_text_v1"
EMBEDDER = "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
SEED = 42
OWN_TEST_SHARE = 0.30  # §9.3: own set split 70 / 30
DREADDIT_VAL_SHARE = 0.15  # validation (for tuning) split off Dreaddit train, by post
# Our own set is ~180 training rows next to ~2,400 Dreaddit rows. Each own row
# is repeated this many times in training so Urdu / Roman Urdu are not drowned
# out. Fixed before seeing test results; reported in the model card.
OWN_REPEAT = 5

WINNER_RULES = [
    "1. Main measure: macro-F1 on our own Urdu + Roman Urdu test set, "
    "then macro-F1 on Dreaddit test.",
    "2. Must give a probability (D = 100 x p) and answer in under 1 second on CPU.",
    "3. Must be explainable with SHAP at word level.",
    "4. If two models are within 0.02 macro-F1 (own test), choose the simpler / faster one.",
]
# Simplest first (used by rule 4).
SIMPLICITY = ["tfidf_lr", "emb_lr", "tfidf_svm", "emb_mlp", "emb_rf"]


# Chat-spelling check: the own test set rewritten with typical short forms
# (fixed list, written before measuring). Shows what the normaliser is for.
CHAT_SPELLING = {
    "bohot": "bht", "nahi": "nhi", "hai": "h", "mujhe": "mjhe", "tension": "tnsn",
    "ghar": "ghr", "zyada": "zyda", "theek": "thk", "kya": "ky", "yaar": "yr", "pata": "pta",
    "parhai": "prhai", "imtihan": "imthan", "paise": "pese", "neend": "nend",
    "tabiyat": "tbiyat", "university": "uni", "because": "bcz", "exam": "exm",
    "assignment": "assgnmnt", "بہت": "بہوت", "نہیں": "نہی", "ہے": "ھے",
}  # fmt: skip


def chat_spelling_check(model, o_test: pd.DataFrame) -> dict:
    """Winner on the own test set in chat spelling: raw vs normalised."""
    chat = [" ".join(CHAT_SPELLING.get(w, w) for w in t.split()) for t in o_test["text"]]
    y = o_test["label"].to_numpy()
    raw = model.predict(chat)
    norm = model.predict([normalise_text(t) for t in chat])
    return {
        "sentences_changed": sum(a != b for a, b in zip(chat, o_test["text"], strict=True)),
        "sentences": len(chat),
        "macro_f1_without_normaliser": round(float(f1_score(y, raw, average="macro")), 4),
        "macro_f1_with_normaliser": round(float(f1_score(y, norm, average="macro")), 4),
    }


def set_seeds() -> None:
    random.seed(SEED)
    np.random.seed(SEED)


# --------------------------------------------------------------------------- data
def load_dreaddit() -> tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    train = pd.read_parquet(DATA / "train.parquet")
    test = pd.read_parquet(DATA / "test.parquet")
    for df in (train, test):
        df["language"] = "en"
        df["label"] = df["label"].astype(int)
    # Validation split BY POST, so sentences of one post never sit on both sides.
    gss = GroupShuffleSplit(n_splits=1, test_size=DREADDIT_VAL_SHARE, random_state=SEED)
    tr_idx, val_idx = next(gss.split(train, groups=train["post_id"]))
    return (
        _norm(train.iloc[tr_idx][["text", "label", "language"]].reset_index(drop=True)),
        _norm(train.iloc[val_idx][["text", "label", "language"]].reset_index(drop=True)),
        _norm(test[["text", "label", "language"]].reset_index(drop=True)),
    )


def _norm(df: pd.DataFrame) -> pd.DataFrame:
    if NORMALISE:
        df = df.copy()
        df["text"] = df["text"].map(normalise_text)
    return df


def load_own() -> tuple[pd.DataFrame, pd.DataFrame]:
    own = pd.read_csv(OWN_CSV, dtype=str)
    own["label"] = own["label"].astype(int)
    # Split by GROUP (an Urdu sentence and its Roman translation share a group),
    # stratified by label: 30% of the stress groups and 30% of the calm groups
    # go to test. So no translation of a test sentence is ever trained on.
    rng = random.Random(SEED)  # noqa: S311 (seeded split, not security)
    test_groups: set[str] = set()
    for label in (0, 1):
        groups = sorted(own.loc[own["label"] == label, "group"].unique())
        rng.shuffle(groups)
        test_groups |= set(groups[: round(len(groups) * OWN_TEST_SHARE)])
    is_test = own["group"].isin(test_groups)
    cols = ["text", "label", "language"]
    return (
        _norm(own.loc[~is_test, cols].reset_index(drop=True)),
        _norm(own.loc[is_test, cols].reset_index(drop=True)),
    )


# --------------------------------------------------------------------------- features
_embedder = None


def embedder():
    global _embedder
    if _embedder is None:
        from sentence_transformers import SentenceTransformer

        _embedder = SentenceTransformer(EMBEDDER, device="cpu")
    return _embedder


def embed(texts: list[str]) -> np.ndarray:
    """Embeddings, cached on disk by the hash of the texts (ml/cache/, not in git)."""
    CACHE.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha256(("\n".join(texts) + EMBEDDER).encode()).hexdigest()[:16]
    path = CACHE / f"emb_{key}.npy"
    if path.exists():
        return np.load(path)
    vecs = embedder().encode(
        texts, batch_size=64, normalize_embeddings=True, show_progress_bar=True
    )
    np.save(path, vecs)
    return vecs


def tfidf() -> FeatureUnion:
    # Word 1-2 grams + character 2-5 grams (characters help Urdu and Roman spellings).
    return FeatureUnion(
        [
            ("word", TfidfVectorizer(ngram_range=(1, 2), min_df=2, sublinear_tf=True)),
            (
                "char",
                TfidfVectorizer(
                    analyzer="char_wb", ngram_range=(2, 5), min_df=2, sublinear_tf=True
                ),
            ),
        ]
    )


# --------------------------------------------------------------------------- candidates
def candidates(val_text, val_y, val_emb):
    """(name, uses_embeddings, has_probability, fitted-model factory). Hyper-
    parameters are chosen on the Dreaddit VALIDATION split only."""

    def tune(make, grid, X_val):
        def fit(X, y):
            best, best_f1 = None, -1.0
            for value in grid:
                model = make(value).fit(X, y)
                f1 = f1_score(val_y, model.predict(X_val), average="macro")
                if f1 > best_f1:
                    best, best_f1 = model, f1
            return best

        return fit

    return [
        (
            "tfidf_lr",
            False,
            True,
            tune(
                lambda c: make_pipeline(
                    tfidf(), LogisticRegression(C=c, max_iter=2000, random_state=SEED)
                ),
                [0.5, 1, 2, 4, 8],
                val_text,
            ),
        ),
        (
            "tfidf_svm",
            False,
            False,
            tune(
                lambda c: make_pipeline(tfidf(), LinearSVC(C=c, random_state=SEED)),
                [0.05, 0.1, 0.5, 1],
                val_text,
            ),
        ),
        (
            "emb_lr",
            True,
            True,
            tune(
                lambda c: LogisticRegression(C=c, max_iter=2000, random_state=SEED),
                [0.25, 0.5, 1, 2, 4, 8],
                val_emb,
            ),
        ),
        (
            "emb_rf",
            True,
            True,
            tune(
                lambda n: RandomForestClassifier(
                    n_estimators=n, min_samples_leaf=2, n_jobs=-1, random_state=SEED
                ),
                [200, 400],
                val_emb,
            ),
        ),
        (
            "emb_mlp",
            True,
            True,
            tune(
                lambda a: MLPClassifier(
                    hidden_layer_sizes=(128,),
                    alpha=a,
                    early_stopping=True,
                    max_iter=300,
                    random_state=SEED,
                ),
                [1e-4, 1e-3, 1e-2],
                val_emb,
            ),
        ),
    ]


def bootstrap_ci(y_true, y_pred, rounds: int = 1000) -> list[float]:
    """95% confidence interval of macro-F1 by resampling the test rows. Our own
    test set is small, so this shows how much the number could move."""
    rng = np.random.default_rng(SEED)
    n = len(y_true)
    vals = []
    for _ in range(rounds):
        idx = rng.integers(0, n, n)
        vals.append(f1_score(y_true[idx], y_pred[idx], average="macro"))
    return [round(float(np.percentile(vals, 2.5)), 4), round(float(np.percentile(vals, 97.5)), 4)]


def scores(y_true, y_pred) -> dict:
    return {
        "n": int(len(y_true)),
        "macro_f1": round(float(f1_score(y_true, y_pred, average="macro")), 4),
        "macro_f1_ci95": bootstrap_ci(np.asarray(y_true), np.asarray(y_pred)),
        "accuracy": round(float(accuracy_score(y_true, y_pred)), 4),
        "confusion_matrix": confusion_matrix(y_true, y_pred, labels=[0, 1]).tolist(),
    }


def latency_ms(name: str, model, uses_emb: bool, texts: list[str]) -> float:
    """Median time for ONE diary text on this CPU, embedding included."""
    times = []
    for t in texts:
        start = time.perf_counter()
        if uses_emb:
            x = embedder().encode([t], normalize_embeddings=True)
        else:
            x = [t]
        model.predict_proba(x) if hasattr(model, "predict_proba") else model.predict(x)
        times.append((time.perf_counter() - start) * 1000)
    return round(statistics.median(times), 1)


def pick_winner(results: dict) -> tuple[str, list[str]]:
    eligible = {n: r for n, r in results.items() if r["has_probability"]}
    notes = [f"{n}: excluded, no probability (rule 2)" for n in results if n not in eligible]
    eligible = {n: r for n, r in eligible.items() if r["latency_ms"] < 1000}
    best_own = max(r["test"]["own"]["macro_f1"] for r in eligible.values())
    close = [n for n, r in eligible.items() if best_own - r["test"]["own"]["macro_f1"] <= 0.02]
    # Rule 1 second key, then rule 4: simplest among those within 0.02.
    close.sort(key=lambda n: SIMPLICITY.index(n))
    winner = close[0]
    notes.append(f"best own-test macro-F1 = {best_own}; within 0.02: {close}")
    notes.append(f"winner = {winner} (simplest of those within 0.02)")
    return winner, notes


# --------------------------------------------------------------------------- main
def main() -> None:
    set_seeds()
    d_train, d_val, d_test = load_dreaddit()
    o_train, o_test = load_own()

    train = pd.concat([d_train] + [o_train] * OWN_REPEAT, ignore_index=True)
    test = pd.concat([d_test, o_test], ignore_index=True)
    print(
        f"train: Dreaddit {len(d_train)} + own {len(o_train)} (x{OWN_REPEAT}) | "
        f"val {len(d_val)} | test: Dreaddit {len(d_test)} + own {len(o_test)} "
        f"(ur {sum(o_test.language == 'ur')}, roman {sum(o_test.language == 'ur_latn')})"
    )

    tr_emb = embed(train["text"].tolist())
    val_emb = embed(d_val["text"].tolist())
    te_emb = embed(test["text"].tolist())
    subsets = {
        "all": np.ones(len(test), bool),
        "en": (test.language == "en").to_numpy(),
        "ur": (test.language == "ur").to_numpy(),
        "ur_latn": (test.language == "ur_latn").to_numpy(),
        "own": test.language.isin(["ur", "ur_latn"]).to_numpy(),
    }
    sample_texts = o_test["text"].tolist()[:10] + d_test["text"].tolist()[:10]

    results, fitted = {}, {}
    for name, uses_emb, has_proba, fit in candidates(d_val["text"], d_val["label"], val_emb):
        start = time.perf_counter()
        model = fit(tr_emb if uses_emb else train["text"], train["label"])
        train_s = round(time.perf_counter() - start, 1)
        pred = model.predict(te_emb if uses_emb else test["text"])
        y = test["label"].to_numpy()
        results[name] = {
            "uses_embeddings": uses_emb,
            "has_probability": has_proba,
            "train_seconds": train_s,
            "latency_ms": latency_ms(name, model, uses_emb, sample_texts),
            "params": {
                k: v
                for k, v in model.get_params().items()
                if k in ("C", "alpha", "n_estimators")
                or k.endswith("__C")
            },
            "test": {s: scores(y[m], pred[m]) for s, m in subsets.items()},
        }
        fitted[name] = model
        t = results[name]["test"]
        print(
            f"{name:10s} F1 all {t['all']['macro_f1']:.3f} | en {t['en']['macro_f1']:.3f} | "
            f"ur {t['ur']['macro_f1']:.3f} | roman {t['ur_latn']['macro_f1']:.3f} | "
            f"own {t['own']['macro_f1']:.3f} | {results[name]['latency_ms']} ms"
        )

    winner, notes = pick_winner(results)
    print("\n".join(notes))
    chat_check = None
    if not results[winner]["uses_embeddings"]:
        chat_check = chat_spelling_check(fitted[winner], o_test)
        print(f"chat-spelling check ({winner}): {chat_check}")

    # Exact linear SHAP for a TF-IDF winner (MASTER-PLAN §12.5) needs the
    # background = the mean feature vector of the training data.
    background = None
    if not results[winner]["uses_embeddings"]:
        features = fitted[winner].steps[0][1].transform(train["text"])
        background = np.asarray(features.mean(axis=0)).ravel().astype(np.float32)

    MODEL_OUT.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(
        {
            "version": VERSION,
            "kind": winner,
            "embedder": EMBEDDER if results[winner]["uses_embeddings"] else None,
            "model": fitted[winner],
            "background_mean": background,
            "normalised": NORMALISE,
            "trained_at": datetime.now(UTC).isoformat(timespec="seconds"),
        },
        MODEL_OUT,
    )
    METRICS.parent.mkdir(parents=True, exist_ok=True)
    METRICS.write_text(
        json.dumps(
            {
                "version": VERSION,
                "created_at": datetime.now(UTC).isoformat(timespec="seconds"),
                "winner": winner,
                "winner_rules": WINNER_RULES,
                "decision_notes": notes,
                "embedder": EMBEDDER,
                "text_normaliser": "backend/app/ai/normalise.py" if NORMALISE else None,
                "data": {
                    "dreaddit_train": len(d_train),
                    "dreaddit_val": len(d_val),
                    "dreaddit_test": len(d_test),
                    "own_train": len(o_train),
                    "own_train_repeat": OWN_REPEAT,
                    "own_test": len(o_test),
                    "own_test_by_language": o_test.language.value_counts().to_dict(),
                    "own_set_source": "draft (written by the team, to be checked)",
                },
                "environment": {
                    "python": platform.python_version(),
                    "sklearn": sklearn.__version__,
                    "cpu": platform.processor(),
                    "seed": SEED,
                },
                "chat_spelling_check": chat_check,
                "labels": {"0": "not stress", "1": "stress"},
                "candidates": results,
            },
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )
    print(f"saved {MODEL_OUT.relative_to(ROOT)} and {METRICS.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
