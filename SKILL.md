---
name: 12306
description: >
  Query China Railway (12306) train tickets via CLI. Search for trains between
  any two stations with departure date, filter by high-speed rail only or
  student tickets, and get results as a human-readable table or structured JSON.
  Triggers on: 12306, train ticket, 火车票, 高铁, 动车, 车次, 查询车票,
  China railway, bullet train, 抢票, ticket booking, search trains, check
  seat availability, 余票, 时刻表, train schedule. Use this skill whenever
  the user wants to look up Chinese train schedules, check ticket availability,
  or find trains between Chinese cities — even if they don't explicitly say
  "12306" or "train_helper".
user-invocable: true
argument-hint: "[command] [options]"
license: MIT
metadata:
  author: bb
  version: "1.0.0"
  category: tools
---

# 12306 — China Railway Ticket Query

Query 12306 (China Railway) train schedules and ticket availability through
the `train_helper` CLI. The CLI runs in headless mode — no GUI window opens,
making it ideal for use by agents or in scripts.

> **⚠️ 当前仅支持 Windows。** macOS / Linux 支持计划在后续版本中实现。

## User Invocation

Users can invoke this skill explicitly with the `/12306` slash command:

```
/12306 query --from 北京 --to 上海 --date 2026-07-01
/12306 query -f 北京 -t 上海 -d 2026-07-01 --gd --json
```

When invoked explicitly, parse the user's arguments after `/12306` and pass
them directly to the `train_helper` CLI. If the user provides only a natural
language query (e.g., `/12306 查一下明天北京到上海的火车`), extract the
parameters from the natural language and construct the CLI command yourself.

## Architecture

```
User prompt: "查一下明天北京到上海的高铁"
                    │
                    ▼
Agent (you): reads this skill
                    │
                    ▼
Shell: $TRAIN_HELPER_BIN query --from 北京 --to 上海 --date 2026-06-29 --gd
                    │
                    ▼
stdout: formatted table or JSON
                    │
                    ▼
Agent: parses output, presents to user in natural language
```

The skill is a thin orchestration layer — it tells you how to locate/invoke
the binary. All 12306 API logic lives inside `train_helper`.

## Prerequisites

### Download (recommended for end users)

The download script uses **two strategies** tried in order — no version number
hardcoded, and the HTML fallback has **no rate limit**.

**How it works (version-agnostic):**

```
Strategy 1 (API):  GET https://api.github.com/repos/FishNoNoNo/train_helper/releases/latest
                   → Parse JSON → find asset matching *_x64-setup.exe or *_x64_en-US.msi
                   ↓ (if rate-limited)
Strategy 2 (HTML): Scrape https://github.com/FishNoNoNo/train_helper/releases/latest
                   → Parse download links → match by same patterns
                   → NO rate limit, always works
```

**Matching priority:**

| Priority | Pattern | Type |
|----------|---------|------|
| 1 | `*_x64-setup.exe` | Windows installer |
| 2 | `*_x64_en-US.msi` | MSI installer (fallback) |

After downloading the installer, run it to install `train_helper.exe`, then
set the env var (or rely on auto-detection).

> **⚠️ 当前仅支持 Windows x64。**

**Avoiding API rate limits:** The HTML fallback doesn't need a token. But
if you want the faster API path every time, set a GitHub token:

```powershell
$env:GITHUB_TOKEN = "ghp_xxxxxxxxxxxx"    # PowerShell
```

```bash
export GITHUB_TOKEN="ghp_xxxxxxxxxxxx"    # bash
```

Create a token at: https://github.com/settings/tokens → "Generate new token (classic)"
→ no scopes needed for public repos.

### Build from source (if download unavailable)

The source lives at the sibling directory `../train_helper` relative to this
skill. The binary is a Tauri v2 app that supports a headless CLI mode.

**Prerequisites for building:**
- Node.js 18+
- Rust 1.70+ with `cargo`
- Platform WebView2 (Windows 10+自带; Linux 需 `libwebkit2gtk-4.1-dev`)

```bash
cd ../train_helper

# 1. Build the frontend
npm install
npm run build

# 2. Build the Rust backend (release)
cd src-tauri
cargo build --release
```

The compiled binary will be at:
- **Windows**: `src-tauri/target/release/train_helper.exe`
- **macOS/Linux**: `src-tauri/target/release/train_helper`

### Environment Variable (optional)

The skill auto-detects the binary. Set this only if auto-detection fails or you
installed the binary to a non-standard location.

```bash
export TRAIN_HELPER_BIN="/path/to/train_helper"          # bash / zsh
$env:TRAIN_HELPER_BIN = "D:\path\to\train_helper.exe"    # PowerShell
```

**Auto-detection order (checked on every invocation):**
1. `$TRAIN_HELPER_BIN` environment variable
2. `~/.local/bin/train_helper[.exe]` (installed by download script)
3. `../train_helper/src-tauri/target/release/train_helper[.exe]` (sibling project)
4. `which train_helper` / `Get-Command train_helper` (on PATH)

### Verify binary

Before running any query, verify the binary is functional:

```bash
"$TRAIN_HELPER_BIN" --help
# or: train_helper --help
```

If it prints the help text listing `query` and other subcommands, the binary
is ready. If it opens a GUI window instead, the binary is an old version
without CLI support — rebuild from the latest source.

### Login State (Optional)

**Querying tickets does NOT require login.** The CLI can search for trains
anonymously. Login is only needed for booking operations (future feature).

If the user wants to book tickets later, they must first log in through the
GUI once to persist cookies to `localStorage`. The CLI shares the same cookie
storage as the GUI.

## CLI Reference

### `query` — Search for trains

```bash
train_helper query --from <STATION> --to <STATION> --date <DATE> [FLAGS]
```

**Required arguments:**

| Argument | Short | Description | Example |
|----------|-------|-------------|---------|
| `--from` | `-f` | Departure station name (Chinese) | `北京`, `上海虹桥`, `杭州东` |
| `--to` | `-t` | Arrival station name (Chinese) | `上海`, `广州南`, `成都东` |
| `--date` | `-d` | Departure date | `2026-07-01` |

**Optional flags:**

| Flag | Description |
|------|-------------|
| `--student` | Search with student ticket eligibility |
| `--gd` | High-speed trains only (G/D/C prefixes, 高铁/动车/城际) |
| `--json` | Output as JSON instead of a human-readable table |

### Examples

```bash
# Basic search
train_helper query --from 北京 --to 上海 --date 2026-07-01

# Using short flags
train_helper query -f 北京 -t 上海 -d 2026-07-01

# High-speed trains only
train_helper query -f 北京 -t 上海 -d 2026-07-01 --gd

# Student tickets
train_helper query -f 北京 -t 上海 -d 2026-07-01 --student

# JSON output (for programmatic parsing)
train_helper query -f 北京 -t 上海 -d 2026-07-01 --json
```

## Output Format

### Table output (default)

```
车次       出发 → 到达                日期          发时    历时    二等座  一等座  硬卧    软卧    无座  状态
G101      北京南 → 上海虹桥            2026-07-01    06:10  4h30m  有      有      --      --      --    预订
G103      北京南 → 上海虹桥            2026-07-01    06:20  4h35m  32张    无      --      --      --    预订
D321      北京 → 上海                  2026-07-01    08:05  12h    有      有      --      --      --    预订
...
共 54 趟车次
```

**Column meanings:**

| Column | Meaning | Notes |
|--------|---------|-------|
| 车次 | Train number | G=高铁, D=动车, C=城际, K=快速, T=特快, Z=直达 |
| 出发 → 到达 | Route | Station names with arrow |
| 日期 | Date | Departure date |
| 发时 | Departure time | HH:MM format |
| 历时 | Duration | e.g. 4h30m, 12h |
| 二等座 | 2nd class | `有`=available, `N张`=N seats left, `--`=no such class, `无`=sold out |
| 一等座 | 1st class | Same as above |
| 硬卧 | Hard sleeper | Same as above |
| 软卧 | Soft sleeper | Same as above |
| 无座 | Standing | Same as above |
| 状态 | Status | `预订`=bookable, `起售`=not yet on sale, `候补`=waitlist only |

### JSON output (`--json`)

```json
[
  {
    "stationTrainCode": "G101",
    "trainNo": "240000G1010B",
    "fromStation": "北京南",
    "toStation": "上海虹桥",
    "startTime": "06:10",
    "endTime": "12:40",
    "useTime": "06:30",
    "trainDate": "2026-07-01",
    "tip": "预订",
    "canBook": true,
    "seat": {
      "secondClass": "有",
      "firstClass": "有",
      "topGrade": "--",
      "noSeat": "--",
      "hardSeat": "--",
      "hardSleeper": "--",
      "softSleeper": "--"
    },
    "secretStr": "...",
    "fromStationCode": "VNP",
    "toStationCode": "AOH",
    "locationCode": "G1"
  }
]
```

**Key JSON fields for agent analysis:**

| Field | Type | Meaning |
|-------|------|---------|
| `stationTrainCode` | string | Display train number (e.g. G101) |
| `fromStation` / `toStation` | string | Station names in Chinese |
| `startTime` / `endTime` | string | Departure/arrival times HH:MM |
| `useTime` | string | Duration HH:MM |
| `trainDate` | string | Departure date YYYY-MM-DD |
| `tip` | string | `预订`=bookable, `起售`=not yet on sale, `候补`=waitlist |
| `canBook` | boolean | Whether tickets can be booked now |
| `seat.*` | string | Seat availability per class |
| `secretStr` | string | Opaque token used for booking (keep for later) |

## Station Names

Station names are in **Chinese** and are the full station names as used on
12306. Common stations and their variations:

| City | Main Station(s) |
|------|-----------------|
| 北京 | 北京, 北京南, 北京西, 北京北, 北京东, 北京朝阳 |
| 上海 | 上海, 上海虹桥, 上海南, 上海西 |
| 广州 | 广州, 广州南, 广州东, 广州北 |
| 深圳 | 深圳, 深圳北, 深圳东 |
| 杭州 | 杭州, 杭州东, 杭州南, 杭州西 |
| 成都 | 成都, 成都东, 成都南, 成都西 |
| 武汉 | 武汉, 武昌, 汉口, 武汉东 |
| 南京 | 南京, 南京南 |
| 西安 | 西安, 西安北 |
| 重庆 | 重庆, 重庆北, 重庆西, 重庆南 |

When the user says "北京到上海" without specifying a station, use the main
city name (`北京`, `上海`). 12306 will return trains from all stations in
that city. For more specific queries (e.g. "北京南到上海虹桥"), pass the
exact station name.

A complete station database is embedded in the `train_helper` binary
(`src/data/station.ts`), so the CLI can look up any valid 12306 station by
its Chinese name.

## Agent Workflow

### 1. Parse user intent

Extract from the user's prompt:
- **From**: departure city/station
- **To**: arrival city/station
- **Date**: if relative ("tomorrow", "next Friday"), compute the actual date
- **Preferences**: high-speed only, specific seat class, etc.

### 2. Build and verify binary (first use)

Before the first query in a session, check that the binary is available.
Use this script to locate it:

```bash
# Auto-detect or verify the binary
scripts/setup.sh
```

If the binary is not found, build it from the sibling project:
```bash
cd ../train_helper && npm run build && cd src-tauri && cargo build --release
```

### 3. Run the query

Use `--json` when you need to filter/sort/analyze the results programmatically.
Use the default table format when just showing results to the user.

```bash
# PowerShell
& $env:TRAIN_HELPER_BIN query -f '<from>' -t '<to>' -d '<date>' --json

# Bash
"$TRAIN_HELPER_BIN" query -f '<from>' -t '<to>' -d '<date>' --json
```

Always quote station names — they contain Chinese characters and spaces.

### 4. Interpret and present results

Parse the output and present it to the user naturally:

- If `--json` was used, parse the JSON array. Sort/filter as needed.
- Highlight key info: number of trains, fastest option, seat availability.
- If the user is planning to book, note which trains have `canBook: true` and
  save the `secretStr` for potential later use.
- If status is `起售` (not yet on sale), explain that tickets aren't available
  yet and the system will auto-wait until the sale time.
- If 0 results, suggest checking station names or trying adjacent cities.

### 5. Error handling

| Symptom | Likely cause | Action |
|---------|-------------|--------|
| Binary not found | Not built yet | Build from source or set `TRAIN_HELPER_BIN` |
| `invalid station name` | Wrong station name | Check spelling, suggest alternatives |
| `query failed` | Network error / 12306 down | Wait and retry |
| Empty results | No trains on that route/date | Suggest nearby dates or stations |
| GUI window appears | Binary path points to old build | Rebuild with latest source that has CLI support |

## Limitations

- **Query only**: This version supports ticket search only. Booking via CLI is
  planned but not yet implemented (see TODO markers in the source).
- **No real-time monitoring**: The CLI runs once and exits. For periodic
  monitoring, wrap it in a shell loop or cron job.
- **12306 rate limits**: Excessive queries may trigger 12306 rate limiting.
  Space queries at least 1-2 seconds apart.
- **Station database accuracy**: The embedded station list may become outdated
  as 12306 adds or renames stations. Rebuild periodically from source.

## Future Commands (planned)

```
train_helper book       # Submit booking order
train_helper status     # Check order status
train_helper passenger  # Manage passenger list
```

These are marked as TODO in [src-tauri/src/cli.rs](../train_helper/src-tauri/src/cli.rs)
and [src/cli/runner.ts](../train_helper/src/cli/runner.ts).
