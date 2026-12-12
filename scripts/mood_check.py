"""Diary mood table, before and after the mood rules (no database, no network).

    backend\\.venv\\Scripts\\python scripts\\mood_check.py [--rows]

156 made-up sentences (backend/app/ml/mood_cases.py), real model file.
Exit code 1 if a group is under its target (90%; meaningless and danger 100%).
"""

import os
import sys
from pathlib import Path

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "backend"))
os.chdir(Path(__file__).resolve().parents[1] / "backend")

from app.ml import mood_cases as M  # noqa: E402
from app.ml import text_model  # noqa: E402


def main() -> int:
    model = text_model.get_model()
    if model is None:
        print("model file missing")
        return 2
    ps = [model.stress_probability(t) for _, t, _, _ in M.CASES]
    before = [M.judge_before(*c, p) for c, p in zip(M.CASES, ps, strict=True)]
    after = [M.judge(*c, p) for c, p in zip(M.CASES, ps, strict=True)]
    a, b = M.accuracy(after), M.accuracy(before)
    print(f"{'group':<12} {'n':>3}  {'before':>7}  {'after':>7}  target  result")
    bad = 0
    for g in M.GROUPS:
        ok, n = a[g]
        pct, pb = ok / n, b[g][0] / n
        good = pct >= M.TARGET[g]
        bad += not good
        print(
            f"{g:<12} {n:>3}  {pb:>7.0%}  {pct:>7.0%}  {M.TARGET[g]:>6.0%}  "
            f"{'PASS' if good else 'FAIL'}"
        )
    total = sum(r.ok for r in after)
    print(
        f"\nall {total}/{len(after)} after, {sum(r.ok for r in before)}/{len(before)} before"
        f" (model {model.version})"
    )
    hp = [model.stress_probability(t) for _, t, _, _ in M.HELD_OUT]
    held = [M.judge(*c, p) for c, p in zip(M.HELD_OUT, hp, strict=True)]
    hb = [M.judge_before(*c, p) for c, p in zip(M.HELD_OUT, hp, strict=True)]
    print(
        f"held-out (written after the rules, not tuned): {sum(r.ok for r in held)}/{len(held)}"
        f" after, {sum(r.ok for r in hb)}/{len(hb)} before"
    )
    after = after + held
    show = "--rows" in sys.argv
    for r in after:
        if show or not r.ok:
            d = "not used" if r.d is None else f"{r.d:.1f}"
            print(
                f"  {'ok ' if r.ok else 'BAD'} [{r.group}] want {r.want:<9} got {r.mood!s:<9}"
                f" D={d:<8} chips={r.chips} help={r.help_first}  {r.text[:60]}"
            )
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
