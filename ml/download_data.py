"""Download Dreaddit (Turcan & McKeown, 2019) from Hugging Face into ml/data/.

ml/data/ is NOT in git (CLAUDE.md rule 8a). Run from the repo root:
    backend\\.venv\\Scripts\\python ml\\download_data.py
The files land in the Hugging Face cache (HF_HOME, on D:) and are copied to
ml/data/dreaddit/{train,test}.parquet.
"""

import shutil
from pathlib import Path

from huggingface_hub import hf_hub_download

REPO = "andreagasparini/dreaddit"  # the original train / test split as parquet
DATA = Path(__file__).resolve().parent / "data" / "dreaddit"


def main() -> None:
    DATA.mkdir(parents=True, exist_ok=True)
    for split in ("train", "test"):
        src = hf_hub_download(REPO, f"data/{split}-00000-of-00001.parquet", repo_type="dataset")
        dst = DATA / f"{split}.parquet"
        shutil.copyfile(src, dst)
        print(f"{split}: {dst}")


if __name__ == "__main__":
    main()
