<#
.SYNOPSIS
    Installs a transferred Claude Code configuration onto THIS machine.

.DESCRIPTION
    Copies the bundled payload (settings, permissions, personal skills, and the
    full plugin set) into %USERPROFILE%\.claude, backing up anything it replaces,
    and rewrites the source machine's absolute paths so the plugin registry points
    at this machine's home folder.

    Does NOT touch credentials, chat history, or machine state. You log in
    separately with `claude login`.

.PARAMETER OldHome
    The source machine's home path baked into the bundle. Default: the path this
    bundle was exported from.

.PARAMETER Yes
    Skip the confirmation prompt.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Import-ClaudeConfig.ps1
#>
[CmdletBinding()]
param(
    [string]$OldHome = "C:\Users\SourceUser",
    [string]$NewHome,          # target home; defaults to this machine's %USERPROFILE%
    [string]$Dest,             # override install dir (mainly for testing)
    [switch]$Yes
)

$ErrorActionPreference = "Stop"

$payload = Join-Path $PSScriptRoot "payload"
$newHome = if ($NewHome) { $NewHome } else { $env:USERPROFILE }
$dest    = if ($Dest)    { $Dest }    else { Join-Path $newHome ".claude" }
$stamp   = Get-Date -Format "yyyyMMdd-HHmmss"

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "    $m" -ForegroundColor Green }
function Write-Warn2($m){ Write-Host "    $m" -ForegroundColor Yellow }

# --- sanity checks --------------------------------------------------------
if (-not (Test-Path $payload)) {
    throw "payload folder not found next to this script ($payload). Copy the WHOLE claude-transfer folder, then run this script from inside it."
}
Write-Step "Target user home : $newHome"
Write-Step "Installing into  : $dest"
Write-Step "Source home was  : $OldHome"

# UTF-8 (no BOM) writer, so JSON stays parseable
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Save-Text($path, $text) { [System.IO.File]::WriteAllText($path, $text, $utf8) }

# path-rewrite helper: swaps OldHome -> newHome in all three encodings that
# can appear in JSON (C:\..., C:\\..., C:/...)
function Rewrite-Paths([string]$text) {
    $text = $text.Replace($OldHome, $newHome)
    $text = $text.Replace($OldHome.Replace('\','\\'), $newHome.Replace('\','\\'))
    $text = $text.Replace($OldHome.Replace('\','/'),  $newHome.Replace('\','/'))
    return $text
}

if (-not $Yes) {
    Write-Host ""
    $ans = Read-Host "Proceed? Existing settings/skills/plugins in $dest will be backed up then replaced. [y/N]"
    if ($ans -notmatch '^(y|yes)$') { Write-Host "Aborted."; return }
}

New-Item -ItemType Directory -Force -Path $dest | Out-Null

# --- back up + install each managed item ----------------------------------
function Install-Item($relPath, [switch]$IsDir) {
    $src = Join-Path $payload $relPath
    if (-not (Test-Path $src)) { Write-Warn2 "skip (not in bundle): $relPath"; return }
    $target = Join-Path $dest $relPath
    if (Test-Path $target) {
        $bak = "$target.bak-$stamp"
        Move-Item -LiteralPath $target -Destination $bak
        Write-Warn2 "backed up existing $relPath -> $(Split-Path $bak -Leaf)"
    }
    if ($IsDir) {
        robocopy $src $target /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy failed for $relPath (code $LASTEXITCODE)" }
    } else {
        Copy-Item -LiteralPath $src -Destination $target -Force
    }
    Write-Ok "installed $relPath"
}

Write-Step "Installing config files"
Install-Item "settings.json"
Install-Item "settings.local.json"

Write-Step "Installing personal skills"
Install-Item "skills" -IsDir

Write-Step "Installing plugins (marketplace + installed plugin cache)"
Install-Item "plugins" -IsDir

# --- rewrite absolute paths in the plugin registry ------------------------
Write-Step "Rewriting source paths -> $newHome in plugin registry"
$registryFiles = @(
    (Join-Path $dest "plugins\installed_plugins.json"),
    (Join-Path $dest "plugins\known_marketplaces.json")
)
foreach ($f in $registryFiles) {
    if (Test-Path $f) {
        $orig = [System.IO.File]::ReadAllText($f)
        Save-Text $f (Rewrite-Paths $orig)
        Write-Ok "rewrote $(Split-Path $f -Leaf)"
    }
}

# Defensive sweep: any other .json under plugins still holding the old home.
Write-Step "Scanning plugins\*.json for any remaining source paths"
$jsonFiles = Get-ChildItem -Path (Join-Path $dest "plugins") -Recurse -File -Filter *.json -ErrorAction SilentlyContinue
$fixed = 0
foreach ($jf in $jsonFiles) {
    $orig = [System.IO.File]::ReadAllText($jf.FullName)
    if ($orig -like "*$OldHome*") {
        Save-Text $jf.FullName (Rewrite-Paths $orig)
        Write-Ok "rewrote leftover path in $($jf.Name)"
        $fixed++
    }
}
if ($fixed -eq 0) { Write-Ok "none remaining" }

Write-Host ""
Write-Host "Claude Code config installed." -ForegroundColor Green
Write-Host ""
Write-Host "NEXT STEPS (do these once):" -ForegroundColor Cyan
Write-Host "  1. Install Claude Code + Node.js if not already (see README.md)."
Write-Host "  2. Run:  claude login        (sign in with your account)"
Write-Host "  3. Set your GitHub token (it was intentionally NOT copied):"
Write-Host "         Open $dest\settings.json and put your token in"
Write-Host "         env.GITHUB_PERSONAL_ACCESS_TOKEN"
Write-Host "  4. Start `claude`, then run  /plugin   and  /status  to confirm"
Write-Host "     the 14 plugins and your model/theme are active."
Write-Host ""
Write-Host "Backups (if any) are alongside the originals as *.bak-$stamp" -ForegroundColor DarkGray
