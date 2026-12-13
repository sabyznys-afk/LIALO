param(
    [switch]$CreateEnvIfMissing
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
Write-Host "LIALO Toolchain Setup & Check ($RepoRoot)"

$EnvExample = Join-Path $PSScriptRoot ".env.example"
$LocalEnv = Join-Path $RepoRoot ".env"
if ($CreateEnvIfMissing -and (Test-Path $EnvExample) -and -not (Test-Path $LocalEnv)) {
    Copy-Item $EnvExample $LocalEnv
    Write-Host "Created local .env from .env.example (fill local paths; never commit .env)."
}

$VerifyScript = Join-Path $RepoRoot "tools\ai_toolchain\verification\verify_toolchain.py"
if (-not (Test-Path $VerifyScript)) {
    Write-Error "Missing verification script: $VerifyScript"
    exit 1
}

python $VerifyScript --secret-scan
$code = $LASTEXITCODE
if ($code -ne 0) {
    Write-Error "Toolchain verification or secret scan failed (exit $code)."
    exit $code
}
Write-Host "LIALO AI Toolchain Ready."
exit 0
