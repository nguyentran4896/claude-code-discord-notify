#!/usr/bin/env bash
# Automated setup for Claude Code Discord notifications
set -e

CLAUDE_DIR="$HOME/.claude"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"
NOTIFY_SCRIPT="$CLAUDE_DIR/discord-notify.sh"

echo "=== Claude Code Discord Notifications Setup ==="
echo

# 1. Check prerequisites
if ! command -v python3 &>/dev/null; then
  echo "ERROR: python3 is required but not found."
  exit 1
fi

# 2. Prompt for webhook URL
read -rp "Paste your Discord webhook URL: " WEBHOOK_URL

if [[ -z "$WEBHOOK_URL" || "$WEBHOOK_URL" != https://discord.com/api/webhooks/* ]]; then
  echo "ERROR: Invalid webhook URL. It should start with https://discord.com/api/webhooks/"
  exit 1
fi

# 3. Copy and configure the notification script
echo
echo "Installing discord-notify.sh to $NOTIFY_SCRIPT ..."
cp "$SCRIPT_DIR/discord-notify.sh" "$NOTIFY_SCRIPT"
sed -i.bak "s|YOUR_DISCORD_WEBHOOK_URL_HERE|$WEBHOOK_URL|" "$NOTIFY_SCRIPT" && rm -f "$NOTIFY_SCRIPT.bak"
chmod +x "$NOTIFY_SCRIPT"
echo "Done."

# 4. Update settings.json with hooks
echo "Updating $SETTINGS_FILE ..."

if [[ ! -f "$SETTINGS_FILE" ]]; then
  # Create minimal settings with hooks
  cat > "$SETTINGS_FILE" << 'SETTINGS_EOF'
{
  "hooks": {
    "Stop": [{ "hooks": [{ "type": "command", "command": "bash ~/.claude/discord-notify.sh", "timeout": 5000, "async": true }] }],
    "Notification": [{ "hooks": [{ "type": "command", "command": "bash ~/.claude/discord-notify.sh", "timeout": 5000, "async": true }] }],
    "PostToolUseFailure": [{ "hooks": [{ "type": "command", "command": "bash ~/.claude/discord-notify.sh", "timeout": 5000, "async": true }] }]
  }
}
SETTINGS_EOF
  echo "Created new settings.json with hooks."
else
  # Merge hooks into existing settings using python3
  python3 << 'PYEOF'
import json, sys

HOOKS = {
    "Stop": [{"hooks": [{"type": "command", "command": "bash ~/.claude/discord-notify.sh", "timeout": 5000, "async": True}]}],
    "Notification": [{"hooks": [{"type": "command", "command": "bash ~/.claude/discord-notify.sh", "timeout": 5000, "async": True}]}],
    "PostToolUseFailure": [{"hooks": [{"type": "command", "command": "bash ~/.claude/discord-notify.sh", "timeout": 5000, "async": True}]}],
}

settings_path = sys.argv[1] if len(sys.argv) > 1 else ""
import os
settings_path = os.path.expanduser("~/.claude/settings.json")

with open(settings_path) as f:
    settings = json.load(f)

if "hooks" in settings:
    print("WARNING: 'hooks' key already exists in settings.json.")
    print("Merging new hook events (existing events will NOT be overwritten).")
    for event, config in HOOKS.items():
        if event not in settings["hooks"]:
            settings["hooks"][event] = config
            print(f"  Added: {event}")
        else:
            print(f"  Skipped (already exists): {event}")
else:
    settings["hooks"] = HOOKS
    print("Added hooks section.")

with open(settings_path, "w") as f:
    json.dump(settings, f, indent=2)
    f.write("\n")
PYEOF
fi

echo
echo "=== Setup complete! ==="
echo
echo "IMPORTANT: Restart Claude Code for hooks to take effect."
echo
echo "To test, run:"
echo "  echo '{\"hook_event_name\":\"Stop\",\"cwd\":\"/test/project\",\"last_assistant_message\":\"Hello world\"}' | bash ~/.claude/discord-notify.sh"
echo
echo "You should see a message appear in your Discord channel."
