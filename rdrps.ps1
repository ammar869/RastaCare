<#
.SYNOPSIS
  Start and test the RDRPS (Road Damage Reporting & Prioritization System) app.

.EXAMPLES
  .\rdrps.ps1                       # Run backend + Flutter tests, then start Flutter in Chrome
  .\rdrps.ps1 -Mode test            # Run backend (typecheck, lint, test) + Flutter tests
  .\rdrps.ps1 -Mode start           # Start Flutter app in Chrome
  .\rdrps.ps1 -Mode start -WithBackend  # Start backend dev server (new window) + Flutter in Chrome
  .\rdrps.ps1 -Mode backend         # Start only the TypeScript backend (npm run dev)
#>
[CmdletBinding()]
param(
  [ValidateSet('all', 'test', 'start', 'backend')]
  [string]$Mode = 'all',

  [string]$Device = 'chrome',

  [switch]$WithBackend,

  [switch]$SkipBackendTests
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot
$BackendDir = Join-Path $RepoRoot 'backend'
$MobileDir = Join-Path $RepoRoot 'mobile'

function Resolve-FlutterExe {
  $cmd = Get-Command flutter -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $fallback = 'C:\src\flutter\bin\flutter.bat'
  if (Test-Path $fallback) { return $fallback }
  throw "Flutter CLI not found in PATH or at $fallback."
}

function Invoke-Step {
  param(
    [string]$Title,
    [string]$WorkDir,
    [scriptblock]$Action
  )
  Write-Host "`n==> $Title" -ForegroundColor Cyan
  Push-Location $WorkDir
  try {
    & $Action
    if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) {
      throw "$Title failed with exit code $LASTEXITCODE."
    }
  } finally {
    Pop-Location
  }
}

function Test-BackendEnvReady {
  $envPath = Join-Path $BackendDir '.env'
  if (-not (Test-Path $envPath)) {
    Write-Warning "backend\.env not found. Backend live DB routes require backend\.env."
    return $false
  }
  $content = Get-Content $envPath -Raw
  if ($content -match '\[YOUR-DATABASE-PASSWORD\]') {
    Write-Warning "backend\.env still has [YOUR-DATABASE-PASSWORD] in DATABASE_URL. Replace it before starting the live backend."
    return $false
  }
  return $true
}

function Start-BackendWindow {
  if (-not (Test-BackendEnvReady)) {
    Write-Host "Skipping backend startup because DATABASE_URL is not configured." -ForegroundColor Yellow
    return
  }
  Write-Host "`n==> Starting TypeScript Backend in a new PowerShell window..." -ForegroundColor Cyan
  Start-Process powershell -ArgumentList @(
    '-NoExit',
    '-Command',
    "Set-Location '$BackendDir'; npm run dev"
  )
}

$FlutterExe = Resolve-FlutterExe

if ($Mode -eq 'test' -or $Mode -eq 'all') {
  if (-not $SkipBackendTests) {
    Invoke-Step -Title 'Backend: Typecheck, Lint & Unit Tests' -WorkDir $BackendDir -Action {
      npm run typecheck
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
      npm run lint
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
      npm test
    }
  }

  Invoke-Step -Title 'Mobile: Flutter Widget Tests' -WorkDir $MobileDir -Action {
    & $FlutterExe test
  }

  Write-Host "`nAll tests passed!" -ForegroundColor Green
}

if ($Mode -eq 'backend') {
  if (-not (Test-BackendEnvReady)) {
    exit 1
  }
  Invoke-Step -Title 'Starting TypeScript Backend (npm run dev)' -WorkDir $BackendDir -Action {
    npm run dev
  }
}

if ($Mode -eq 'start' -or $Mode -eq 'all') {
  if ($WithBackend) {
    Start-BackendWindow
  }
  Invoke-Step -Title "Starting Flutter App ($Device)" -WorkDir $MobileDir -Action {
    & $FlutterExe run -d $Device
  }
}
