# MindEase — DevOps Report

Branch: `devops` · Date: 2026-12-18 · Evidence: [`devops-evidence/`](devops-evidence/)

MindEase has a Flutter app (`app/`), a FastAPI backend (`backend/`) and Supabase
(login + PostgreSQL). This report covers the DevOps work done for the backend:
how it is packaged, started, monitored, deployed and described as code.

## Summary

| Tool | Result |
|---|---|
| Git / GitHub | Worked: all work on branch `devops`, pushed to GitHub |
| Docker | Worked: backend image builds and runs |
| Docker Compose | Worked: backend + Prometheus + Grafana with one command |
| Prometheus + Grafana | Worked: backend target UP, dashboard loaded |
| Ansible | Worked: playbook deploys the stack from WSL, `failed=0` |
| Terraform | Worked: backend container on port 8001, plan shows "No changes" |
| Jenkins | Partly: pipeline designed in `Jenkinsfile` (6 stages), **not executed**. The laptop disk was full. Planned on a cloud server in FYP-II |

Backend tests after all changes: **1344 passed, 75 skipped** (the 75 are database
tests that need the separate test database).

---

## 1. Git / GitHub

**What it does:** keeps every DevOps change on its own branch, so `main` stays safe.

**Files:** `.gitignore` (secrets, Terraform state and plan files are never committed).

**Commands:**
```
git checkout devops
git add -A
git commit -m "..."
git push origin devops
```

**Result:** worked. Branch `devops` is on GitHub. It is not merged into `main`.
No `.env`, `.env.supabase`, `*.tfstate` or `tfplan` file is tracked.

## 2. Docker

**What it does:** packs the backend (Python 3.12, FastAPI, ML libraries) into one
image that runs the same on any machine.

**Files:** `backend/Dockerfile`, `backend/.dockerignore`

**Command:** `docker build -t mindease-backend ./backend` (Compose runs it for you).

**Result:** worked. The image starts with `uvicorn app.main:app` on port 8000.
`.dockerignore` keeps `.env`, `.env.*`, `.venv` and caches out of the image, so
no secret is inside it (checked by listing `/app` in the container).

## 3. Docker Compose (containers)

**What it does:** starts the backend, Prometheus and Grafana together with one command.

**Files:** `docker-compose.yml`

**Commands:**
```
docker compose up -d --build        # build and start
docker compose up -d                # start without building
docker compose ps
```
To use the real Supabase project instead of the local dev database:
`$env:BACKEND_ENV=".env.supabase"; docker compose up -d`

**Result:** worked. Containers: `mindease-backend` (healthy), `mindease-prometheus`,
`mindease-grafana`. The backend gets its settings from `backend/.env` at run time
(never baked into the image). The optional admin portal (Flutter Web) is in the
`admin` profile: `docker compose --profile admin up -d --build`, after
`flutter build web -t lib/main_admin.dart --dart-define-from-file=env/admin.json`
in `app/`.

## 4. Prometheus + Grafana (monitoring)

**What it does:** Prometheus collects the backend's numbers (requests, status codes,
response times) every 5 seconds from `/metrics`. Grafana shows them on a dashboard.

**Files:** `monitoring/prometheus/` (scrape config), `monitoring/grafana/`
(data source + "MindEase Backend Monitoring" dashboard), and in the backend:
one `Instrumentator` line in `backend/app/main.py` plus
`prometheus-fastapi-instrumentator` in `backend/requirements.txt`.

**URLs:** http://localhost:8000/metrics · http://localhost:9090/targets ·
http://localhost:3000 (login `admin` / `mindease123`, local demo only)

**Result:** worked. Prometheus target `mindease-backend` is UP. Grafana database OK,
dashboard loaded. `/metrics` is a public route (recorded in `docs/DECISIONS.md`):
it shows only request counts and timings, no user data. The "no open doors"
test lists it explicitly.

## 5. Jenkins (CI/CD)

**What it does (designed):** on every change: checkout → load secrets → build
images → test → deploy → health check.

**Files:** `Jenkinsfile` (6 stages), `jenkins/Dockerfile` (Jenkins + Docker CLI +
plugins), `jenkins/docker-compose.yml`, `jenkins/casc.yaml` (Configuration as Code:
admin user, the `mindease-env` secret file, the `MindEase-Pipeline` job).

**Pipeline stages:**
1. Checkout: get the code from Git.
2. Load secrets: copy the backend `.env` from a Jenkins "Secret file" credential.
3. Build: `docker compose build`, tag the image with the build number.
4. Test: check that the app imports, then run the full pytest suite inside the new image.
5. Deploy: `docker compose up -d`.
6. Health check: call `/health` until it answers (up to 10 tries).

**Result: partly done. The pipeline was designed but not executed.** Building the
Jenkins image needs about 1–2 GB more on drive C:, and the laptop's C: drive
was full (0 GB free). Docker Desktop crashed during the build. The Jenkins setup
files were written but never run. Plan: run Jenkins on a cloud server in FYP-II.

**Later, to use GitHub instead of the local folder:** in Jenkins add a credential
of kind "Username with password" (GitHub username + a Personal Access Token from
GitHub → Settings → Developer settings → Tokens, id `github`). In `jenkins/casc.yaml`
change the job's `url('file:///repo')` to the GitHub URL and add
`credentials('github')` inside `remote { }`.

## 6. Ansible (deployment automation)

**What it does:** one playbook checks Docker, checks the secrets file exists,
builds and starts all containers, waits until the backend is healthy and shows
the running containers.

**Files:** `ansible/deploy.yml`, `ansible/inventory.ini`, `ansible/ansible.cfg`,
`ansible/setup-server.yml` (installs Docker on a new server, kept for FYP-II, not run).

**Commands (Ansible runs on Linux, so inside WSL Ubuntu):**
```
wsl -d Ubuntu-22.04
sudo apt install -y ansible
cd "/mnt/d/FYP 7th Semester/mindease/ansible"
ansible-playbook deploy.yml
```

**Result:** worked: `ok=7 changed=1 unreachable=0 failed=0 skipped=1`
(the skipped task is "stop if .env is missing"). Full output:
[`devops-evidence/ansible.txt`](devops-evidence/ansible.txt).

## 7. Terraform (Infrastructure as Code)

**What it does:** describes the backend's Docker network, image and container as
code, and creates them with one command. It uses the Docker provider on the laptop,
not a paid cloud.

**Files:** `terraform/main.tf`, `terraform/variables.tf`, `terraform/outputs.tf`

**Commands (in `terraform/`):**
```
terraform init
terraform plan
terraform apply -auto-approve
terraform destroy        # removes only what Terraform created
```

**Result:** worked: "Apply complete! Resources: 2 added" (the network was created
by the first attempt). Container `mindease-backend-tf` answers
`{"status":"ok"}` at http://localhost:8001/health. A later `terraform plan` says
"No changes". Evidence: [`devops-evidence/terraform.txt`](devops-evidence/terraform.txt).

---

## Problems we hit and how we fixed them

| Problem | Fix |
|---|---|
| The template files said `main:app`, but the app is `backend/app/main.py`. | `APP_MODULE=app.main:app` in Compose, Dockerfile, Jenkinsfile, Terraform. |
| `/health` already existed. | Reused it, no duplicate. |
| `/metrics` failed the "no open doors" test (only 3 public routes allowed). | Added `/metrics` to the public list openly (not hidden), decision in `docs/DECISIONS.md`. |
| `pip install` failed in Docker: `requirements.txt` had a `§` saved in the old Windows encoding (cp1252). Linux pip reads UTF-8. | Saved that one character as UTF-8. |
| PyAV (`av`, used by Whisper): pip picked a version with no ready Linux wheel and tried to build it from source (needs FFmpeg headers). | `pip install --only-binary=av` in the Dockerfile, so pip picks the newest version that has a wheel. |
| The Dockerfile used Python 3.11, but the project needs 3.12. | `FROM python:3.12-slim`. |
| `localhost` inside a container is the container itself, so the backend could not reach the dev database on the laptop (port 54330). | Compose rewrites `localhost`/`127.0.0.1` to `host.docker.internal` at start-up. The `.env` files are not changed. Terraform does the same with `replace()` plus a `host.docker.internal` host entry. |
| Dev login turned off in Docker: dev tools only allowed the host `localhost`. | Also allow `host.docker.internal` (one line in `app/modules/dev/router.py`). |
| Terraform's Docker provider (legacy builder) failed on Windows: "invalid deflate data". | Use the buildx builder (`builder = "default"`) with full paths to the context and Dockerfile. |
| Ansible ignored `ansible.cfg` (and so the inventory): Windows drives in WSL (`/mnt/d`) are "world writable". | The playbook targets `mindease_servers:localhost`, so it runs on the laptop anyway. |
| Docker Desktop crashed during builds ("input/output error", "unable to start"). Drive C: had 0 GB free, because Docker's disk file lives on C:. | Deleted 8 old Flutter temp folders (`%TEMP%\flutter_tools.*` from 9–10 Dec, ~4.9 GB, recreated by Flutter when needed), ran `docker builder prune -f` (build cache only, 1.3 GB), restarted Docker Desktop, restarted `mindease-devdb` (Postgres recovered normally). Jenkins skipped. |
| Secrets could leak into the image or Git. | `.dockerignore` and `.gitignore` cover `.env`, `.env.*`, `*.tfstate`, `tfplan`; checked before every commit. Terraform plan output was only shown as summary lines because the full plan prints env values. |

## What we did not do and why

- **Flutter mobile app not containerised:** it runs on an Android phone, not on a server.
- **Supabase not containerised:** it is a managed database service (login + PostgreSQL); the backend connects to it.
- **No real AWS / cloud:** costs money. Terraform uses the Docker provider locally, and the same code style works with a cloud provider later.
- **Ansible `setup-server.yml` not run:** it installs Docker on a new cloud server, kept for FYP-II.
- **Jenkins pipeline not executed:** laptop disk full (see above). Planned on a cloud server in FYP-II.
- **Jenkins does not build the Android APK:** the Android SDK image is very heavy.
- **ML model files are not in Git** (project rule). An image built from Git (for example by Jenkins) has no diary model: the diary score is then missing and its tests are skipped. Images built on the laptop include it.

## Screenshots to take

- [ ] GitHub: branch `devops` with the DevOps files.
- [ ] `docker compose ps` (and Docker Desktop → Containers).
- [ ] http://localhost:8000/health and http://localhost:8000/metrics
- [ ] http://localhost:9090/targets: `mindease-backend` UP.
- [ ] http://localhost:3000: Grafana → Dashboards → "MindEase Backend Monitoring".
- [ ] WSL: `ansible-playbook deploy.yml` → PLAY RECAP with `failed=0`.
- [ ] `terraform state list`, `terraform output`, http://localhost:8001/health.
- [ ] `Jenkinsfile` open in the editor (6 stages), as the designed pipeline.
- [ ] `cd backend && pytest`: 1344 passed.

After the screenshots: `cd terraform && terraform destroy` removes the Terraform
container (port 8001).
