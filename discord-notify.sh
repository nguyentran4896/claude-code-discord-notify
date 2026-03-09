#!/usr/bin/env bash
# Discord webhook notifications for Claude Code hooks
# Replace the URL below with your Discord webhook URL
WEBHOOK_URL="YOUR_DISCORD_WEBHOOK_URL_HERE"

# Exit silently if webhook not configured
[[ "$WEBHOOK_URL" == "YOUR_DISCORD_WEBHOOK_URL_HERE" ]] && exit 0

# Read JSON from stdin
INPUT=$(cat)

# Parse fields using jq, fall back to python3 if jq unavailable
if command -v jq &>/dev/null; then
  EVENT=$(echo "$INPUT" | jq -r '.hook_event_name // empty')
  CWD=$(echo "$INPUT" | jq -r '.cwd // empty')
  ASSISTANT_MSG=$(echo "$INPUT" | jq -r '.last_assistant_message // empty')
  NOTIFICATION=$(echo "$INPUT" | jq -r '.notification // empty')
  TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty')
  TOOL_ERROR=$(echo "$INPUT" | jq -r '.error // empty')
else
  parse_field() {
    python3 -c "import sys,json; d=json.loads(sys.stdin.read()); print(d.get('$1',''))" <<< "$INPUT"
  }
  EVENT=$(parse_field hook_event_name)
  CWD=$(parse_field cwd)
  ASSISTANT_MSG=$(parse_field last_assistant_message)
  NOTIFICATION=$(parse_field notification)
  TOOL_NAME=$(parse_field tool_name)
  TOOL_ERROR=$(parse_field error)
fi

# Extract project folder name from cwd
PROJECT=$(basename "$CWD")

# Build message based on event type
case "$EVENT" in
  Stop)
    SNIPPET="${ASSISTANT_MSG:0:200}"
    [[ ${#ASSISTANT_MSG} -gt 200 ]] && SNIPPET="${SNIPPET}..."
    MSG="**Task completed** in \`${PROJECT}\`
${SNIPPET}"
    ;;
  Notification)
    MSG="**Needs attention** in \`${PROJECT}\`
${NOTIFICATION}"
    ;;
  PostToolUseFailure)
    SNIPPET="${TOOL_ERROR:0:200}"
    [[ ${#TOOL_ERROR} -gt 200 ]] && SNIPPET="${SNIPPET}..."
    MSG="**Tool failed** in \`${PROJECT}\`
Tool: \`${TOOL_NAME}\`
${SNIPPET}"
    ;;
  *)
    exit 0
    ;;
esac

# Send to Discord — use env var + python3 for safe JSON escaping
DISCORD_MSG="$MSG" DISCORD_URL="$WEBHOOK_URL" python3 -c "
import json, os, urllib.request
data = json.dumps({'content': os.environ['DISCORD_MSG']}).encode()
req = urllib.request.Request(os.environ['DISCORD_URL'], data=data, headers={'Content-Type': 'application/json'})
urllib.request.urlopen(req)
" 2>/dev/null

exit 0
