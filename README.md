# 12306 Skill — Claude Code Skill for China Railway Tickets

A [Claude Code](https://claude.ai/code) skill that enables agents to query
China Railway (12306) train tickets via CLI.

> **⚠️ 当前仅支持 Windows x64。** macOS / Linux 计划后续支持。

## What It Does

When the user asks about Chinese train tickets — times, availability, routes —
the agent can invoke `train_helper query` from the terminal and present
results in natural language. No GUI needed.

## Installation

### 1. Install the skill

Copy the `12306skill/` directory to:
- **Claude Code plugins**: `~/.claude/plugins/12306skill/`
- **Project-local skills**: `<project>/.claude/skills/12306skill/`

### 2. Get the train_helper binary

**Option A — Download (recommended):**

```powershell
# Windows PowerShell
.\scripts\download.ps1
```

Uses GitHub API → HTML scrape fallback to fetch the latest release installer
(`*_x64-setup.exe` / `*_x64_en-US.msi`). Version numbers in filenames are
automatically ignored. No API token needed (HTML fallback has no rate limit).

**Option B — Build from source:**

```bash
cd ../train_helper    # sibling project
npm install
npm run build
cd src-tauri
cargo build --release
```

### 3. Set environment variable (optional)

```powershell
$env:TRAIN_HELPER_BIN = "D:\path\to\train_helper.exe"
```

If not set, the skill auto-detects the binary.

## Usage

Once installed, the skill triggers when the user mentions:
- 12306, train ticket, China railway
- 火车票, 高铁, 动车, 车次, 查询车票
- Checking seat availability, train schedules, etc.

The agent will then run the appropriate CLI command and present results.

## Project Structure

```
12306skill/
├── SKILL.md                  # Main skill definition (agent reads this)
├── README.md                 # This file (human reads this)
├── scripts/
│   ├── download.sh           # Download binary from GitHub Releases (bash)
│   ├── download.ps1          # Download binary from GitHub Releases (PowerShell)
│   ├── setup.sh              # Auto-detect/build binary (bash)
│   └── setup.ps1             # Auto-detect/build binary (PowerShell)
└── references/
    └── api-reference.md      # 12306 API endpoint quick reference
```

## Requirements

- **Windows x64** (only supported platform currently)
- `train_helper` binary (Tauri v2 + Vue 3 desktop app with CLI mode)
- Node.js 18+ and Rust 1.70+ (only if building from source)
- WebView2 (Windows 10+自带)

## License

MIT — same as the `train_helper` project.
