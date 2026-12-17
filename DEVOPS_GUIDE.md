# MindEase DevOps Project - Step by Step Guide (Windows)

**Rule #1:** Pehle `devops` branch banao. Agar kuch bhi ghalat hua to `main` safe rahega.

Ports jo use honge:

| Cheez | Address |
|---|---|
| Backend (Docker) | http://localhost:8000/health |
| Prometheus | http://localhost:9090 |
| Grafana | http://localhost:3000 (admin / mindease123) |
| Jenkins | http://localhost:8080 |
| Backend (Terraform wala) | http://localhost:8001/health |
| Admin web (optional) | http://localhost:8081 |

---

## STEP 0 - Safe branch (2 min)

VS Code terminal (PowerShell) mein project folder ke andar:

```powershell
cd "D:\FYP 7th Semester\mindease"
git checkout main
git pull
git checkout -b devops
```

Jo backend `uvicorn` pehle se chal raha ho, use band kar do (Ctrl+C), warna port 8000 busy hoga.

## STEP 1 - Files copy karo (5 min)

Zip ki files project ke **root** mein is tarah rakho:

```
mindease/
├── backend/              <- yahan Dockerfile + .dockerignore daalo
├── docker-compose.yml
├── Jenkinsfile
├── monitoring/
├── jenkins/
├── ansible/
└── terraform/
```

Agar backend folder ka naam `backend` nahi hai (jaise `server` ya `api`), to `docker-compose.yml` mein `./backend` aur `terraform/main.tf` mein `../backend` change kar do.

**Backend mein sirf 2 changes** (dekho `backend/ADD_TO_main.py.txt`):
1. `requirements.txt` mein add: `prometheus-fastapi-instrumentator`
2. `main.py` mein Instrumentator ki 1 line aur `/health` endpoint

**Main file check karo:** agar app `main.py` mein `app = FastAPI()` hai to `main:app` sahi hai. Agar `app/main.py` mein hai to `docker-compose.yml`, `Jenkinsfile`, `terraform/variables.tf` teeno mein `app.main:app` likh do.

`.gitignore` mein `ADD_TO_.gitignore.txt` ki lines paste karo.

> Ye sab Claude Code se bhi karwa sakte ho: `CLAUDE_CODE_PROMPT.txt` copy karke VS Code mein Claude Code ko de do.

## STEP 2 - Docker + Containers (10 min)

Docker Desktop open karo (whale icon green ho). Phir:

```powershell
docker compose up -d --build
docker ps
```

Check karo:
- http://localhost:8000/health  -> `{"status":"ok"}`
- http://localhost:8000/docs    -> FastAPI docs
- Phone app ko pehle ki tarah chalao. Wo laptop ke IP:8000 par hi connect hogi. Check-in karke dekho.

📸 Screenshots: `docker ps`, `docker images`, browser mein /health.

Masla ho to: `docker compose logs backend`

## STEP 3 - Grafana Monitoring (5 min)

Step 2 mein ye bhi start ho chuka hai.
1. http://localhost:9090/targets  -> `mindease-backend` **UP** hona chahiye
2. http://localhost:3000 -> login `admin` / `mindease123`
3. Dashboards -> MindEase -> **MindEase Backend Monitoring**
4. Phone se 2-3 check-ins karo ya /docs se APIs hit karo, graphs live chalenge

📸 Screenshots: Prometheus targets, Grafana dashboard with graphs.

## STEP 4 - GitHub push (3 min)

```powershell
git add .
git commit -m "DevOps: Docker, Compose, Prometheus/Grafana, Jenkins, Ansible, Terraform"
git push -u origin devops
```

`.env` push nahi honi chahiye. `git status` mein dikhe to `.gitignore` check karo.

📸 Screenshot: GitHub par `devops` branch with files.

## STEP 5 - Jenkins CI/CD (20-30 min)

```powershell
cd jenkins
docker compose up -d --build
docker exec mindease-jenkins cat /var/jenkins_home/secrets/initialAdminPassword
cd ..
```

1. http://localhost:8080 -> password paste karo -> **Install suggested plugins** -> admin user banao
2. **Credentials** (Manage Jenkins -> Credentials -> System -> Global -> Add):
   - **Kind: Secret file**, file = `backend\.env`, **ID = `mindease-env`**
   - **Kind: Username with password**: GitHub username + **Personal Access Token** (GitHub -> Settings -> Developer settings -> Tokens), ID = `github`
3. **New Item** -> name `MindEase-Pipeline` -> **Pipeline** -> OK
4. Pipeline section: **Pipeline script from SCM** -> Git -> repo URL -> credentials `github` -> Branch `*/devops` -> Script Path `Jenkinsfile` -> Save
5. **Build Now**

Saare 6 stages green honge: Checkout -> Secrets -> Build -> Test -> Deploy -> Health Check.

📸 Screenshots: Stage View (green), Console Output ka end ("deployed successfully").

## STEP 6 - Ansible (15 min, WSL mein)

Ansible Windows par nahi chalta, isliye WSL (Ubuntu) use karna hai:

```powershell
wsl --install -d Ubuntu      # sirf agar WSL pehle se nahi hai (restart lagega)
```

Docker Desktop -> Settings -> Resources -> **WSL Integration** -> Ubuntu ON.

Ubuntu terminal mein:

```bash
sudo apt update && sudo apt install -y ansible
cd "/mnt/d/FYP 7th Semester/mindease/ansible"
ansible-playbook deploy.yml
```

`/mnt/d` world-writable hota hai, is liye Ansible "ignoring it as an ansible.cfg source" warning deta hai - ye normal hai, playbook phir bhi localhost par chalta hai. Warning se bachna ho to: `ANSIBLE_CONFIG=./ansible.cfg ansible-playbook deploy.yml`.

Output mein saare tasks `ok`/`changed` aayenge aur end mein health `{"status":"ok"}`.

> `setup-server.yml` abhi run NAHI karna. Wo naye cloud server par Docker install karne ke liye hai (FYP-II). Presentation mein sirf dikhana hai.

📸 Screenshot: PLAY RECAP (failed=0).

## STEP 7 - Terraform (10 min)

```powershell
winget install Hashicorp.Terraform
# terminal band karke dobara kholo
cd terraform
terraform init
terraform plan
terraform apply      # "yes" likho
```

http://localhost:8001/health -> `{"status":"ok"}`. Ye wala backend Terraform ne **code se** banaya hai.

Demo ke baad: `terraform destroy`

> Note: agar `.env` mein values quotes mein hain (`KEY="abc"`), to quotes hata do.

📸 Screenshots: `terraform plan`, `terraform apply` "Apply complete!", `docker ps` mein `mindease-backend-tf`.

## STEP 8 - Band karna / dobara chalana

```powershell
docker compose down          # sab band (data safe)
docker compose up -d         # dobara start
```

---

## Agar time kam ho to priority

1. Docker + Compose ✅ (zaroori)
2. Grafana ✅ (sab se impressive demo)
3. Git/GitHub ✅ (pehle se hai)
4. Jenkins
5. Terraform
6. Ansible

## Kya NAHI kiya aur kyun (presentation ke liye)

- **Flutter mobile app container mein nahi**: wo phone par chalti hai, server par nahi. Containers server-side ke liye hote hain.
- **Supabase containerize nahi kiya**: wo already managed cloud database (DBaaS) hai. Backup aur scaling Supabase khud karta hai.
- **Terraform real cloud (AWS) par nahi**: account ke liye card aur cost lagti. Isliye Docker provider se local infrastructure banaya. Concept same hai, sirf provider alag. Cloud deployment FYP-II mein hoga.
- **Ansible real server par nahi**: abhi server nahi hai. Deploy playbook laptop (localhost) par chalaya. Server setup playbook ready hai FYP-II ke liye.
- **Jenkins mein APK build nahi**: Android SDK image bohat heavy hai (kai GB). Pipeline backend ke liye hai.
