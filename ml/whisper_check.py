"""Whisper check (MASTER-PLAN §9.2 spike): transcribe test clips and report the
word error rate (WER), time per clip and the language Whisper heard.

Clips live in ml/data/whisper_clips/ (NOT in git): <name>.wav / .m4a / .mp3 plus
<name>.txt with the exact words said. The file name starts with the language:
en_… or ur_… (Roman Urdu speech: ur_…, reference written in Urdu script).

    backend\\.venv\\Scripts\\python ml\\whisper_check.py            # model "small"
    backend\\.venv\\Scripts\\python ml\\whisper_check.py --model medium

Writes ml/models/whisper_check_<model>.json (in git: numbers only, no audio).
Uses the SAME code path as the backend (app/ml/speech.py).
"""

import argparse
import json
import platform
import re
import statistics
import sys
import time
import unicodedata
from datetime import UTC, datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

CLIPS = ROOT / "ml" / "data" / "whisper_clips"
AUDIO = {".wav", ".m4a", ".mp3", ".ogg", ".aac", ".webm"}


def words(text: str) -> list[str]:
    """Lower case, no punctuation (English and Urdu marks), split on spaces."""
    text = unicodedata.normalize("NFC", text).lower()
    text = re.sub(r"[^\w\s']|_", " ", text)  # keeps letters/digits of every script
    return text.split()


def wer(reference: str, hypothesis: str) -> float:
    """Word error rate = (substitutions + deletions + insertions) / words in reference."""
    ref, hyp = words(reference), words(hypothesis)
    prev = list(range(len(hyp) + 1))
    for i, r in enumerate(ref, 1):
        cur = [i] + [0] * len(hyp)
        for j, h in enumerate(hyp, 1):
            cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (r != h))
        prev = cur
    return prev[-1] / max(1, len(ref))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--model", default="small")
    parser.add_argument("--compute-type", default="int8")
    args = parser.parse_args()

    import os

    os.environ["WHISPER_MODEL"] = args.model
    os.environ["WHISPER_COMPUTE_TYPE"] = args.compute_type
    from app.core.config import get_settings
    from app.ml import speech

    get_settings.cache_clear()
    clips = sorted(p for p in CLIPS.glob("*") if p.suffix.lower() in AUDIO)
    if not clips:
        print(f"No clips in {CLIPS}. Run ml\\make_tts_clips.ps1 or add recordings.")
        return 1

    t0 = time.perf_counter()
    speech.get_model()  # first run downloads the model into HF_HOME
    load_s = round(time.perf_counter() - t0, 1)

    rows = []
    for clip in clips:
        ref_file = clip.with_suffix(".txt")
        if not ref_file.exists():
            print(f"skip {clip.name}: no {ref_file.name}")
            continue
        lang = clip.name.split("_", 1)[0]
        start = time.perf_counter()
        out = speech.transcribe_file(str(clip), "auto")
        secs = time.perf_counter() - start
        ref = ref_file.read_text(encoding="utf-8").strip()
        rows.append(
            {
                "clip": clip.name,
                "language": lang,
                "synthetic": "_tts_" in clip.name,
                "audio_seconds": out["duration_seconds"],
                "transcribe_seconds": round(secs, 2),
                "language_detected": out["language_detected"],
                "wer": round(wer(ref, out["text"]), 4),
                "reference": ref,
                "hypothesis": out["text"],
            }
        )
        r = rows[-1]
        print(f"{r['clip']:16s} WER {r['wer']:.3f}  {r['transcribe_seconds']:5.1f} s for "
              f"{r['audio_seconds']:4.1f} s audio  heard={r['language_detected']}")  # fmt: skip

    summary = {}
    for lang in sorted({r["language"] for r in rows}):
        sub = [r for r in rows if r["language"] == lang]
        ref_words = sum(len(words(r["reference"])) for r in sub)
        errors = sum(r["wer"] * len(words(r["reference"])) for r in sub)
        summary[lang] = {
            "clips": len(sub),
            "synthetic_clips": sum(r["synthetic"] for r in sub),
            "wer": round(errors / max(1, ref_words), 4),  # word-weighted over all clips
            "median_transcribe_seconds": round(
                statistics.median(r["transcribe_seconds"] for r in sub), 2
            ),
            "real_time_factor": round(
                sum(r["transcribe_seconds"] for r in sub) / sum(r["audio_seconds"] for r in sub), 2
            ),
        }  # fmt: skip
    print(json.dumps(summary, indent=2))

    out_file = ROOT / "ml" / "models" / f"whisper_check_{args.model}.json"
    out_file.write_text(
        json.dumps(
            {
                "created_at": datetime.now(UTC).isoformat(timespec="seconds"),
                "model": f"faster-whisper {args.model} ({args.compute_type}, CPU)",
                "model_load_seconds": load_s,
                "cpu": platform.processor(),
                "summary": summary,
                "clips": rows,
            },
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )
    print(f"wrote {out_file.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
