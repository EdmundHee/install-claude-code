#!/usr/bin/env bash
#
# install.sh — Claude Code installer for macOS
#
# Run with the one-liner:
#   curl -fsSL https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.sh | bash
#
# Installs: Homebrew (if missing) -> Node.js + Git (via Homebrew) -> Claude Code (native installer).
# Optionally installs the Claude Desktop GUI app (opt-in, see below).
# Ensures brew, node, npm, git and claude are on PATH for new terminals.
# Idempotent and non-interactive: safe to re-run; never prompts on stdin.
#
# Requires macOS 13.0 (Ventura) or newer.
#
# Dry run (prints what it WOULD do, changes nothing):
#   DRY_RUN=1 bash install.sh
#   bash install.sh --dry-run
#   curl -fsSL <url>/install.sh | bash -s -- --dry-run
#
# Also install the Claude Desktop app:
#   INSTALL_DESKTOP=1 bash install.sh
#   bash install.sh --desktop
#   curl -fsSL <url>/install.sh | bash -s -- --desktop

set -euo pipefail

DRY_RUN="${DRY_RUN:-0}"
INSTALL_DESKTOP="${INSTALL_DESKTOP:-0}"

# CLI flags (work alongside the env vars above, friendlier for curl | bash).
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --desktop) INSTALL_DESKTOP=1 ;;
    *) ;;
  esac
done

# ----- pretty output -----------------------------------------------------------
BOLD=$'\033[1m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; RESET=$'\033[0m'
info()  { printf '%s==>%s %s\n' "$BOLD$GREEN" "$RESET" "$1"; }
warn()  { printf '%s!!%s  %s\n' "$BOLD$YELLOW" "$RESET" "$1"; }
err()   { printf '%sxx%s  %s\n' "$BOLD$RED" "$RESET" "$1" >&2; }
step()  { printf '\n%s%s%s\n' "$BOLD" "$1" "$RESET"; }

# Run a command, or just print it in dry-run mode. Argument is a single string
# (so it can include pipes); executed with eval when not dry-running.
run() {
  if [ "$DRY_RUN" = "1" ]; then
    printf '  %s[dry-run]%s %s\n' "$YELLOW" "$RESET" "$1"
  else
    eval "$1"
  fi
}

if [ "$DRY_RUN" = "1" ]; then
  warn "DRY RUN — no changes will be made. Mutating commands are printed, not executed."
fi

# ----- 0. root guard -----------------------------------------------------------
if [ "${EUID:-$(id -u)}" -eq 0 ]; then
  err "Do not run this installer as root or with sudo."
  err "Homebrew refuses to run as root. Re-run as your normal user:"
  err "  curl -fsSL https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.sh | bash"
  exit 1
fi

if [ "$(uname -s)" != "Darwin" ]; then
  err "This script is for macOS. Detected: $(uname -s)."
  exit 1
fi

# ----- macOS version gate (Claude Code requires macOS 13.0+) --------------------
MACOS_VERSION="$(sw_vers -productVersion 2>/dev/null || echo 0)"
MACOS_MAJOR="$(printf '%s' "$MACOS_VERSION" | cut -d. -f1)"
if [ "${MACOS_MAJOR:-0}" -lt 13 ]; then
  err "Claude Code requires macOS 13.0 (Ventura) or newer."
  err "Detected macOS $MACOS_VERSION. Please update macOS, then re-run this installer."
  exit 1
fi

# ----- chip (informational only — both architectures are supported) ------------
case "$(uname -m)" in
  arm64)  CHIP="Apple Silicon (arm64)" ;;
  x86_64) CHIP="Intel (x86_64)" ;;
  *)      CHIP="$(uname -m)" ;;
esac

info "Starting Claude Code setup for macOS $MACOS_VERSION on $CHIP."

# ----- 1. Homebrew -------------------------------------------------------------
step "[1/6] Homebrew"
if command -v brew >/dev/null 2>&1; then
  info "Homebrew already installed: $(command -v brew)"
else
  info "Installing Homebrew..."
  run 'NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
fi

# Resolve brew location (Apple Silicon vs Intel) and load into this session.
if [ -x /opt/homebrew/bin/brew ]; then
  BREW_BIN=/opt/homebrew/bin/brew
elif [ -x /usr/local/bin/brew ]; then
  BREW_BIN=/usr/local/bin/brew
elif command -v brew >/dev/null 2>&1; then
  BREW_BIN="$(command -v brew)"
else
  if [ "$DRY_RUN" = "1" ]; then
    BREW_BIN=/opt/homebrew/bin/brew   # assumed for dry-run output
    warn "brew not present; dry-run assumes $BREW_BIN"
  else
    err "Homebrew install appears to have failed (brew not found)."
    exit 1
  fi
fi
[ -x "$BREW_BIN" ] && eval "$("$BREW_BIN" shellenv)"

# ----- 2. Node.js --------------------------------------------------------------
step "[2/6] Node.js"
if command -v node >/dev/null 2>&1; then
  info "Node.js already installed: $(node --version)"
else
  info "Installing Node.js via Homebrew..."
  run 'brew install node'
fi

# ----- 3. Git ------------------------------------------------------------------
step "[3/6] Git"
if command -v git >/dev/null 2>&1; then
  info "Git already installed: $(git --version)"
else
  info "Installing Git via Homebrew..."
  run 'brew install git'
fi

# ----- 4. Claude Code (native installer) ---------------------------------------
step "[4/6] Claude Code"
if command -v claude >/dev/null 2>&1; then
  info "Claude Code already installed: $(command -v claude)"
else
  info "Installing Claude Code (native installer)..."
  run 'curl -fsSL https://claude.ai/install.sh | bash'
fi
# Make the freshly installed claude available in this session.
export PATH="$HOME/.local/bin:$PATH"

# ----- 5. PATH persistence -----------------------------------------------------
step "[5/6] PATH setup"
# Pick the profile for the user's login shell.
case "${SHELL:-}" in
  */bash) PROFILE="$HOME/.bashrc" ;;
  *)      PROFILE="$HOME/.zshrc"  ;;   # zsh is the macOS default
esac

MARKER="# >>> claude-code installer >>>"
END_MARKER="# <<< claude-code installer <<<"
PATH_BLOCK=$(printf '%s\neval "$(%s shellenv)"\nexport PATH="$HOME/.local/bin:$PATH"\n%s' \
  "$MARKER" "$BREW_BIN" "$END_MARKER")

if [ -f "$PROFILE" ] && grep -qF "$MARKER" "$PROFILE"; then
  info "PATH block already present in $PROFILE (skipping)."
elif [ "$DRY_RUN" = "1" ]; then
  printf '  %s[dry-run]%s would append to %s:\n' "$YELLOW" "$RESET" "$PROFILE"
  printf '%s\n' "$PATH_BLOCK" | sed 's/^/      /'
else
  info "Adding PATH block to $PROFILE"
  touch "$PROFILE"
  printf '\n%s\n' "$PATH_BLOCK" >> "$PROFILE"
fi

# ----- 6. Claude Desktop (opt-in) ----------------------------------------------
step "[6/6] Claude Desktop"
if [ "$INSTALL_DESKTOP" != "1" ]; then
  info "Skipping Claude Desktop (set INSTALL_DESKTOP=1 or pass --desktop to install)."
elif [ -d "/Applications/Claude.app" ]; then
  info "Claude Desktop already installed: /Applications/Claude.app"
elif command -v brew >/dev/null 2>&1 || [ -x "$BREW_BIN" ]; then
  info "Installing Claude Desktop via Homebrew cask..."
  run 'brew install --cask claude'
else
  warn "Homebrew not available; cannot install Claude Desktop. Skipping."
fi

# ----- verify ------------------------------------------------------------------
step "Verifying installation"
ok=1
for tool in brew node npm git claude; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf '  %s✓%s %-7s %s\n' "$GREEN" "$RESET" "$tool" "$("$tool" --version 2>&1 | head -n1)"
  else
    printf '  %sx%s %-7s not found on PATH yet\n' "$RED" "$RESET" "$tool"
    ok=0
  fi
done

if [ "$DRY_RUN" != "1" ] && command -v claude >/dev/null 2>&1; then
  step "Running 'claude doctor'"
  claude doctor || warn "'claude doctor' reported issues — usually harmless on a fresh install."
fi

# ----- next steps --------------------------------------------------------------
step "Done!"
if [ "$DRY_RUN" = "1" ]; then
  warn "DRY RUN complete — nothing was installed or changed."
  exit 0
fi
if [ "$ok" -ne 1 ]; then
  warn "Some tools weren't on PATH. Open a NEW terminal window, or run: source \"$PROFILE\""
fi
cat <<EOF

Next step:
  1. Open a new Terminal window (or run: source "$PROFILE")
  2. Type:  claude
  3. The first time, it will ask you to sign in — follow the on-screen prompt.

EOF
