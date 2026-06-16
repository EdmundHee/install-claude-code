# CLAUDE.md

## Purpose

Bootstrap installer that lets **non-technical users** install Claude Code with a
single copy-paste command. Users never clone or download files — they paste a
one-liner that fetches and runs a script from this repo's GitHub raw URL.

## Files

- `install.sh` — macOS installer. Homebrew → Node.js + Git (via brew) → Claude
  Code (native installer) → PATH persistence in shell profile.
- `install.ps1` — Windows installer. winget for Git + Node.js LTS → Claude Code
  (native installer) → PATH persistence in user environment.
- `README.md` — plain-language, click-by-click guide for end users.

## The one-liners (must keep working on `main`)

```
# Windows (PowerShell)
irm https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.ps1 | iex

# macOS (Terminal)
curl -fsSL https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.sh | bash
```

Raw base: `https://raw.githubusercontent.com/edmundhee/install-claude-code/main/`
The script filenames and branch (`main`) are part of the public URL — renaming a
file or changing the default branch **breaks every published install link**.

## Conventions (do not break)

- **Non-interactive**: scripts run piped into a shell (`curl|bash`, `irm|iex`),
  so stdin is the script itself. Never read from stdin / never prompt. Use
  unattended install flags (`winget --silent --accept-*-agreements`,
  `NONINTERACTIVE=1` for Homebrew).
- **Idempotent**: detect-then-install every tool; guard PATH edits so re-runs
  don't duplicate entries (shell uses a marker-comment block; PowerShell checks
  existing PATH entries).
- **Install methods of record**: winget / Homebrew for Node + Git; the official
  Claude Code **native installer** (`claude.ai/install.{sh,ps1}`) — not npm.
- **No sudo / no root**: Homebrew and native installer are user-scoped;
  `install.sh` hard-fails if run as root.
- **PATH is the deliverable**: persist across sessions (shell profile / Windows
  user env) AND refresh the current session so the in-script verify works.
- **Auth is out of scope**: scripts install only. First-run `claude` handles
  sign-in.

## Testing

- Run each one-liner on a clean macOS / Windows VM; confirm `git`, `node`,
  `npm`, `claude` resolve in a **new** terminal and `claude doctor` passes.
- Re-run each script; confirm no duplicate PATH entries and no reinstall of
  already-present tools.
