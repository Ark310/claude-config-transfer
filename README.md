# Claude Config Transfer

> Move a whole Claude Code setup (settings, permission allow-list, personal skills and every installed plugin) to another Windows machine with two PowerShell scripts. It never copies credentials.

![PowerShell](https://img.shields.io/badge/PowerShell-5.1+-5391FE?logo=powershell&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Windows-0078d6?logo=windows)
![Claude Code](https://img.shields.io/badge/for-Claude%20Code-d97757?logo=anthropic)
![License](https://img.shields.io/badge/license-MIT-green)
![Built with Claude Code](https://img.shields.io/badge/Built%20with-Claude%20Code-d97757?logo=anthropic)

<!-- showcase:banner:start -->
> 🧭 Part of **Abdul Raqeeb Khatri's portfolio**: [📂 Hub](https://github.com/Ark310/portfolio) · [🌐 Site](https://portfolio.khatris.ca) · [💼 Experience](https://github.com/Ark310/experience)
<!-- showcase:banner:end -->

## Overview

Rebuilding a tuned Claude Code environment by hand on a new machine (model and effort defaults, theme, a long permission allow-list, a dozen marketplace plugins, personal skills) takes a while and is easy to get wrong. Copying `~/.claude` wholesale is worse: it carries your OAuth token, chat history and hooks that point at apps the new machine doesn't have, and the plugin registry is full of absolute paths from the old home folder.

This repo is the two-script answer. **Export** builds a sanitized `payload\` on the source machine. **Import** installs it on the target, backs up anything it replaces, and rewrites the old home path everywhere it appears.

<!-- showcase:why-impact:start -->
## 💡 Why I Built It

Rebuilding a tuned Claude Code environment by hand takes a while and is easy to get wrong, and copying the folder wholesale would carry OAuth tokens and broken absolute paths.

## 📈 Impact

- Two scripts move a full setup: 14 plugins, about 2,300 files.
- Credentials and account state are deliberately excluded, and old home-folder paths are rewritten everywhere.
- Backs up anything it replaces on the target machine.

`~2,300 files moved` · `0 secrets copied`
<!-- showcase:why-impact:end -->

## Features

- **Secret-safe export**: removes the `hooks` block and blanks `GITHUB_PERSONAL_ACCESS_TOKEN`, `ANTHROPIC_API_KEY` and `ANTHROPIC_AUTH_TOKEN` in `settings.json`. It never reads `.credentials.json`, `.claude.json`, history, projects, sessions or caches.
- **Full plugin fidelity**: mirrors `plugins\` (marketplace clone, installed plugin cache, `installed_plugins.json`, `known_marketplaces.json`) and `skills\` with `robocopy /MIR`.
- **Path rewriting**: swaps the source home for the target home in all three encodings that show up in JSON (`C:\…`, `C:\\…`, `C:/…`), first in the registry files and then in a sweep over every `plugins\**\*.json`.
- **Non-destructive install**: each replaced item is moved aside as `*.bak-<yyyyMMdd-HHmmss>` before the new copy goes in.
- **Double-click launcher**: `Import.cmd` runs the importer with `-ExecutionPolicy Bypass` for users who don't live in PowerShell.
- **Testable**: `-NewHome`, `-Dest` and `-Yes` let you run the import against a scratch folder without touching a real profile.

## Tech Stack

| Piece | Technology |
|-------|-----------|
| Scripts | Windows PowerShell 5.1 (works on 7.x) |
| Copying | `robocopy` (mirror / recursive, retry-limited) |
| JSON | `ConvertFrom-Json` / `ConvertTo-Json`, UTF-8 without BOM so Node-based tooling can parse it |

## How it works

```
SOURCE machine                                   TARGET machine
~/.claude/settings.json ─┐                       ┌─► backup existing → *.bak-<stamp>
~/.claude/settings.local ├─► Export-ClaudeConfig ─► payload\ ──(copy folder)──► Import-ClaudeConfig ─┤
~/.claude/skills\        │    (drop hooks,                                     ├─► install settings, skills, plugins
~/.claude/plugins\      ─┘     blank tokens)                                   └─► rewrite OldHome → %USERPROFILE%
                                                                                     in plugins\**\*.json
```

## Getting Started

```powershell
git clone https://github.com/Ark310/claude-config-transfer.git
cd claude-config-transfer

# 1. On the SOURCE machine: build the payload\ folder (git-ignored)
powershell -ExecutionPolicy Bypass -File .\Export-ClaudeConfig.ps1

# 2. Copy the whole folder to the TARGET machine, then either double-click Import.cmd or:
powershell -ExecutionPolicy Bypass -File .\Import-ClaudeConfig.ps1 -OldHome "C:\Users\<source-user>"

# 3. On the target
claude login        # credentials are never transferred
# re-enter env.GITHUB_PERSONAL_ACCESS_TOKEN in %USERPROFILE%\.claude\settings.json if you use the GitHub MCP
```

Dry run into a scratch folder:

```powershell
.\Import-ClaudeConfig.ps1 -OldHome "C:\Users\<source-user>" -NewHome "C:\Users\Test" -Dest "$env:TEMP\claude-import-test" -Yes
```

The full operator guide (what is included, what is excluded and why, the verification checklist and gotchas) is in [docs/TRANSFER-GUIDE.md](docs/TRANSFER-GUIDE.md). [examples/MANIFEST.example.txt](examples/MANIFEST.example.txt) shows the manifest of a real 14-plugin bundle.

## Configuration

| Parameter | Script | Default | Purpose |
|-----------|--------|---------|---------|
| `-OldHome` | Import | `C:\Users\SourceUser` | Source machine's home path baked into the bundle. **Pass your own.** |
| `-NewHome` | Import | `%USERPROFILE%` | Target home used for path rewriting |
| `-Dest` | Import | `<NewHome>\.claude` | Install directory (use a temp dir to test) |
| `-Yes` | Import | off | Skip the confirmation prompt |

## Project Journey

- **2026-07-14**: written in about 10 minutes of file time (14:18 to 14:26) to move a Claude Code setup onto another Windows machine under a different user profile (e.g. `Administrator`). The export script came first, then the operator guide, then the importer with its path-rewrite sweep, and last the manifest of what the bundle held (14 enabled plugins, about 2,300 files / 36 MB).
- The first design decision was to *exclude*, not copy: credentials, account state and Monitor-app hooks stay behind, and the GitHub token is re-entered by hand.
- Early history was reconstructed from file modification times; the folder was never under git.
- **Not shipped here:** the original `payload\` folder. It's a copy of third-party marketplace plugins and skills plus personal settings, so it's git-ignored, and you generate your own with the export script.

## 🤖 Built with AI

- Designed and written with **Claude Code** (Opus, 1M context) in **1 session from a single prompt** (*"help me transfer my settings for Claude from this machine to another … replicated exactly as is … settings, plugins, agents, skills"*), 14:05 to 14:26 on 2026-07-14. Packaged for this portfolio with Claude Code.
- **4** source commits plus the portfolio-layer commit, all with a `Co-Authored-By: Claude` trailer.
- Verified for this release: the importer was run against a synthetic payload into a scratch `-Dest` (backup created, registry and nested `plugin.json` paths rewritten), and the exporter against a fake `USERPROFILE` (hooks removed, token blanked, other env keys kept).

## License

MIT, see [LICENSE](LICENSE).

<!-- showcase:footer:start -->
---

<p align="center"><a href="https://github.com/Ark310/portfolio">← Back to the portfolio hub</a> · <a href="https://portfolio.khatris.ca">Interactive site</a> · <a href="https://github.com/Ark310/experience">Experience</a></p>

**Related projects:** [Knowledge Base Assistant](https://github.com/Ark310/knowledge-base-assistant) · [BLNS: Sanctions Screening R&D](https://github.com/Ark310/blns-sanctions-screening-rag) · [Local LLM Setup](https://github.com/Ark310/local-llm-setup)
<!-- showcase:footer:end -->

## Author

**Abdul Raqeeb Khatri** ([@Ark310](https://github.com/Ark310))
