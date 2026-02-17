#!/bin/bash
# AI coding using aider + Ollama (100% local, zero cost)

REPO_PATH="$1"
BRANCH_NAME="$2"
CODING_PROMPT="$3"
TICKET_KEY="$4"

# Validate inputs
if [ -z "$REPO_PATH" ] || [ -z "$BRANCH_NAME" ] || [ -z "$CODING_PROMPT" ]; then
  echo '{"status": "error", "message": "Missing required arguments: REPO_PATH BRANCH_NAME CODING_PROMPT [TICKET_KEY]"}'
  exit 1
fi

cd "$REPO_PATH" || {
  echo "{\"status\": \"error\", \"message\": \"Cannot access repo path: $REPO_PATH\"}"
  exit 1
}

# Ensure correct branch
git checkout "$BRANCH_NAME" 2>/dev/null

# Run aider with Ollama (local, free)
aider \
  --model "ollama_chat/qwen2.5-coder:14b" \
  --no-auto-commits \
  --no-git \
  --yes-always \
  --message "$CODING_PROMPT" \
  2>/tmp/aider-error.log

AIDER_EXIT=$?

if [ $AIDER_EXIT -ne 0 ]; then
  ERROR=$(tail -20 /tmp/aider-error.log)
  echo "{\"status\": \"error\", \"message\": \"aider failed\", \"details\": \"$ERROR\"}"
  exit 1
fi

# Get diff summary
DIFF_STAT=$(git diff --stat 2>/dev/null)
DIFF_FULL=$(git diff 2>/dev/null)
FILES_CHANGED=$(git diff --name-only 2>/dev/null | tr '\n' ', ')

if [ -z "$DIFF_STAT" ]; then
  echo '{"status": "error", "message": "No changes were made"}'
  exit 1
fi

# Output as JSON
if command -v jq >/dev/null 2>&1; then
  jq -n \
    --arg status "success" \
    --arg diff_stat "$DIFF_STAT" \
    --arg diff "$DIFF_FULL" \
    --arg files "$FILES_CHANGED" \
    --arg ticket "$TICKET_KEY" \
    '{status: $status, diff_stat: $diff_stat, diff: $diff, files_changed: $files, ticket: $ticket}'
else
  echo "{\"status\": \"success\", \"diff_stat\": \"$(echo "$DIFF_STAT" | head -20)\", \"files_changed\": \"$FILES_CHANGED\"}"
fi
