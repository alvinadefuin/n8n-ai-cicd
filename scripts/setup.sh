#!/bin/sh
# setup.sh — Check all prerequisites and report what's missing

set -e

MISSING=""
FOUND=""

check_cmd() {
  name="$1"
  cmd="$2"
  if command -v "$cmd" >/dev/null 2>&1; then
    version=$("$cmd" --version 2>/dev/null | head -1 || echo "installed")
    FOUND="$FOUND{\"name\": \"$name\", \"version\": \"$version\"},"
  else
    MISSING="$MISSING\"$name\","
  fi
}

check_cmd "docker" "docker"
check_cmd "ollama" "ollama"
check_cmd "aider" "aider"
check_cmd "gh" "gh"
check_cmd "ngrok" "ngrok"
check_cmd "jq" "jq"
check_cmd "curl" "curl"
check_cmd "git" "git"

# Check if Ollama is actually running
OLLAMA_RUNNING="false"
if curl -s http://localhost:11434/api/tags >/dev/null 2>&1; then
  OLLAMA_RUNNING="true"
fi

# Check if n8n is reachable
N8N_RUNNING="false"
if curl -s http://localhost:5678 >/dev/null 2>&1; then
  N8N_RUNNING="true"
fi

# Remove trailing commas
FOUND=$(echo "$FOUND" | sed 's/,$//')
MISSING=$(echo "$MISSING" | sed 's/,$//')

cat <<EOF
{
  "status": "complete",
  "found": [$FOUND],
  "missing": [$MISSING],
  "services": {
    "ollama_running": $OLLAMA_RUNNING,
    "n8n_running": $N8N_RUNNING
  }
}
EOF
