# mantis-safe-skills installer for Windows PowerShell 5.1+ (also works in PowerShell 7).
# Installs 8 of Google's open-source Mantis skills (Apache-2.0) at a pinned commit,
# plus the community skill mantis-safe-summary, into your Claude Code skills folder.
# It never installs the Mantis skills that run exploit or patch code.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall
# Options:
#   -Target <dir>     where skills go (default: $HOME\.claude\skills)
#   -SourceZip <zip>  use a local copy of the pinned Mantis zip instead of downloading
#
# This file is ASCII on purpose: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

[CmdletBinding()]
param(
    [switch]$Uninstall,
    [string]$Target = (Join-Path $HOME '.claude\skills'),
    [string]$SourceZip = ''
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$recordName = '.mantis-safe-skills.json'
$ownSkill = 'mantis-safe-summary'

function Write-Step([string]$msg) { Write-Host "[mantis-safe-skills] $msg" }
function Get-Sha256([string]$path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLower() }

$manifest = Get-Content -LiteralPath (Join-Path $here 'manifest.json') -Raw | ConvertFrom-Json
$recordPath = Join-Path $Target $recordName

# ---------------- uninstall ----------------
if ($Uninstall) {
    if (-not (Test-Path -LiteralPath $recordPath)) {
        Write-Step "Nothing to uninstall: no install record at $recordPath"
        exit 0
    }
    $record = Get-Content -LiteralPath $recordPath -Raw | ConvertFrom-Json
    $kept = @()
    foreach ($skill in $record.skills) {
        $dir = Join-Path $Target $skill.name
        if (-not (Test-Path -LiteralPath $dir)) { continue }
        $changed = $false
        foreach ($f in $skill.files) {
            $p = Join-Path $dir $f.path
            if (-not (Test-Path -LiteralPath $p) -or (Get-Sha256 $p) -ne $f.sha256) { $changed = $true }
        }
        $extra = Get-ChildItem -LiteralPath $dir -Recurse -File | Where-Object {
            $rel = $_.FullName.Substring($dir.Length + 1).Replace('\', '/')
            -not ($skill.files | Where-Object { $_.path -eq $rel })
        }
        if ($changed -or $extra) {
            Write-Step "Kept $($skill.name): it was changed after install, so it is yours now."
            $kept += $skill
        } else {
            Remove-Item -LiteralPath $dir -Recurse -Force
            Write-Step "Removed $($skill.name)"
        }
    }
    if ($kept.Count -eq 0) { Remove-Item -LiteralPath $recordPath -Force }
    else { ([ordered]@{ commit = $record.commit; skills = $kept } | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $recordPath -Encoding ASCII }
    Write-Step 'Uninstall finished.'
    exit 0
}

# ---------------- install ----------------
$work = Join-Path ([IO.Path]::GetTempPath()) ("mantis-safe-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
try {
    $zip = Join-Path $work 'mantis.zip'
    if ($SourceZip) {
        Copy-Item -LiteralPath $SourceZip -Destination $zip
        Write-Step "Using local zip $SourceZip"
    } else {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $url = "https://codeload.github.com/google/mantis/zip/$($manifest.commit)"
        Write-Step "Downloading Mantis at commit $($manifest.commit.Substring(0,12)) from github.com/google/mantis"
        Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
    }
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $work 'x') -Force
    $root = Get-ChildItem -LiteralPath (Join-Path $work 'x') -Directory | Select-Object -First 1
    if (-not $root) { throw 'The download is empty or not a Mantis archive.' }

    # 1. Verify EVERY file before copying ANY.
    $bad = @()
    foreach ($f in $manifest.files) {
        $p = Join-Path $root.FullName ($f.path.Replace('/', '\'))
        if (-not (Test-Path -LiteralPath $p)) { $bad += "missing: $($f.path)"; continue }
        if ((Get-Sha256 $p) -ne $f.sha256) { $bad += "changed: $($f.path)" }
    }
    if ($bad.Count -gt 0) {
        $bad | ForEach-Object { Write-Step "INTEGRITY FAIL $_" }
        throw 'Files do not match the pinned versions. Nothing was installed.'
    }
    Write-Step "All $($manifest.files.Count) files match the pinned SHA-256 hashes."

    # 2. Build the list of skills to place: the 8 upstream ones plus ours.
    $plan = @()
    foreach ($name in $manifest.skills) {
        $files = @($manifest.files | Where-Object { $_.path -like "skills/$name/*" } | ForEach-Object {
            [pscustomobject]@{ path = $_.path.Substring(("skills/$name/").Length); sha256 = $_.sha256;
                               src = Join-Path $root.FullName ($_.path.Replace('/', '\')) } })
        $plan += [pscustomobject]@{ name = $name; files = $files }
    }
    $ownDir = Join-Path $here "skills\$ownSkill"
    $ownFiles = @(Get-ChildItem -LiteralPath $ownDir -Recurse -File | ForEach-Object {
        [pscustomobject]@{ path = $_.FullName.Substring($ownDir.Length + 1).Replace('\', '/');
                           sha256 = (Get-Sha256 $_.FullName); src = $_.FullName } })
    $plan += [pscustomobject]@{ name = $ownSkill; files = $ownFiles }

    # 3. Place them. Never overwrite a folder that is already there.
    if (-not (Test-Path -LiteralPath $Target)) { New-Item -ItemType Directory -Path $Target -Force | Out-Null }
    $record = @()
    if (Test-Path -LiteralPath $recordPath) { $record = @((Get-Content -LiteralPath $recordPath -Raw | ConvertFrom-Json).skills) }
    foreach ($s in $plan) {
        $dir = Join-Path $Target $s.name
        $mine = $record | Where-Object { $_.name -eq $s.name }
        if (Test-Path -LiteralPath $dir) {
            if ($mine) { Write-Step "$($s.name) already installed, left as it is." }
            else { Write-Step "SKIPPED $($s.name): a folder with that name already exists and is not ours." }
            continue
        }
        foreach ($f in $s.files) {
            $dest = Join-Path $dir ($f.path.Replace('/', '\'))
            New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force | Out-Null
            Copy-Item -LiteralPath $f.src -Destination $dest
        }
        $record += [pscustomobject]@{ name = $s.name; files = @($s.files | ForEach-Object { [pscustomobject]@{ path = $_.path; sha256 = $_.sha256 } }) }
        Write-Step "Installed $($s.name)"
    }
    ([ordered]@{ commit = $manifest.commit; skills = $record } | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $recordPath -Encoding ASCII
    Write-Step "Done. Skills are in $Target. Open a new Claude Code session to load them."
    Write-Step 'Before you approve any command Claude proposes while using them, read it.'
}
finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
