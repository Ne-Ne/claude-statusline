# Setup on a fresh machine

## 0. Prerequisites

`bash`, `git` and `awk` are already there. `jq` probably isn't:

```sh
command -v jq || brew install jq              # macOS
command -v jq || sudo apt-get install -y jq   # Debian/Ubuntu
```

## 1. Install the script

```sh
mkdir -p ~/.claude
curl -fsSL https://raw.githubusercontent.com/Ne-Ne/claude-statusline/main/statusline.sh -o ~/.claude/statusline.sh && chmod +x ~/.claude/statusline.sh
```

## 2. Merge the settings

Create `~/.claude/settings.json` with `{}` if it doesn't exist, then add the
`statusLine` key — **preserve every existing key**:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh",
    "padding": 0
  }
}
```

## 3. Verify

**a. The settings file is still valid JSON:**

```sh
jq . ~/.claude/settings.json
```

**b. The script renders:**

```sh
printf '{"model":{"display_name":"Test"},"context_window":{"used_percentage":42,"context_window_size":200000,"current_usage":{"input_tokens":84000}},"cost":{"total_cost_usd":0.5,"total_duration_ms":125000},"workspace":{"current_dir":"."}}' | ~/.claude/statusline.sh
```

Expected: one line starting `◐ Test  [████░░░░░░] 42%`.

Then restart Claude Code.

## Updating later

This repo is the source of truth. Tweak the statusline → commit + push here → on every
other machine re-run the step 1 curl (or just say "update my statusline" in a Claude
Code session).
