#
# install.ps1 - Claude Code installer for Windows
#
# Run with the one-liner (PowerShell):
#   irm https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.ps1 | iex
#
# Installs: Git + Node.js LTS (via winget) -> Claude Code (native installer).
# Optionally installs the Claude Desktop GUI app (opt-in, see below).
# Ensures git, node, npm and claude are on PATH for new terminals.
# Idempotent and non-interactive: safe to re-run; never prompts.
#
# Dry run (prints what it WOULD do, changes nothing):
#   $env:DRY_RUN=1; irm <url>/install.ps1 | iex
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -DryRun
#   & ([scriptblock]::Create((irm <url>/install.ps1))) -DryRun
#
# Also install the Claude Desktop app:
#   $env:INSTALL_DESKTOP=1; irm <url>/install.ps1 | iex
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Desktop
#   & ([scriptblock]::Create((irm <url>/install.ps1))) -Desktop

param(
    [switch]$DryRun,
    [switch]$Desktop
)

$ErrorActionPreference = 'Stop'

# CLI switches work alongside the env vars (env vars suit the irm | iex pipe).
$DryRun         = $DryRun.IsPresent  -or ($env:DRY_RUN -eq '1')
$InstallDesktop = $Desktop.IsPresent -or ($env:INSTALL_DESKTOP -eq '1')

function Write-Step { param($m) Write-Host "`n$m" -ForegroundColor Cyan }
function Write-Info { param($m) Write-Host "==> $m" -ForegroundColor Green }
function Write-Warn { param($m) Write-Host "!!  $m" -ForegroundColor Yellow }
function Write-Err  { param($m) Write-Host "xx  $m" -ForegroundColor Red }

function Test-Command { param($name) [bool](Get-Command $name -ErrorAction SilentlyContinue) }

# Run a command string, or just print it in dry-run mode.
function Invoke-Step {
    param([string]$Command)
    if ($DryRun) {
        Write-Host "  [dry-run] $Command" -ForegroundColor Yellow
    } else {
        Invoke-Expression $Command
    }
}

if ($DryRun) {
    Write-Warn "DRY RUN — no changes will be made. Mutating commands are printed, not executed."
}

Write-Info "Starting Claude Code setup for Windows."

# ----- OS version + arch (Claude Code needs Windows 10 1809+; both archs OK) ----
$osVersion = [Environment]::OSVersion.Version
$arch      = $env:PROCESSOR_ARCHITECTURE
Write-Info "Detected Windows $($osVersion.Major).$($osVersion.Minor) build $($osVersion.Build) on $arch."
if ($osVersion.Build -lt 17763) {
    Write-Warn "Claude Code recommends Windows 10 build 17763 (1809) or newer. Install may fail on older builds."
}

# ----- 1. Preflight: winget ----------------------------------------------------
Write-Step "[1/6] Checking prerequisites (winget)"
if (-not (Test-Command winget)) {
    Write-Err "'winget' was not found on this PC (it may be old Windows or blocked by policy)."
    Write-Err "Please install these manually, then re-run this script:"
    Write-Err "  - Node.js (LTS): https://nodejs.org/en/download"
    Write-Err "  - Git:           https://git-scm.com/download/win"
    Write-Err "  - Claude Code:   irm https://claude.ai/install.ps1 | iex"
    exit 1
}
Write-Info "winget found."

$wingetArgs = '--silent --accept-package-agreements --accept-source-agreements --source winget'

# ----- 2. Git ------------------------------------------------------------------
Write-Step "[2/6] Git"
if (Test-Command git) {
    Write-Info "Git already installed: $(git --version)"
} else {
    Write-Info "Installing Git via winget..."
    Invoke-Step "winget install --id Git.Git -e $wingetArgs"
}

# ----- 3. Node.js --------------------------------------------------------------
Write-Step "[3/6] Node.js"
if (Test-Command node) {
    Write-Info "Node.js already installed: $(node --version)"
} else {
    Write-Info "Installing Node.js LTS via winget..."
    Invoke-Step "winget install --id OpenJS.NodeJS.LTS -e $wingetArgs"
}

# ----- 4. Claude Code (native installer) ---------------------------------------
Write-Step "[4/6] Claude Code"
if (Test-Command claude) {
    Write-Info "Claude Code already installed."
} else {
    Write-Info "Installing Claude Code (native installer)..."
    Invoke-Step "Invoke-Expression (Invoke-RestMethod https://claude.ai/install.ps1)"
}

# ----- 5. PATH persistence -----------------------------------------------------
Write-Step "[5/6] PATH setup"

function Add-ToUserPath {
    param([string]$Dir)
    if ([string]::IsNullOrWhiteSpace($Dir)) { return }
    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($null -eq $current) { $current = '' }
    $parts = $current.Split(';') | Where-Object { $_ -ne '' }
    if ($parts -contains $Dir) {
        Write-Info "Already on PATH: $Dir"
        return
    }
    if ($DryRun) {
        Write-Host "  [dry-run] would add to user PATH: $Dir" -ForegroundColor Yellow
        return
    }
    $new = if ($current.TrimEnd(';') -eq '') { $Dir } else { $current.TrimEnd(';') + ';' + $Dir }
    [Environment]::SetEnvironmentVariable('Path', $new, 'User')
    Write-Info "Added to PATH: $Dir"
    # Refresh current session too, so the verify step below works immediately.
    $env:Path = $env:Path.TrimEnd(';') + ';' + $Dir
}

# Claude native installer location.
Add-ToUserPath (Join-Path $env:USERPROFILE '.local\bin')

# npm global prefix (where 'npm install -g' puts binaries).
if (Test-Command npm) {
    try {
        $npmPrefix = (npm config get prefix 2>$null).Trim()
        if ($npmPrefix -and (Test-Path $npmPrefix)) { Add-ToUserPath $npmPrefix }
    } catch { Write-Warn "Could not determine npm global prefix (skipping)." }
}

# winget puts Git/Node on the machine PATH itself; pull the latest machine + user
# PATH into this session so the verify step can find freshly installed tools.
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$userPath    = [Environment]::GetEnvironmentVariable('Path', 'User')
$env:Path    = ($machinePath, $userPath, $env:Path -join ';')

# ----- 6. Claude Desktop (opt-in) ----------------------------------------------
Write-Step "[6/6] Claude Desktop"
if (-not $InstallDesktop) {
    Write-Info "Skipping Claude Desktop (set `$env:INSTALL_DESKTOP=1 or pass -Desktop to install)."
} elseif (Test-Path (Join-Path $env:LOCALAPPDATA 'AnthropicClaude')) {
    Write-Info "Claude Desktop already installed."
} else {
    Write-Info "Installing Claude Desktop via winget..."
    Invoke-Step "winget install --id Anthropic.Claude -e $wingetArgs"
}

# ----- verify ------------------------------------------------------------------
Write-Step "Verifying installation"
$ok = $true
foreach ($tool in 'git','node','npm','claude') {
    if (Test-Command $tool) {
        $ver = (& $tool --version 2>&1 | Select-Object -First 1)
        Write-Host ("  [ok] {0,-7} {1}" -f $tool, $ver) -ForegroundColor Green
    } else {
        Write-Host ("  [--] {0,-7} not found on PATH yet" -f $tool) -ForegroundColor Red
        $ok = $false
    }
}

if ((-not $DryRun) -and (Test-Command claude)) {
    Write-Step "Running 'claude doctor'"
    try { claude doctor } catch { Write-Warn "'claude doctor' reported issues - usually harmless on a fresh install." }
}

# ----- next steps --------------------------------------------------------------
Write-Step "Done!"
if ($DryRun) {
    Write-Warn "DRY RUN complete - nothing was installed or changed."
    exit 0
}
if (-not $ok) {
    Write-Warn "Some tools weren't on PATH yet. Close this window and open a NEW PowerShell window."
}
Write-Host @"

Next step:
  1. Close this window and open a new PowerShell window.
  2. Type:  claude
  3. The first time, it will ask you to sign in - follow the on-screen prompt.

"@
