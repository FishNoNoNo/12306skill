# download.ps1 — Download train_helper from GitHub Releases (PowerShell)
#
# Version-agnostic: matches assets by filename pattern, no version number needed.
#
# Two download strategies (tried in order):
#   1. GitHub API (fast, structured) — needs GITHUB_TOKEN for reliability
#   2. HTML page scrape (no rate limit) — fallback when API rate-limited
#
# Asset matching priority:
#   1. *_x64-setup.exe   (Windows installer)
#   2. *_x64_en-US.msi   (MSI installer, fallback)
#
# Usage:
#   .\scripts\download.ps1                    # download latest
#   .\scripts\download.ps1 -Check             # only check if installed
#   $env:GITHUB_TOKEN = "ghp_xxx"; .\download.ps1  # avoid rate limits

param([switch]$Check)

$ErrorActionPreference = "Stop"

# ---- Configuration ----
$RepoOwner = "FishNoNoNo"
$RepoName  = "train_helper"
$InstallDir = Join-Path $HOME "bin"
$BinaryPath = Join-Path $InstallDir "train_helper.exe"

# ---- Check mode ----
if ($Check) {
    if (Test-Path $BinaryPath) { Write-Output $BinaryPath; exit 0 }
    else { Write-Warning "Not installed. Run without -Check to download."; exit 1 }
}

# ---- Helper: match asset by pattern from a URL list ----
function Find-AssetUrl($Urls, $Pattern) {
    $Urls | Where-Object { $_ -like $Pattern } | Select-Object -First 1
}

# ---- Strategy 1: GitHub API ----
function Get-UrlFromApi {
    $ApiUrl = "https://api.github.com/repos/${RepoOwner}/${RepoName}/releases/latest"
    Write-Output "[1/2] Trying GitHub API..." >&2
    $Headers = @{ "Accept" = "application/vnd.github+json" }
    if ($env:GITHUB_TOKEN) {
        $Headers["Authorization"] = "Bearer $env:GITHUB_TOKEN"
    }

    try {
        $Release = Invoke-RestMethod -Uri $ApiUrl -Headers $Headers -TimeoutSec 10 -ErrorAction Stop
        Write-Output "       Release: $($Release.tag_name)" >&2
        $Urls = $Release.assets | ForEach-Object { $_.browser_download_url }
        return $Urls
    } catch {
        if ($_.Exception.Message -match "rate limit") {
            Write-Output "       Rate limited by GitHub API." >&2
        } else {
            Write-Output "       API request failed: $_" >&2
        }
        return $null
    }
}

# ---- Strategy 2: HTML page scrape (no API, no rate limit) ----
function Get-UrlFromHtml {
    $PageUrl = "https://github.com/${RepoOwner}/${RepoName}/releases/latest"
    Write-Output "[2/2] Scraping release page (no rate limit)..." >&2

    try {
        $Html = Invoke-WebRequest -Uri $PageUrl -TimeoutSec 15 -UseBasicParsing -ErrorAction Stop
        # Extract all download URLs matching our patterns
        $Urls = [regex]::Matches($Html.Content,
            'https://github\.com/[^"<>]*?/_x64-(?:setup|en-US)\.(?:exe|msi)[^"<>]*'
        ) | ForEach-Object { $_.Value -replace '&amp;', '&' } | Select-Object -Unique
        if ($Urls) {
            Write-Output "       Found $($Urls.Count) matching link(s) on page." >&2
            return $Urls
        }
    } catch {
        Write-Output "       Page scrape failed: $_" >&2
    }
    return $null
}

# ---- Main: try strategies in order ----
$AllUrls = @()

# Strategy 1: API
$ApiUrls = Get-UrlFromApi
if ($ApiUrls) { $AllUrls += $ApiUrls }

# Strategy 2: HTML (always run as fallback, or supplement)
if (-not $AllUrls) {
    $HtmlUrls = Get-UrlFromHtml
    if ($HtmlUrls) { $AllUrls += $HtmlUrls }
}

if (-not $AllUrls) {
    Write-Error @"
Could not find any download URL.

Manual download:
  1. Open https://github.com/$RepoOwner/$RepoName/releases/latest
  2. Download the installer (train_helper_*_x64-setup.exe)
  3. Install and set: `$env:TRAIN_HELPER_BIN = '<path>\train_helper.exe'

Avoid rate limits next time:
  `$env:GITHUB_TOKEN = "ghp_xxxxxxxxxxxx"
"@
    exit 1
}

# Match by filename pattern
$AssetUrl = Find-AssetUrl $AllUrls "*_x64-setup.exe"
if (-not $AssetUrl) { $AssetUrl = Find-AssetUrl $AllUrls "*_x64_en-US.msi" }

if (-not $AssetUrl) {
    Write-Error "No matching asset (*_x64-setup.exe / *_x64_en-US.msi) found."
    Write-Output "Found URLs:" >&2
    $AllUrls | ForEach-Object { Write-Output "  $_" >&2 }
    exit 1
}

Write-Output "Matched: $AssetUrl" >&2

# ---- Download ----
$FileName = Split-Path $AssetUrl -Leaf
$TempDir = Join-Path $env:TEMP "train_helper_dl_$(Get-Random)"
New-Item -ItemType Directory -Force $TempDir | Out-Null
$InstallerPath = Join-Path $TempDir $FileName

Write-Output "Downloading $FileName ..." >&2
Invoke-WebRequest -Uri $AssetUrl -OutFile $InstallerPath -ErrorAction Stop

Write-Output ""
Write-Output "=============================================="
Write-Output "Downloaded: $InstallerPath"
Write-Output ""
Write-Output "Run the installer, then set:"
Write-Output '  $env:TRAIN_HELPER_BIN = "<install_dir>\train_helper.exe"'
Write-Output "=============================================="

# Auto-detect from common install locations
$PossiblePaths = @(
    $BinaryPath
    Join-Path $env:LOCALAPPDATA "train_helper\train_helper.exe"
    Join-Path ${env:ProgramFiles} "train_helper\train_helper.exe"
    "$HOME\AppData\Local\Programs\train_helper\train_helper.exe"
)
$Found = $PossiblePaths | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($Found) {
    Write-Output ""
    Write-Output "Found existing installation: $Found"
    $env:TRAIN_HELPER_BIN = $Found
}
