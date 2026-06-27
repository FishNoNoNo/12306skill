# setup.ps1 — Auto-detect train_helper binary path (PowerShell)
# Usage: . .\scripts\setup.ps1; Write-Output $env:TRAIN_HELPER_BIN

param([switch]$PassThru)

# 1. Check environment variable
if ($env:TRAIN_HELPER_BIN -and (Test-Path $env:TRAIN_HELPER_BIN)) {
    if ($PassThru) { Write-Output $env:TRAIN_HELPER_BIN }
    return
}

# 2. Determine skill root (directory containing SKILL.md)
$SkillDir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$SiblingDir = Join-Path $SkillDir "..\train_helper"

# 3. Check download install path ($HOME/bin)
$Candidate = Join-Path $HOME "bin\train_helper.exe"
if (Test-Path $Candidate) {
    $env:TRAIN_HELPER_BIN = $Candidate
    if ($PassThru) { Write-Output $Candidate }
    return
}

# 4. Check sibling project release build
$Candidate = Join-Path $SiblingDir "src-tauri\target\release\train_helper.exe"
if (Test-Path $Candidate) {
    $env:TRAIN_HELPER_BIN = $Candidate
    if ($PassThru) { Write-Output $Candidate }
    return
}

# 5. Check sibling project debug build
$Candidate = Join-Path $SiblingDir "src-tauri\target\debug\train_helper.exe"
if (Test-Path $Candidate) {
    $env:TRAIN_HELPER_BIN = $Candidate
    if ($PassThru) { Write-Output $Candidate }
    return
}

# 6. Check PATH
$Found = Get-Command train_helper.exe -ErrorAction SilentlyContinue
if ($Found) {
    $env:TRAIN_HELPER_BIN = $Found.Source
    if ($PassThru) { Write-Output $Found.Source }
    return
}

# 6. Not found — attempt to build
Write-Warning "train_helper not found, attempting build..."
if (Test-Path (Join-Path $SiblingDir "package.json")) {
    Push-Location $SiblingDir
    try {
        npm install --silent
        npm run build
        Push-Location src-tauri
        try {
            cargo build --release
            $Candidate = Join-Path $SiblingDir "src-tauri\target\release\train_helper.exe"
            if (Test-Path $Candidate) {
                Write-Output "[setup] Build successful: $Candidate"
                $env:TRAIN_HELPER_BIN = $Candidate
                if ($PassThru) { Write-Output $Candidate }
                return
            }
        } finally { Pop-Location }
    } finally { Pop-Location }
}

Write-Error "Could not find or build train_helper binary."
Write-Error "Set `$env:TRAIN_HELPER_BIN = 'D:\path\to\train_helper.exe' or build from ../train_helper"
