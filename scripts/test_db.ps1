# Tests the SQL migrations, RLS, the question seed and the M1 API on a
# throwaway Postgres 17 container. Needs Docker Desktop running. From the repo root:
#   powershell -ExecutionPolicy Bypass -File scripts\test_db.ps1
# Nothing touches the real Supabase project. The container is removed at the end.

$ErrorActionPreference = "Stop"
# One BLAS thread: numpy's OpenBLAS otherwise fails to allocate on a laptop
# with little free memory ("Memory allocation still failed").
$env:OPENBLAS_NUM_THREADS = "1"
$env:OMP_NUM_THREADS = "1"
$name = "mindease-dbtest"
# Another port with MINDEASE_TEST_DB_PORT (Windows sometimes reserves 54328-54427).
$port = if ($env:MINDEASE_TEST_DB_PORT) { $env:MINDEASE_TEST_DB_PORT } else { 54329 }
$root = Split-Path -Parent $PSScriptRoot
$python = Join-Path $root "backend\.venv\Scripts\python.exe"

docker rm -f $name 2>$null | Out-Null
docker run -d --name $name -p "${port}:5432" -e POSTGRES_PASSWORD=test `
    -v "${root}\supabase:/sql:ro" postgres:17 | Out-Null

try {
    Write-Host "Waiting for Postgres..."
    for ($i = 0; $i -lt 30; $i++) {
        docker exec $name pg_isready -U postgres -q 2>$null
        if ($LASTEXITCODE -eq 0) { break }
        Start-Sleep -Seconds 1
    }
    Start-Sleep -Seconds 2

    function Invoke-Sql($file) {
        Write-Host "--> $file"
        docker exec $name psql -U postgres -v ON_ERROR_STOP=1 -q -f $file
        if ($LASTEXITCODE -ne 0) { throw "FAILED: $file" }
    }

    Invoke-Sql "/sql/tests/supabase_shim.sql"
    Get-ChildItem "$root\supabase\migrations\*.sql" | Sort-Object Name | ForEach-Object {
        Invoke-Sql "/sql/migrations/$($_.Name)"
    }
    # Before the seed: this test uses its own 2 questions and rolls back.
    Invoke-Sql "/sql/tests/checkin_rls_test.sql"

    $admin = "postgresql://postgres:test@localhost:${port}/postgres"
    Write-Host "--> question bank from CSV (scripts/load_questions.py --apply)"
    & $python "$root\scripts\load_questions.py" --apply --database-url $admin
    if ($LASTEXITCODE -ne 0) { throw "FAILED: load_questions.py" }
    Invoke-Sql "/sql/seed_content.sql"
    # Phase 3 RLS checks (habits, results, content, consent, booking, notes, admin).
    Invoke-Sql "/sql/tests/phase3_rls_test.sql"

    # The backend logs in as mindease_api, exactly like on Supabase.
    docker exec $name psql -U postgres -q -c "alter role mindease_api with password 'test'"

    Write-Host "--> pytest tests/db (M1 API on the real database)"
    $env:TEST_DATABASE_URL = "postgresql+asyncpg://mindease_api:test@localhost:${port}/postgres"
    $env:TEST_ADMIN_DATABASE_URL = $admin
    Push-Location "$root\backend"
    try {
        & $python -m pytest tests/db -q
        if ($LASTEXITCODE -ne 0) { throw "FAILED: pytest tests/db" }
    }
    finally {
        Pop-Location
        Remove-Item Env:TEST_DATABASE_URL, Env:TEST_ADMIN_DATABASE_URL -ErrorAction SilentlyContinue
    }
    Write-Host "OK: migrations, RLS checks, seeds and the database tests passed." -ForegroundColor Green
}
finally {
    docker rm -f $name | Out-Null
}
