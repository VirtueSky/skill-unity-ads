# Install the unity-ads skill for Claude Code and/or Codex (Windows PowerShell).
# Usage:
#   .\install.ps1                         # user-level, both
#   .\install.ps1 -Target claude|codex|all
#   .\install.ps1 -Target all -Project D:\path\to\unity-project   # project-level
param(
    [ValidateSet("claude", "codex", "all")] [string]$Target = "all",
    [string]$Project = ""
)
$ErrorActionPreference = "Stop"
$Src = Join-Path $PSScriptRoot "unity-ads"
if (-not (Test-Path (Join-Path $Src "SKILL.md"))) { throw "SKILL.md not found in $Src" }

if ($Project) {
    $ClaudeDir = Join-Path $Project ".claude\skills"
    $CodexDir  = Join-Path $Project ".agents\skills"
} else {
    $ClaudeDir = Join-Path $HOME ".claude\skills"
    $CodexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME ".codex" }
    $CodexDir  = Join-Path $CodexHome "skills"
}

function Install-To($dir) {
    $dest = Join-Path $dir "unity-ads"
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
    Copy-Item -Recurse $Src $dest
    Write-Host "Installed -> $dest"
}

if ($Target -in @("claude", "all")) { Install-To $ClaudeDir }
if ($Target -in @("codex", "all"))  { Install-To $CodexDir }
Write-Host "Restart Claude Code / Codex so the skill is picked up."
