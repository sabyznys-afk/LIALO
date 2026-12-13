param(
    [switch]$InstallPythonDeps,
    [switch]$CreateEnvIfMissing,
    [switch]$FreshEnvCheck
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path

if ($InstallPythonDeps) {
    Write-Host "[SETUP MODE] Installing mandatory Python packages (Pillow, numpy) for $RepoRoot..."
    python -m pip install --upgrade Pillow numpy
    if ($LASTEXITCODE -ne 0) {
        Write-Error "pip install failed (exit $LASTEXITCODE). Ensure Python 3.10+ and pip are installed."
        exit $LASTEXITCODE
    }
} else {
    Write-Host "[VERIFY-ONLY MODE] Checking portable LIALO toolchain ($RepoRoot)."
    Write-Host "Tip: Pass -InstallPythonDeps to install Pillow & numpy, or -CreateEnvIfMissing to create a blank .env."
}

$EnvExample = Join-Path $PSScriptRoot ".env.example"
$LocalEnv = Join-Path $RepoRoot ".env"
if ($CreateEnvIfMissing -and (Test-Path $EnvExample) -and -not (Test-Path $LocalEnv)) {
    Copy-Item $EnvExample $LocalEnv
    Write-Host "Created local .env from .env.example (fill local overrides if needed; never commit .env)."
}

$VerifyScript = Join-Path $RepoRoot "tools\ai_toolchain\verification\verify_toolchain.py"
if (-not (Test-Path $VerifyScript)) {
    Write-Error "Missing verification script: $VerifyScript"
    exit 1
}

$VerifyArgs = @("--secret-scan")
if ($FreshEnvCheck) {
    $VerifyArgs += "--fresh-env"
}

python $VerifyScript @VerifyArgs
$code = $LASTEXITCODE
if ($code -ne 0) {
    Write-Error "Toolchain verification or secret scan failed (exit $code). Review actionable remediation steps above."
    exit $code
}
Write-Host "LIALO Portable Toolchain Ready."
exit 0
