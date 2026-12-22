<#
.SYNOPSIS
Install the axure-analyzer skill.

.DESCRIPTION
By default installs to <ProjectRoot>/.opencode/skills/axure-analyzer.
Use -SkillsRoot to install to a global or custom skills directory, e.g.
  $HOME/.agents/skills          (cross-agent: OpenCode / Codex / Cursor / Gemini CLI)
  $HOME/.config/opencode/skills (OpenCode global)
  $HOME/.claude/skills          (Claude Code global)

.EXAMPLE
powershell -ExecutionPolicy Bypass -File .\install.ps1 -ProjectRoot "D:\path\to\project" -InstallDeps

.EXAMPLE
powershell -ExecutionPolicy Bypass -File .\install.ps1 -SkillsRoot "$HOME\.config\opencode\skills" -InstallDeps
#>
param(
  [string]$ProjectRoot = (Get-Location).Path,
  [string]$SkillsRoot = "",
  [switch]$InstallDeps
)

$ErrorActionPreference = "Stop"

$PackRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
if ([string]::IsNullOrWhiteSpace($SkillsRoot)) {
  $SkillsRoot = Join-Path $ProjectRoot ".opencode\skills"
}

$Destination = Join-Path $SkillsRoot "axure-analyzer"
New-Item -ItemType Directory -Force -Path $Destination | Out-Null

Copy-Item -LiteralPath (Join-Path $PackRoot "SKILL.md") -Destination (Join-Path $Destination "SKILL.md") -Force
Copy-Item -LiteralPath (Join-Path $PackRoot "package.json") -Destination (Join-Path $Destination "package.json") -Force
Copy-Item -LiteralPath (Join-Path $PackRoot "LICENSE") -Destination (Join-Path $Destination "LICENSE") -Force
Copy-Item -LiteralPath (Join-Path $PackRoot "LICENSE-MIT-UPSTREAM") -Destination (Join-Path $Destination "LICENSE-MIT-UPSTREAM") -Force

$SourceScripts = Join-Path $PackRoot "scripts"
$DestScripts = Join-Path $Destination "scripts"
New-Item -ItemType Directory -Force -Path $DestScripts | Out-Null
Copy-Item -Path (Join-Path $SourceScripts "*") -Destination $DestScripts -Recurse -Force

$SourceReferences = Join-Path $PackRoot "references"
if (Test-Path -LiteralPath $SourceReferences) {
  $DestReferences = Join-Path $Destination "references"
  New-Item -ItemType Directory -Force -Path $DestReferences | Out-Null
  Copy-Item -Path (Join-Path $SourceReferences "*") -Destination $DestReferences -Recurse -Force
}

Write-Host "Installed skill: $Destination"

if ($InstallDeps) {
  Push-Location $Destination
  try {
    npm install --omit=dev --no-audit --no-fund
  } finally {
    Pop-Location
  }
}

# npm dependencies may ship their own SKILL.md (for example playwright-core's
# lib/tools/skills). OpenCode treats those as separate skills, so clean them up.
if (Test-Path -LiteralPath (Join-Path $Destination "node_modules")) {
  node (Join-Path $Destination "scripts\strip-node-modules-skills.js")
}

Write-Host ""
Write-Host "Verify with:"
Write-Host "  node `"$Destination\scripts\analyze.js`" --input `"D:\path\to\axure-export`" --output `"analysis\axure`" --pages `"<page-name>`""
Write-Host ""
Write-Host "Note: if the skill is not listed immediately, restart the agent session."
Write-Host "      OpenChamber users: run 'OpenChamber: Restart API' or reload the VS Code window; do not kill the OpenCode backend process."
