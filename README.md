# Install Claude Code

This installs **Claude Code** on your computer, along with the tools it needs
(Git and Node.js). You only need to copy and paste **one** command.

---

## Windows

1. Press the **Start** button, type **PowerShell**, and click it to open it.
2. Copy the command below, paste it into the PowerShell window (right-click to
   paste), and press **Enter**:

   ```powershell
   irm https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.ps1 | iex
   ```

3. Wait until it finishes (it prints **Done!**).
4. **Close that window**, open a new PowerShell window, type `claude`, and press
   **Enter**.

---

## macOS (Apple/Mac computers)

1. Press **Cmd + Space**, type **Terminal**, and press **Enter** to open it.
2. Copy the command below, paste it into the Terminal window (**Cmd + V** to
   paste), and press **Enter**:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.sh | bash
   ```

3. Wait until it finishes (it prints **Done!**).
4. **Open a new Terminal window**, type `claude`, and press **Enter**.

---

## What this installs

- **Git** — version control tool used by many developer programs.
- **Node.js** — a runtime that many tools (including Claude Code) rely on.
- **Claude Code** — Anthropic's coding assistant for your terminal.

The installer is safe to run more than once — it skips anything you already have.

**macOS note:** Claude Code requires **macOS 13 (Ventura) or newer**. The
installer checks this first and stops with a clear message on older versions.

### Optional: also install the Claude Desktop app

Claude Desktop is the separate point-and-click app. To install it alongside
Claude Code, add `--desktop` (macOS) or `-Desktop` (Windows):

```bash
# macOS
curl -fsSL https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.sh | bash -s -- --desktop
```

```powershell
# Windows
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.ps1))) -Desktop
```

## Signing in (first run)

The first time you type `claude`, it asks you to **sign in**. Just follow the
on-screen prompt to log in with your Claude account or API key.

## Troubleshooting

- **"command not found" / "not recognized"** after installing → close the
  terminal window completely and open a **new** one, then try `claude` again.
- **Windows: the command is blocked** ("running scripts is disabled") → open
  PowerShell and run this once, then retry the install command:

  ```powershell
  Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
  ```

- **Windows: `winget` not found** → your Windows may be too old or restricted.
  The script will print manual download links for Node.js and Git.
- **macOS: "Do not run as root"** → don't put `sudo` in front of the command;
  run it exactly as shown above.
- **Want to preview without changing anything?** Add a dry-run flag — it prints
  every step it *would* run, but installs nothing:

  ```bash
  # macOS
  curl -fsSL https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.sh | bash -s -- --dry-run
  ```

  ```powershell
  # Windows
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/edmundhee/install-claude-code/main/install.ps1))) -DryRun
  ```
