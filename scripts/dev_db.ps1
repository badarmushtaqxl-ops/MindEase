# Local DEVELOPMENT database (until the Supabase project is ready).
# A Postgres 17 container that keeps its data, with our migrations, the
# 60 questions, one dev student and two dev counselors. Needs Docker Desktop. From the repo root:
#   powershell -ExecutionPolicy Bypass -File scripts\dev_db.ps1          # start (create on first run)
#   powershell -ExecutionPolicy Bypass -File scripts\dev_db.ps1 -Reset   # wipe and rebuild
# New migrations are applied on every start (tracked in public.dev_migrations).
# Then: backend\.venv\Scripts\python scripts\dev_token.py   (token for the app)
# Local only — never the real Supabase project.

param([switch]$Reset)

$ErrorActionPreference = "Stop"
$name = "mindease-devdb"
$volume = "mindease-devdb-data"
$port = 54330
$root = Split-Path -Parent $PSScriptRoot
$python = Join-Path $root "backend\.venv\Scripts\python.exe"
$devStudent = "d0000000-0000-4000-8000-000000000001"

if ($Reset) {
    docker rm -f $name 2>$null | Out-Null
    docker volume rm $volume 2>$null | Out-Null
}

$exists = docker ps -a --filter "name=^${name}$" --format "{{.Names}}"
if ($exists) {
    docker start $name | Out-Null
    $fresh = $false
} else {
    docker run -d --name $name -p "${port}:5432" -e POSTGRES_PASSWORD=dev `
        -v "${volume}:/var/lib/postgresql/data" -v "${root}\supabase:/sql:ro" postgres:17 | Out-Null
    $fresh = $true
}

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

function Invoke-Psql($sql) {
    $out = docker exec $name psql -U postgres -tA -v ON_ERROR_STOP=1 -c $sql
    if ($LASTEXITCODE -ne 0) { throw "FAILED: $sql" }
    return $out
}

if ($fresh) {
    Invoke-Sql "/sql/tests/supabase_shim.sql"
}
# Migrations are tracked in public.dev_migrations, so new ones are applied on
# the next start WITHOUT wiping the data.
Invoke-Psql "create table if not exists public.dev_migrations (name text primary key, applied_at timestamptz not null default now())" | Out-Null
$tracked = Invoke-Psql "select count(*) from public.dev_migrations"
$hasApp = Invoke-Psql "select to_regclass('app.users') is not null"
if (-not $fresh -and $tracked -eq "0" -and $hasApp -eq "t") {
    throw "This dev database was made before migrations were tracked: insert the names of the migrations it already has into public.dev_migrations, or run once with -Reset (wipes it)."
}
$applied = @(Invoke-Psql "select name from public.dev_migrations")
Get-ChildItem "$root\supabase\migrations\*.sql" | Sort-Object Name | ForEach-Object {
    if ($applied -notcontains $_.Name) {
        Invoke-Sql "/sql/migrations/$($_.Name)"
        Invoke-Psql "insert into public.dev_migrations (name) values ('$($_.Name)')" | Out-Null
    }
}
if ($fresh) {
    docker exec $name psql -U postgres -q -c "alter role mindease_api with password 'dev'"
    docker exec $name psql -U postgres -q -c "insert into auth.users (id) values ('$devStudent'); insert into app.users (id, role, full_name) values ('$devStudent', 'student', 'Dev Student');"
}

# The question bank is re-applied every time (picks up CSV edits).
& $python "$root\scripts\load_questions.py" --apply --database-url "postgresql://postgres:dev@localhost:${port}/postgres"
if ($LASTEXITCODE -ne 0) { throw "FAILED: load_questions.py" }
# Starter content (M6), safe to run again.
Invoke-Sql "/sql/seed_content.sql"
# Our own thumbnail pictures for items that have none (safe to run again).
& $python "$root\scripts\content_thumbnails.py" --database-url "postgresql://postgres:dev@localhost:${port}/postgres"
if ($LASTEXITCODE -ne 0) { throw "FAILED: content_thumbnails.py" }
# Two dev counselors (one verified, one waiting), safe to run again.
& $python "$root\scripts\seed_dev_accounts.py" --database-url "postgresql+asyncpg://postgres:dev@localhost:${port}/postgres"
if ($LASTEXITCODE -ne 0) { throw "FAILED: seed_dev_accounts.py" }

$envFile = Join-Path $root "backend\.env"
$lines = @(
    "APP_ENV=dev",
    "SUPABASE_URL=http://localhost:54321",
    "SUPABASE_JWT_SECRET=local-dev-only-$([guid]::NewGuid().ToString('N'))",
    "DATABASE_URL=postgresql+asyncpg://mindease_api:dev@localhost:${port}/postgres",
    "DEV_ADMIN_DATABASE_URL=postgresql+asyncpg://postgres:dev@localhost:${port}/postgres",
    # Demo mode: only 5 made-up students, so the admin sees groups from 1
    # (the real rule is 5; allowed only with APP_ENV=dev). DECISIONS 2026-12-07.
    "ADMIN_MIN_GROUP_SIZE=1"
)
if (-not (Test-Path $envFile)) {
    # UTF-8 WITHOUT BOM (a BOM would hide the first setting from the backend).
    [IO.File]::WriteAllLines($envFile, $lines, (New-Object Text.UTF8Encoding $false))
    Write-Host "Created backend\.env for the local dev database." -ForegroundColor Green
} else {
    # The demo group size is the one line added to an existing dev .env.
    if (-not (Select-String -Path $envFile -Pattern '^ADMIN_MIN_GROUP_SIZE=' -Quiet)) {
        Add-Content -Path $envFile -Value "ADMIN_MIN_GROUP_SIZE=1" -Encoding utf8
        Write-Host "Added ADMIN_MIN_GROUP_SIZE=1 (demo mode) to backend\.env." -ForegroundColor Green
    }
    Write-Host "backend\.env already exists - for the local dev database it needs:" -ForegroundColor Yellow
    $lines | ForEach-Object { Write-Host "  $_" }
    Write-Host "  (SUPABASE_JWT_SECRET: any long random text, local only)"
}
Write-Host "Dev database ready on localhost:${port}. Dev student id: $devStudent" -ForegroundColor Green
