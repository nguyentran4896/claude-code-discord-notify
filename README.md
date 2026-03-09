# Claude Code Discord Notifications

Get Discord notifications when Claude Code finishes a task, needs your attention, or encounters an error — so you can step away while it works.

![Discord notification example](https://img.shields.io/badge/Discord-Notifications-5865F2?logo=discord&logoColor=white)

## What You Get

| Event | Discord Message |
|-------|----------------|
| **Task completed** | Shows the last ~200 chars of Claude's response |
| **Needs attention** | Claude is waiting for permission or input |
| **Tool failed** | Tool name + error snippet |

Each message includes the project folder name for context.

## Prerequisites

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) installed
- Python 3 (pre-installed on macOS)
- A Discord webhook URL ([how to create one](#create-a-discord-webhook))

## Quick Setup

```bash
git clone https://github.com/nguyentran4896/claude-code-discord-notify.git
cd claude-code-discord-notify
bash setup.sh
```

The setup script will:
1. Ask for your Discord webhook URL
2. Install the notification script to `~/.claude/discord-notify.sh`
3. Add hooks to your `~/.claude/settings.json`

**Restart Claude Code after setup** (hooks load at session start).

## Manual Setup

If you prefer to set things up yourself:

### 1. Copy the script

```bash
cp discord-notify.sh ~/.claude/discord-notify.sh
chmod +x ~/.claude/discord-notify.sh
```

### 2. Add your webhook URL

Edit `~/.claude/discord-notify.sh` and replace `YOUR_DISCORD_WEBHOOK_URL_HERE` on line 4 with your webhook URL.

### 3. Add hooks to settings

Add this to your `~/.claude/settings.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/discord-notify.sh",
            "timeout": 5000,
            "async": true
          }
        ]
      }
    ],
    "Notification": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/discord-notify.sh",
            "timeout": 5000,
            "async": true
          }
        ]
      }
    ],
    "PostToolUseFailure": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/discord-notify.sh",
            "timeout": 5000,
            "async": true
          }
        ]
      }
    ]
  }
}
```

If you already have a `settings.json`, merge the `hooks` key into it.

### 4. Restart Claude Code

Hooks are captured at session startup.

## Create a Discord Webhook

1. Open Discord and go to the channel where you want notifications
2. Click the gear icon (Edit Channel) → **Integrations** → **Webhooks**
3. Click **New Webhook**, name it (e.g., "Claude Code")
4. Click **Copy Webhook URL**

The URL looks like: `https://discord.com/api/webhooks/XXXX/YYYY`

## Testing

```bash
# Test manually — should send a message to your Discord channel
echo '{"hook_event_name":"Stop","cwd":"/test/project","last_assistant_message":"Hello world"}' \
  | bash ~/.claude/discord-notify.sh
```

Then in Claude Code, do any simple task and verify the notification arrives when it completes.

## How It Works

Claude Code [hooks](https://docs.anthropic.com/en/docs/claude-code/hooks) pass event data as JSON to stdin. The script:

1. Parses the JSON (using `jq` if available, otherwise `python3`)
2. Formats a message based on the event type
3. Sends it to Discord via webhook using `python3` for safe JSON escaping

All hooks run with `async: true` so they never slow down Claude.

## Uninstall

```bash
rm ~/.claude/discord-notify.sh
```

Then remove the `hooks` section from `~/.claude/settings.json`.

## License

MIT
