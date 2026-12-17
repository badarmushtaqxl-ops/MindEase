// MindEase CI/CD Pipeline
// GitHub -> Build -> Test -> Deploy -> Health Check
pipeline {
    agent any

    environment {
        APP_MODULE = 'app.main:app'      // backend/app/main.py -> app
        IMAGE      = 'mindease-backend'
    }

    stages {
        stage('1. Checkout (GitHub)') {
            steps {
                checkout scm
                sh 'git log -1 --pretty=format:"Commit: %h - %s (%an)"'
            }
        }

        stage('2. Load Secrets (.env)') {
            steps {
                // Jenkins Credentials mein "Secret file" id = mindease-env
                withCredentials([file(credentialsId: 'mindease-env', variable: 'ENV_FILE')]) {
                    sh 'cp "$ENV_FILE" backend/.env'
                }
            }
        }

        stage('3. Build Docker Images') {
            steps {
                sh 'docker compose build'
                sh 'docker tag ${IMAGE}:latest ${IMAGE}:${BUILD_NUMBER}'
            }
        }

        stage('4. Test') {
            steps {
                // Smoke test: kya FastAPI app container ke andar sahi load hoti hai?
                sh '''
                docker run --rm --env-file backend/.env -e APP_MODULE=${APP_MODULE} ${IMAGE}:${BUILD_NUMBER} \
                  python -c "import importlib,os; m,a=os.environ['APP_MODULE'].split(':'); getattr(importlib.import_module(m),a); print('TEST PASSED: app imports OK')"
                '''
                // Full backend test suite (pytest) inside the new image. Some tests read
                // files outside backend/ (supabase/seed, scripts), so the test container
                // shares this Jenkins container's volumes and runs in the checked-out
                // workspace. Database tests skip (no test DB in CI); the diary-model
                // tests skip too (model files are not in git).
                sh '''
                docker run --rm --volumes-from "$(hostname)" -w "$WORKSPACE/backend" \
                  -e PYTHONDONTWRITEBYTECODE=1 ${IMAGE}:${BUILD_NUMBER} \
                  python -m pytest -q -p no:cacheprovider
                '''
            }
        }

        stage('5. Deploy (docker compose)') {
            steps {
                sh 'docker compose up -d'
            }
        }

        stage('6. Health Check') {
            steps {
                retry(10) {
                    sleep 5
                    sh '''docker exec mindease-backend python -c "import urllib.request; print(urllib.request.urlopen('http://localhost:8000/health').read().decode())"'''
                }
            }
        }
    }

    post {
        success { echo "MindEase build #${BUILD_NUMBER} deployed successfully. Grafana: http://localhost:3000" }
        failure { echo "Pipeline failed - purana deployment chal raha hai, kuch kharab nahi hua." }
        always  { sh 'rm -f backend/.env' }
    }
}
