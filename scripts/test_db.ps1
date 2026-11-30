# Tests the SQL migrations + RLS on a throwaway Postgres 17 container.
# Needs Docker Desktop running. Run from the repo root:
#   powershell -ExecutionPolicy Bypass -File scripts\test_db.ps1
# Nothing touches the real Supabase project.

$ErrorActionPreference = "Stop"
$name = "mindease-dbtest"
$root = Split-Path -Parent $PSScriptRoot

docker rm -f $name 2>$null | Out-Null
docker run -d --name $name -e POSTGRES_PASSWORD=test -v "${root}\supabase:/sql:ro" postgres:17 | Out-Null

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
    Invoke-Sql "/sql/tests/checkin_rls_test.sql"
    Write-Host "OK: migrations applied and all RLS checks passed." -ForegroundColor Green
}
finally {
    docker rm -f $name | Out-Null
}
