# Claude Code — machine transfer bundle

This folder replicates your Claude Code setup (settings, permissions, personal
skills, and all plugins) onto another Windows machine. It does **not** copy your
login, chat history, or any secrets — you sign in fresh and re-enter your token.

Built from: `C:\Users\SourceUser\.claude`
Target on new machine: `%USERPROFILE%\.claude` (auto-detected — e.g. `C:\Users\Administrator\.claude`)

---

## What's included

| Item | Source | Notes |
|------|--------|-------|
| `payload\settings.json` | `~/.claude/settings.json` | model `opus[1m]`, effort `xhigh`, theme `dark-daltonized`, env flags, and the 14 enabled plugins. **Hooks removed** (they pointed at the "Claude Code Monitor" app) and **GitHub token blanked**. |
| `payload\settings.local.json` | `~/.claude/settings.local.json` | permission allow-list |
| `payload\skills\` | `~/.claude/skills/` | your personal skills: `coding-agent`, `real` |
| `payload\plugins\` | `~/.claude/plugins/` | the `claude-plugins-official` marketplace + all installed plugin versions + the registry (`installed_plugins.json`, `known_marketplaces.json`). Absolute paths get rewritten on import. |

## What's deliberately EXCLUDED (and why)

- **`.credentials.json`** — your login token. Sign in on the new machine with `claude login`.
- **GitHub personal access token** — a secret; not copied. You re-enter it (step 4 below).
- **Monitor hooks** — every hook pointed at `AppData\Local\Programs\Claude Code Monitor`, a separate app that isn't on the new machine. Dropped per your choice. (Reinstall that app later and re-add hooks if you ever want it.)
- **`.claude.json`, history.jsonl, projects\, sessions\, tasks\, caches, telemetry** — machine/account state and chat history. Config-only transfer.

---

## Prerequisites on the NEW machine

1. **Node.js** (LTS) — https://nodejs.org  (plugins/hooks use `node`).
2. **Claude Code** — install however you did here, e.g.:
   ```powershell
   npm install -g @anthropic-ai/claude-code
   ```
   or the native installer. Verify: `claude --version`.

You do **not** need Claude Code installed before running the import — but you do
need it before step 2 of the next section.

---

## How to transfer

### On the NEW machine
1. Copy this **entire `claude-transfer` folder** to the new machine (USB, network share, OneDrive — anywhere).
2. Open the folder, then either:
   - **double-click `Import.cmd`**, or
   - run in PowerShell:
     ```powershell
     powershell -ExecutionPolicy Bypass -File .\Import-ClaudeConfig.ps1
     ```
   The script auto-detects the target home (`C:\Users\Administrator`), backs up
   anything it replaces as `*.bak-<timestamp>`, installs the payload, and rewrites
   the old `SourceUser` paths inside the plugin registry.
3. `claude login` — sign in with your account.
4. Put your **GitHub token** back:
   open `%USERPROFILE%\.claude\settings.json` and set
   `env.GITHUB_PERSONAL_ACCESS_TOKEN` to your token (generate a fresh one at
   https://github.com/settings/tokens if you don't have it handy).
5. Start `claude`. Run `/status` (model/theme/effort) and `/plugin` (14 plugins)
   to confirm everything matches this machine.

### (Optional) Refresh the bundle first, on THIS machine
If your config changed and you want an up-to-date copy before transferring:
```powershell
powershell -ExecutionPolicy Bypass -File .\Export-ClaudeConfig.ps1
```
This rebuilds `payload\` (re-sanitizing secrets and hooks automatically).

---

## Verification checklist (new machine)

- [ ] `claude --version` works
- [ ] `claude login` succeeded
- [ ] `/status` shows model `opus[1m]`, effort `xhigh`, theme `dark-daltonized`
- [ ] `/plugin` lists all 14 plugins as enabled
- [ ] `coding-agent` and `real` skills appear
- [ ] GitHub token set (test a GitHub MCP action)

## Notes / gotchas

- **Close Claude Code (and the Monitor app) before importing** so no plugin files are locked.
- If the new machine's user is **not** `Administrator`, the import still works — it
  targets whatever `%USERPROFILE%` is, and rewrites paths accordingly. If your source
  path differs from the default, pass it: `-OldHome "C:\Users\SomeOtherName"`.
- `product-tracking-skills` is present in the plugin cache but was **disabled** on the
  source (not in `enabledPlugins`), so it stays disabled here too — matching your setup.
