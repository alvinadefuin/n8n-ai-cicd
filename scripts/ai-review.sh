#!/bin/bash
# AI code review using Ollama (local) or Groq (cloud fallback)

REPO_PATH="$1"
PR_NUMBER="$2"
GITHUB_REPO="$3"

# Validate inputs
if [ -z "$REPO_PATH" ] || [ -z "$PR_NUMBER" ] || [ -z "$GITHUB_REPO" ]; then
  echo '{"status": "error", "message": "Usage: ai-review.sh REPO_PATH PR_NUMBER GITHUB_REPO"}'
  exit 1
fi

cd "$REPO_PATH" || {
  echo "{\"status\": \"error\", \"message\": \"Cannot access repo path: $REPO_PATH\"}"
  exit 1
}

# Get PR diff using GitHub CLI
DIFF=$(gh pr diff "$PR_NUMBER" --repo "$GITHUB_REPO" 2>/dev/null)

if [ -z "$DIFF" ]; then
  echo '{"status": "error", "message": "Could not retrieve PR diff"}'
  exit 1
fi

REVIEW_PROMPT="Review this pull request diff. Provide a structured review covering:
1. Code quality issues
2. Potential bugs
3. Security concerns
4. Suggestions for improvement

Format your review as markdown with severity levels: 🔴 Critical, 🟡 Warning, 🟢 Suggestion.

Diff:
$DIFF"

# Try Ollama first (local, free)
REVIEW=""
if curl -s http://localhost:11434/api/tags >/dev/null 2>&1; then
  REVIEW=$(curl -s http://localhost:11434/api/generate \
    -d "{
      \"model\": \"qwen2.5-coder:14b\",
      \"prompt\": $(echo "$REVIEW_PROMPT" | jq -Rs .),
      \"stream\": false
    }" | jq -r '.response // empty')
fi

# Fallback to Groq if Ollama didn't work
if [ -z "$REVIEW" ] && [ -n "$GROQ_API_KEY" ]; then
  REVIEW=$(curl -s https://api.groq.com/openai/v1/chat/completions \
    -H "Authorization: Bearer $GROQ_API_KEY" \
    -H "Content-Type: application/json" \
    -d "{
      \"model\": \"llama-3.3-70b-versatile\",
      \"messages\": [
        {\"role\": \"system\", \"content\": \"You are a senior code reviewer. Review this PR diff and provide structured feedback with severity levels.\"},
        {\"role\": \"user\", \"content\": $(echo "$DIFF" | jq -Rs .)}
      ]
    }" | jq -r '.choices[0].message.content // empty')
fi

if [ -z "$REVIEW" ]; then
  echo '{"status": "error", "message": "Both Ollama and Groq review failed"}'
  exit 1
fi

if command -v jq >/dev/null 2>&1; then
  jq -n \
    --arg status "success" \
    --arg review "$REVIEW" \
    --arg pr "$PR_NUMBER" \
    --arg repo "$GITHUB_REPO" \
    '{status: $status, review: $review, pr_number: $pr, repo: $repo}'
else
  echo "{\"status\": \"success\", \"review\": \"Review completed\"}"
fi
