# claude-statusline

My custom [Claude Code](https://code.claude.com) status line. Single source of truth —
every machine installs from here.

```
◐ Opus 5  [████░░░░░░] 42% 84k/200k · ⎇ main* · 📋 my-plan · ⚙ usage · 2m
```

## What it shows

| Segment | Detail |
|---|---|
| `◐ model` | Model display name, parenthetical suffix stripped |
| `[████░░░░░░] 42%` | Context-window usage bar + %. Green <50%, yellow ≥50%, red ≥80% |
| `⚠` | Shown when the session exceeds 200k tokens |
| `84k/200k` | Tokens held in context (input + both cache buckets) / window size |
| `⎇ main*` | Git branch, `*` when the working tree is dirty |
| `📋 plan-name` | Current plan, clickable (OSC 8 → `file://`). Dim `planning…` while the plan document isn't on disk yet |
| `$0.50` | Session cost — **API-key sessions only** (gated on `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN`) |
| `⚙ usage` | Clickable link to the Anthropic usage dashboard |
| `2m` | Session duration |

## Requirements

- `bash`, `git`, `awk`
- `jq` — `brew install jq` (macOS) / `sudo apt-get install -y jq` (Debian/Ubuntu)
- A terminal with OSC 8 hyperlink support, for the clickable plan and usage links

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/Ne-Ne/claude-statusline/main/statusline.sh -o ~/.claude/statusline.sh && chmod +x ~/.claude/statusline.sh
```

Then merge into `~/.claude/settings.json` (preserve every existing key — only
add/replace `statusLine`):

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh",
    "padding": 0
  }
}
```

Full fresh-machine walkthrough incl. verification: [SETUP.md](SETUP.md).

## Update

Re-run the same curl command.

## License

MIT — see [LICENSE](LICENSE).
