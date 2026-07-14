<#
.SYNOPSIS
    Rebuilds the transferable payload from THIS machine's Claude Code config.

.DESCRIPTION
    Regenerates .\payload from %USERPROFILE%\.claude:
      - settings.json    (GitHub token blanked, Monitor hooks removed)
      - settings.local.json
      - skills\          (personal skills)
      - plugins\         (marketplace + installed plugin cache + registry)

    Deliberately EXCLUDES: .credentials.json, chat history, sessions, caches,
    machine/account state (.claude.json), and any secrets.

    Run this only on the ORIGINAL machine if you want to refresh the bundle
    before transferring. The import side handles path rewriting.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Export-ClaudeConfig.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$src     = Join-Path $env:USERPROFILE ".claude"
$payload = Join-Path $PSScriptRoot "payload"

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "    $m" -ForegroundColor Green }

if (-not (Test-Path $src)) { throw "No .claude folder found at $src" }
New-Item -ItemType Directory -Force -Path $payload | Out-Null

$utf8 = New-Object System.Text.UTF8Encoding($false)

# --- settings.json: sanitize -----------------------------------------------
Write-Step "Sanitizing settings.json (blank GitHub token, drop hooks)"
$settings = Get-Content (Join-Path $src "settings.json") -Raw | ConvertFrom-Json

# remove ALL hooks (source machine's point at the Claude Code Monitor app)
if ($settings.PSObject.Properties.Name -contains "hooks") {
    $settings.PSObject.Properties.Remove("hooks")
    Write-Ok "removed hooks block"
}
# blank any secret-bearing env vars
if ($settings.env) {
    foreach ($k in @("GITHUB_PERSONAL_ACCESS_TOKEN","ANTHROPIC_API_KEY","ANTHROPIC_AUTH_TOKEN")) {
        if ($settings.env.PSObject.Properties.Name -contains $k -and $settings.env.$k) {
            $settings.env.$k = ""
            Write-Ok "blanked env.$k"
        }
    }
}
$json = $settings | ConvertTo-Json -Depth 30
[System.IO.File]::WriteAllText((Join-Path $payload "settings.json"), $json, $utf8)
Write-Ok "wrote payload\settings.json"

# --- settings.local.json ----------------------------------------------------
if (Test-Path (Join-Path $src "settings.local.json")) {
    Copy-Item (Join-Path $src "settings.local.json") (Join-Path $payload "settings.local.json") -Force
    Write-Ok "wrote payload\settings.local.json"
}

# --- skills -----------------------------------------------------------------
Write-Step "Copying personal skills"
robocopy (Join-Path $src "skills") (Join-Path $payload "skills") /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy skills failed ($LASTEXITCODE)" }
Write-Ok "done"

# --- plugins ----------------------------------------------------------------
Write-Step "Copying plugins (marketplace + installed cache + registry)"
robocopy (Join-Path $src "plugins") (Join-Path $payload "plugins") /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy plugins failed ($LASTEXITCODE)" }
Write-Ok "done"

$size = "{0:N1} MB" -f ((Get-ChildItem -Recurse -Force -File $payload | Measure-Object Length -Sum).Sum/1MB)
Write-Host ""
Write-Host "Payload rebuilt at $payload ($size)." -ForegroundColor Green
Write-Host "Copy the whole 'claude-transfer' folder to the new machine and run Import-ClaudeConfig.ps1 there." -ForegroundColor Green
