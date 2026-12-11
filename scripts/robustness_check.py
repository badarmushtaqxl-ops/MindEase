"""Robustness table for the diary model + guards (no database, no network).

    backend\\.venv\\Scripts\\python scripts\\robustness_check.py

Prints: input type -> D (or "not used") -> suggested option -> PASS/FAIL,
using the real model file. Exit code 1 if any row fails.
"""

import os
import sys
from pathlib import Path

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "backend"))
os.chdir(Path(__file__).resolve().parents[1] / "backend")

from app.ml import robustness, text_model  # noqa: E402


def main() -> int:
    model = text_model.get_model()
    if model is None:
        print("model file missing: train it first (ml/train_lr.py)")
        return 2
    rows = [robustness.run_case(*c, model.stress_probability) for c in robustness.CASES]
    w = max(len(r.input_type) for r in rows)
    print(f"{'input type':<{w}}  {'D':<46}  opt  help  result")
    for r in rows:
        print(
            f"{r.input_type:<{w}}  {r.d:<46}  {r.option:<3}  "
            f"{'yes' if r.safety else '-':<4}  {'PASS' if r.ok else 'FAIL'}"
        )
    bad = sum(not r.ok for r in rows)
    print(f"\n{len(rows) - bad} PASS / {bad} FAIL  (model {model.version})")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
