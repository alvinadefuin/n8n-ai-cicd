#!/bin/bash
# Git helper functions for n8n Execute Command nodes
# Each function returns JSON status for n8n parsing

# Usage: git-operations.sh <operation> [args...]
# Operations: create_branch, commit_changes, push_branch, get_diff_summary

set -o pipefail

create_branch() {
  local repo_path="$1"
  local branch_name="$2"
  local base_branch="${3:-main}"

  if [ -z "$repo_path" ] || [ -z "$branch_name" ]; then
    echo '{"status": "error", "message": "Usage: create_branch REPO_PATH BRANCH_NAME [BASE_BRANCH]"}'
    return 1
  fi

  cd "$repo_path" || {
    echo "{\"status\": \"error\", \"message\": \"Cannot access repo: $repo_path\"}"
    return 1
  }

  git fetch origin 2>/dev/null
  git checkout "$base_branch" 2>/dev/null
  git pull origin "$base_branch" 2>/dev/null

  if git checkout -b "$branch_name" 2>/dev/null; then
    echo "{\"status\": \"success\", \"branch\": \"$branch_name\", \"base\": \"$base_branch\"}"
  else
    echo "{\"status\": \"error\", \"message\": \"Failed to create branch: $branch_name\"}"
    return 1
  fi
}

commit_changes() {
  local repo_path="$1"
  local message="$2"

  if [ -z "$repo_path" ] || [ -z "$message" ]; then
    echo '{"status": "error", "message": "Usage: commit_changes REPO_PATH MESSAGE"}'
    return 1
  fi

  cd "$repo_path" || {
    echo "{\"status\": \"error\", \"message\": \"Cannot access repo: $repo_path\"}"
    return 1
  }

  git add -A 2>/dev/null
  DIFF_STAT=$(git diff --cached --stat 2>/dev/null)

  if [ -z "$DIFF_STAT" ]; then
    echo '{"status": "error", "message": "No changes to commit"}'
    return 1
  fi

  if git commit -m "$message" 2>/dev/null; then
    COMMIT_HASH=$(git rev-parse --short HEAD)
    echo "{\"status\": \"success\", \"commit\": \"$COMMIT_HASH\", \"message\": \"$message\"}"
  else
    echo '{"status": "error", "message": "Commit failed"}'
    return 1
  fi
}

push_branch() {
  local repo_path="$1"
  local branch_name="$2"

  if [ -z "$repo_path" ] || [ -z "$branch_name" ]; then
    echo '{"status": "error", "message": "Usage: push_branch REPO_PATH BRANCH_NAME"}'
    return 1
  fi

  cd "$repo_path" || {
    echo "{\"status\": \"error\", \"message\": \"Cannot access repo: $repo_path\"}"
    return 1
  }

  if git push -u origin "$branch_name" 2>/dev/null; then
    echo "{\"status\": \"success\", \"branch\": \"$branch_name\", \"pushed\": true}"
  else
    echo "{\"status\": \"error\", \"message\": \"Push failed for branch: $branch_name\"}"
    return 1
  fi
}

get_diff_summary() {
  local repo_path="$1"

  if [ -z "$repo_path" ]; then
    echo '{"status": "error", "message": "Usage: get_diff_summary REPO_PATH"}'
    return 1
  fi

  cd "$repo_path" || {
    echo "{\"status\": \"error\", \"message\": \"Cannot access repo: $repo_path\"}"
    return 1
  }

  FILES_CHANGED=$(git diff --name-only 2>/dev/null | tr '\n' ', ' | sed 's/,$//')
  DIFF_STAT=$(git diff --stat 2>/dev/null)
  INSERTIONS=$(git diff --shortstat 2>/dev/null | grep -o '[0-9]* insertion' | grep -o '[0-9]*' || echo "0")
  DELETIONS=$(git diff --shortstat 2>/dev/null | grep -o '[0-9]* deletion' | grep -o '[0-9]*' || echo "0")

  if command -v jq >/dev/null 2>&1; then
    jq -n \
      --arg status "success" \
      --arg files "$FILES_CHANGED" \
      --arg stat "$DIFF_STAT" \
      --arg ins "$INSERTIONS" \
      --arg del "$DELETIONS" \
      '{status: $status, files_changed: $files, diff_stat: $stat, insertions: $ins, deletions: $del}'
  else
    echo "{\"status\": \"success\", \"files_changed\": \"$FILES_CHANGED\"}"
  fi
}

# Route to the requested operation
OPERATION="$1"
shift

case "$OPERATION" in
  create_branch)  create_branch "$@" ;;
  commit_changes) commit_changes "$@" ;;
  push_branch)    push_branch "$@" ;;
  get_diff_summary) get_diff_summary "$@" ;;
  *)
    echo "{\"status\": \"error\", \"message\": \"Unknown operation: $OPERATION. Use: create_branch, commit_changes, push_branch, get_diff_summary\"}"
    exit 1
    ;;
esac
