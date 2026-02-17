# n8n AI CI/CD Workflow

> Fully automated, zero-cost CI/CD pipeline using n8n, Jira, GitHub, and open-source AI models. An AI Developer agent that picks up assigned Jira tickets, implements changes, and manages the full development lifecycle.

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Tech Stack (100% Free)](#tech-stack-100-free)
- [Prerequisites](#prerequisites)
- [Project Structure](#project-structure)
- [Phase 0: Setup & Configuration](#phase-0-setup--configuration)
- [Phase 1: Jira Webhook Trigger](#phase-1-jira-webhook-trigger)
- [Phase 2: Ticket Intelligence](#phase-2-ticket-intelligence)
- [Phase 3: Repo Detection & Branch Creation](#phase-3-repo-detection--branch-creation)
- [Phase 4: AI Coding via CLI](#phase-4-ai-coding-via-cli)
- [Phase 5: Dev Approval Gate](#phase-5-dev-approval-gate)
- [Phase 6: Commit, PR & Code Review](#phase-6-commit-pr--code-review)
- [Phase 7: Jira Status Management](#phase-7-jira-status-management)
- [Build Order (Recommended)](#build-order-recommended)
- [Testing Strategy](#testing-strategy)
- [AI Model Configuration](#ai-model-configuration)
- [Troubleshooting](#troubleshooting)

---

## Overview

### What This Does

When a Jira ticket is assigned to the "AI Developer" user:

1. Enriches the ticket with structured description, type classification, and labels
2. Detects which GitHub repo the work belongs to
3. Creates a feature branch
4. Uses local AI (Ollama + aider) to implement the changes
5. Sends diff to developer for approval (Slack/webhook)
6. On approval: commits, pushes, creates PR
7. Triggers AI code review on the PR
8. Updates Jira status and adds comments throughout

### Design Principles

- **Zero cost** — All AI runs locally (Ollama) or via free APIs (Groq/Gemini)
- **CLI over API for heavy AI tasks** — Coding and code review use local CLI tools to avoid context bloat in n8n
- **n8n AI nodes for lightweight tasks** — Ticket classification, repo detection (small context, free API)
- **Human-in-the-loop** — Dev approval required before any commits
- **Webhook-driven** — No polling; everything is event-triggered

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                      JIRA CLOUD                         │
│  Ticket assigned to "AI Developer" → fires webhook      │
└──────────────────────┬──────────────────────────────────┘
                       │ webhook
                       ▼
┌─────────────────────────────────────────────────────────┐
│                    n8n WORKFLOW                          │
│                                                         │
│  ┌─────────────┐  ┌──────────────┐  ┌───────────────┐  │
│  │  Webhook     │→│  AI: Enrich  │→│  AI: Detect    │  │
│  │  Trigger     │  │  Ticket      │  │  Repo          │  │
│  │             │  │ (Groq/Gemini)│  │ (Groq/Gemini) │  │
│  └─────────────┘  └──────────────┘  └───────┬───────┘  │
│                                              │          │
│  ┌─────────────┐  ┌──────────────┐  ┌───────▼───────┐  │
│  │  Wait for   │←│  Notify Dev  │←│  Ollama+aider  │  │
│  │  Approval   │  │  (Slack)     │  │  (local coding)│  │
│  └──────┬──────┘  └──────────────┘  └───────────────┘  │
│         │                                               │
│  ┌──────▼──────┐  ┌──────────────┐  ┌───────────────┐  │
│  │  Git Commit  │→│  Create PR   │→│  Ollama/Groq   │  │
│  │  + Push      │  │  (GitHub API)│  │  (code review) │  │
│  └─────────────┘  └──────────────┘  └───────────────┘  │
│                                                         │
│  All steps: Jira comments + status updates              │
└─────────────────────────────────────────────────────────┘
```

---

## Tech Stack (100% Free)

| Component | Tool | Cost |
|-----------|------|------|
| Workflow orchestration | n8n (self-hosted Docker) | Free |
| Issue tracking | Jira Cloud Free | Free (up to 10 users) |
| Source control | GitHub Free | Free (unlimited repos) |
| AI — lightweight tasks | Groq API (Llama 3.3 70B) | Free tier (6K req/day) |
| AI — lightweight tasks (alt) | Google Gemini API (2.0 Flash) | Free tier (15 RPM) |
| AI — coding | Ollama + aider (local) | Free (runs on your machine) |
| AI — code review | Ollama or Groq | Free |
| Notifications | Slack Free | Free |
| Webhook tunnel (dev) | ngrok Free | Free |
| **Total** | | **$0** |

### Hardware Requirements (for Ollama)

- **8GB RAM** → 7B models (basic tasks)
- **16GB RAM** → 14B models (good for coding) ← recommended minimum
- **32GB+ RAM** → 34B+ models (best quality)
- GPU optional but speeds things up significantly

---

## Prerequisites

### Accounts & Access

- [ ] **Jira Cloud Free** — Sign up at [atlassian.com](https://www.atlassian.com/software/jira/free)
- [ ] **GitHub Free** — Personal Access Token (PAT) with `repo` scope
- [ ] **Groq** — Free API key from [console.groq.com](https://console.groq.com)
- [ ] **Google AI Studio** (optional alt) — Free key from [aistudio.google.com](https://aistudio.google.com)
- [ ] **Slack Free** (optional) — For dev notifications

### Software to Install

```bash
# Docker (for n8n)
# https://docs.docker.com/get-docker/

# Ollama (for local AI coding)
curl -fsSL https://ollama.com/install.sh | sh

# Pull coding models
ollama pull qwen2.5-coder:14b      # Primary coding model (needs 16GB RAM)
# OR for lower RAM:
ollama pull qwen2.5-coder:7b       # Lighter alternative (needs 8GB RAM)
# OR alternative models:
ollama pull deepseek-coder-v2:16b   # Strong alternative

# aider (AI coding CLI tool — works with Ollama)
pip install aider-chat

# GitHub CLI (for PR operations)
# https://cli.github.com/

# ngrok (for webhook tunneling in local dev)
# https://ngrok.com/download
```

### API Tokens to Prepare

| Service | Token Type | How to Get |
|---------|-----------|------------|
| Jira | API Token | [id.atlassian.com/manage-profile/security](https://id.atlassian.com/manage-profile/security) |
| GitHub | PAT (fine-grained) | Settings → Developer settings → Personal access tokens |
| Groq | API Key | [console.groq.com/keys](https://console.groq.com/keys) |
| Gemini (optional) | API Key | [aistudio.google.com/apikey](https://aistudio.google.com/apikey) |

---

## Project Structure

```
n8n-ai-cicd/
├── README.md                     # This file
├── CLAUDE_CODE_INSTRUCTIONS.md   # Instructions for Claude Code sessions
├── workflows/
│   ├── main-workflow.json        # Export of the n8n workflow
│   └── sub-workflows/
│       ├── ticket-enrichment.json
│       ├── coding-pipeline.json
│       └── pr-review.json
├── config/
│   ├── repo-mapping.json         # Repo name → description mapping
│   ├── jira-config.json          # Project keys, status IDs, etc.
│   ├── models.json               # AI model configuration
│   └── .env.example              # Required environment variables
├── scripts/
│   ├── setup.sh                  # One-time setup (clone repos, install deps)
│   ├── clone-repos.sh            # Initial repo setup script
│   ├── ai-code.sh                # Wrapper for aider/Ollama coding
│   ├── ai-review.sh              # Wrapper for code review
│   └── git-operations.sh         # Git helper scripts
├── prompts/
│   ├── ticket-enrichment.md      # Prompt for ticket analysis
│   ├── repo-detection.md         # Prompt for repo matching
│   └── code-review.md            # Prompt for PR review
├── test/
│   ├── mock-jira-webhook.json    # Test payload for local testing
│   └── test-webhook.sh           # Script to simulate Jira webhook
└── docs/
    ├── jira-webhook-setup.md
    ├── n8n-credentials-setup.md
    └── architecture.md
```

---

## Phase 0: Setup & Configuration

### Step 0.1 — Start n8n Locally

```bash
# Option A: Docker (recommended)
docker run -it --rm \
  --name n8n \
  -p 5678:5678 \
  -v n8n_data:/home/node/.n8n \
  -e GENERIC_TIMEZONE="Asia/Manila" \
  n8nio/n8n

# Option B: npm
npm install -g n8n
n8n start

# n8n is now at http://localhost:5678
```

### Step 0.2 — Set Up Webhook Tunnel

Jira Cloud needs to reach your local n8n. Use ngrok:

```bash
ngrok http 5678
# Output: https://abc123.ngrok-free.app
# Use THIS URL as your Jira webhook base URL
```

Or use n8n's built-in tunnel:

```bash
n8n start --tunnel
```

### Step 0.3 — Create the "AI Developer" Jira User

1. In Jira Admin → User Management, invite a new user (e.g., `ai-developer@yourcompany.com`)
2. Give it access to your Jira project
3. **Note down the account ID** — go to their profile, it's in the URL: `/people/ACCOUNT_ID`
4. You'll use this ID to filter webhook events

### Step 0.4 — Configure Jira Webhook

1. Jira → Settings (gear icon) → System → Webhooks
2. Create new webhook:
   - **URL**: `https://YOUR-NGROK-URL.ngrok-free.app/webhook/jira-ai-trigger`
   - **Events**: Check `Issue → updated`
   - **JQL Filter** (optional): `project = YOUR_PROJECT`
3. Save

### Step 0.5 — Prepare Repo Workspace

```bash
# Create workspace directory
mkdir -p ~/ai-dev-workspace/repos

# Clone your repositories
cd ~/ai-dev-workspace/repos
git clone https://github.com/your-org/repo-1.git
git clone https://github.com/your-org/repo-2.git

# Configure git identity for the AI developer
git config --global user.name "AI Developer"
git config --global user.email "ai-developer@yourcompany.com"
```

### Step 0.6 — Create Repo Mapping File

```json
{
  "repos": [
    {
      "name": "repo-1",
      "github_full_name": "your-org/repo-1",
      "local_path": "~/ai-dev-workspace/repos/repo-1",
      "description": "Main frontend React app — handles UI, components, pages",
      "tech_stack": ["React", "TypeScript", "Tailwind"],
      "keywords": ["frontend", "UI", "component", "page", "styling", "layout"]
    },
    {
      "name": "repo-2",
      "github_full_name": "your-org/repo-2",
      "local_path": "~/ai-dev-workspace/repos/repo-2",
      "description": "Backend API — REST endpoints, database, authentication",
      "tech_stack": ["Node.js", "Express", "PostgreSQL"],
      "keywords": ["API", "endpoint", "database", "auth", "backend", "server"]
    }
  ]
}
```

### Step 0.7 — Set Up n8n Credentials

In n8n UI → Settings → Credentials:

**1. Jira API:**
- Type: Jira SW Cloud
- Email: your Jira email
- API Token: from Step 0.4
- Domain: `your-domain.atlassian.net`

**2. GitHub API:**
- Type: GitHub API
- Token: Your PAT

**3. Groq (as OpenAI-compatible):**
- Type: OpenAI-compatible (or HTTP Header Auth)
- Base URL: `https://api.groq.com/openai/v1`
- API Key: Your Groq key

**4. Google Gemini (alternative):**
- Type: Google Gemini
- API Key: Your Gemini key

### Step 0.8 — Verify Ollama is Running

```bash
# Check Ollama is serving
curl http://localhost:11434/api/tags
# Should list your pulled models

# Quick test
ollama run qwen2.5-coder:14b "Write a hello world in Python"
```

### Step 0.9 — Create Environment File

```bash
# config/.env.example
GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxxxxxx
JIRA_BASE_URL=https://your-domain.atlassian.net
JIRA_EMAIL=your-email@example.com
JIRA_API_TOKEN=xxxxxxxxxxxxxxxx
AI_DEV_ACCOUNT_ID=557058:xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
WORKSPACE_PATH=~/ai-dev-workspace/repos
OLLAMA_HOST=http://localhost:11434
GROQ_API_KEY=gsk_xxxxxxxxxxxxxxxxxxxx
SLACK_WEBHOOK_URL=https://hooks.slack.com/services/xxx/xxx/xxx
```

---

## Phase 1: Jira Webhook Trigger

### Node 1: Webhook (Trigger)

- **Type:** Webhook
- **Method:** POST
- **Path:** `jira-ai-trigger`
- **Response Mode:** Immediately (respond 200 to Jira right away)

**What Jira sends:**

```json
{
  "webhookEvent": "jira:issue_updated",
  "changelog": {
    "items": [
      {
        "field": "assignee",
        "fieldtype": "jira",
        "from": null,
        "fromString": null,
        "to": "ACCOUNT_ID",
        "toString": "AI Developer"
      }
    ]
  },
  "issue": {
    "key": "PROJ-123",
    "fields": {
      "summary": "Add dark mode toggle to settings page",
      "description": "Users should be able to toggle dark mode...",
      "issuetype": { "name": "Task" },
      "project": { "key": "PROJ" },
      "priority": { "name": "Medium" },
      "labels": [],
      "status": { "name": "To Do" }
    }
  }
}
```

### Node 2: IF (Filter — Only AI Developer Assignments)

```
Condition (AND):
  1. {{ $json.changelog.items[0].field }} === "assignee"
  2. {{ $json.changelog.items[0].to }} === "YOUR_AI_DEV_ACCOUNT_ID"
```

**True path** → continue workflow
**False path** → stop (do nothing)

### Testing Phase 1:

```bash
# Create test payload file: test/mock-jira-webhook.json
# Then simulate:
curl -X POST http://localhost:5678/webhook/jira-ai-trigger \
  -H "Content-Type: application/json" \
  -d @test/mock-jira-webhook.json
```

---

## Phase 2: Ticket Intelligence

### Node 3: AI Agent — Ticket Enrichment

**Type:** AI Agent (or Basic LLM Chain)

**Credential:** Groq (OpenAI-compatible) — Model: `llama-3.3-70b-versatile`
**Alternative:** Google Gemini — Model: `gemini-2.0-flash`

**System Prompt** (`prompts/ticket-enrichment.md`):

```
You are a technical project analyst. Given a Jira ticket's summary and description,
produce a structured analysis.

Respond ONLY with valid JSON, no markdown fences, no explanation:

{
  "type": "feature|bug|task|improvement|spike",
  "labels": ["label1", "label2"],
  "enriched_description": "A comprehensive, well-structured description with:\n- Context and background\n- Clear requirements\n- Technical notes and considerations\n- Acceptance criteria",
  "coding_prompt": "A clear, specific prompt that a coding AI can use to implement this. Be specific about what files to create/modify and what the expected behavior should be.",
  "estimated_complexity": "small|medium|large"
}

Rules:
- "type" must be exactly one of: feature, bug, task, improvement, spike
- "labels" should include relevant tech/domain tags (max 5)
- "coding_prompt" is the most important field — make it actionable and specific
- Keep "enriched_description" professional and well-formatted for Jira
```

**User Message:**

```
Ticket: {{ $json.issue.key }}
Summary: {{ $json.issue.fields.summary }}
Description: {{ $json.issue.fields.description || 'No description provided' }}
Current Type: {{ $json.issue.fields.issuetype.name }}
Project: {{ $json.issue.fields.project.key }}
Priority: {{ $json.issue.fields.priority.name }}
```

### Node 4: Parse JSON

Use a **Code** node to safely parse the AI response:

```javascript
const response = $input.first().json;
// The AI response might be in different fields depending on n8n AI node type
const text = response.output || response.text || JSON.stringify(response);

try {
  // Clean potential markdown fences
  const cleaned = text.replace(/```json\n?/g, '').replace(/```\n?/g, '').trim();
  const parsed = JSON.parse(cleaned);
  return { json: parsed };
} catch (e) {
  return { json: { error: 'Failed to parse AI response', raw: text } };
}
```

### Node 5: Jira — Update Issue

- **Operation:** Update Issue
- **Issue Key:** `{{ $('Webhook').item.json.issue.key }}`
- **Fields to update:**
  - Description: `{{ $json.enriched_description }}`
  - Labels: `{{ $json.labels }}`
  - (Issue type if needed — requires mapping type name to Jira type ID)

### Node 6: Jira — Add Comment

```
🤖 *AI Developer has picked up this ticket.*

*Classification:* {{ $json.type }}
*Estimated Complexity:* {{ $json.estimated_complexity }}
*Labels:* {{ $json.labels.join(', ') }}

_Analyzing repository and starting implementation..._
```

---

## Phase 3: Repo Detection & Branch Creation

### Node 7: Set Node (Repo Mapping)

Load your repo mapping. Easiest way in n8n is a **Set** node with the JSON pasted, or a **Read Binary File** → **Convert to JSON** if reading from disk.

### Node 8: AI Agent — Repo Detection

**Credential:** Groq — Model: `llama-3.3-70b-versatile`

**System Prompt** (`prompts/repo-detection.md`):

```
You are a repository routing system. Given a task description and a list of
repositories with descriptions and tech stacks, determine which single repository
this task belongs to.

Respond ONLY with valid JSON:
{
  "repo_name": "exact-repo-name-from-list",
  "confidence": "high|medium|low",
  "reasoning": "One sentence explanation"
}

If you cannot determine the repo with any confidence, set repo_name to null.
Only return ONE repo — the most relevant one.
```

**User Message:**

```
Task: {{ $('Parse JSON').item.json.coding_prompt }}
Ticket: {{ $('Webhook').item.json.issue.fields.summary }}

Available Repositories:
{{ JSON.stringify($('Set Repo Mapping').item.json.repos.map(r => ({
  name: r.name,
  description: r.description,
  tech_stack: r.tech_stack,
  keywords: r.keywords
})), null, 2) }}
```

### Node 9: IF — Confidence Check

- If `confidence === "low"` or `repo_name === null`:
  → Notify dev, ask which repo, use Wait node
- If `confidence === "high"` or `"medium"`:
  → Continue to branch creation

### Node 10: Code Node — Lookup Repo Details

```javascript
const repoName = $('AI Repo Detection').item.json.repo_name;
const repos = $('Set Repo Mapping').item.json.repos;
const repo = repos.find(r => r.name === repoName);

if (!repo) {
  throw new Error(`Repo "${repoName}" not found in mapping`);
}

// Build branch name
const ticketKey = $('Webhook').item.json.issue.key;
const type = $('Parse JSON').item.json.type;
const summary = $('Webhook').item.json.issue.fields.summary
  .toLowerCase()
  .replace(/[^a-z0-9\s]/g, '')
  .replace(/\s+/g, '-')
  .substring(0, 40);

const branchName = `${type}/${ticketKey}-${summary}`;

return {
  json: {
    ...repo,
    branch_name: branchName,
    ticket_key: ticketKey,
    type: type
  }
};
```

### Node 11: Execute Command — Create Branch

```bash
cd {{ $json.local_path }} && \
git fetch origin && \
git checkout main && \
git pull origin main && \
git checkout -b "{{ $json.branch_name }}" && \
git push -u origin "{{ $json.branch_name }}" && \
echo "BRANCH_CREATED:{{ $json.branch_name }}"
```

### Node 12: Jira — Add Comment

```
🤖 *Branch created:* `{{ $json.branch_name }}`
*Repository:* {{ $json.name }} ({{ $json.github_full_name }})

_Starting AI implementation..._
```

### Node 13: Jira — Transition to In Progress

Use the **Jira** node → **Transition Issue** operation.
You'll need the transition ID — get it via:

```
GET https://your-domain.atlassian.net/rest/api/3/issue/PROJ-123/transitions
```

---

## Phase 4: AI Coding via CLI

### Shell Script: `scripts/ai-code.sh`

```bash
#!/bin/bash
# AI coding using aider + Ollama (100% local, zero cost)

REPO_PATH="$1"
BRANCH_NAME="$2"
CODING_PROMPT="$3"
TICKET_KEY="$4"

# Validate inputs
if [ -z "$REPO_PATH" ] || [ -z "$BRANCH_NAME" ] || [ -z "$CODING_PROMPT" ]; then
  echo '{"status": "error", "message": "Missing required arguments"}'
  exit 1
fi

cd "$REPO_PATH" || exit 1

# Ensure correct branch
git checkout "$BRANCH_NAME" 2>/dev/null

# Option A: Using aider (recommended — it handles file edits natively)
aider \
  --model "ollama_chat/qwen2.5-coder:14b" \
  --no-auto-commits \
  --no-git \
  --yes-always \
  --message "$CODING_PROMPT" \
  2>/tmp/aider-error.log

AIDER_EXIT=$?

if [ $AIDER_EXIT -ne 0 ]; then
  ERROR=$(cat /tmp/aider-error.log | tail -20)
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

# Output as JSON (using jq if available, otherwise manual)
if command -v jq &> /dev/null; then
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
```

### Alternative: `scripts/ai-code-groq.sh` (if no local GPU)

```bash
#!/bin/bash
# AI coding using Groq API (for machines that can't run Ollama)
# Less capable than local aider but zero hardware requirements

REPO_PATH="$1"
BRANCH_NAME="$2"
CODING_PROMPT="$3"

cd "$REPO_PATH" || exit 1
git checkout "$BRANCH_NAME" 2>/dev/null

# Get relevant file context
# (Simple approach: list files, let AI decide what to modify)
FILE_TREE=$(find . -type f -not -path './.git/*' -not -path './node_modules/*' | head -50)

RESPONSE=$(curl -s https://api.groq.com/openai/v1/chat/completions \
  -H "Authorization: Bearer $GROQ_API_KEY" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"llama-3.3-70b-versatile\",
    \"messages\": [
      {\"role\": \"system\", \"content\": \"You are a coding assistant. Given a task and a file tree, output the exact file changes needed. For each file, output the FULL file content. Format: --- FILE: path/to/file ---\\n<full content>\\n--- END FILE ---\"},
      {\"role\": \"user\", \"content\": \"Task: $CODING_PROMPT\\n\\nFile tree:\\n$FILE_TREE\"}
    ],
    \"max_tokens\": 4096
  }")

# Parse and apply changes (simplified — you'd want more robust parsing)
echo "$RESPONSE" | jq -r '.choices[0].message.content' > /tmp/ai-changes.txt

# This is where you'd parse the FILE blocks and write them
# For PoC, you might need a helper script to apply changes
echo "{\"status\": \"needs_manual_apply\", \"output\": \"/tmp/ai-changes.txt\"}"
```

### Node 14: Execute Command — Run AI Coding

```bash
/path/to/scripts/ai-code.sh \
  "{{ $json.local_path }}" \
  "{{ $json.branch_name }}" \
  "{{ $('Parse JSON').item.json.coding_prompt }}" \
  "{{ $json.ticket_key }}"
```

**Important settings on this node:**
- **Timeout:** 600 seconds (AI coding can take a while)
- **Continue on error:** Yes (so you can handle failures in the next node)

### Node 15: Code Node — Parse Coding Result

```javascript
const output = $input.first().json;
let result;

try {
  result = JSON.parse(output.stdout || '{}');
} catch (e) {
  result = { status: 'error', message: 'Failed to parse output', raw: output.stdout };
}

return { json: result };
```

### Node 16: IF — Coding Success?

- `status === "success"` → continue to approval
- `status === "error"` → add Jira comment about failure, notify dev

---

## Phase 5: Dev Approval Gate

### Node 17: Slack — Send Diff for Review

If using Slack (recommended for PoC):

**Message:**

```
🤖 *AI Developer* completed work on *{{ $json.ticket_key }}*

*Branch:* `{{ $json.branch_name }}`
*Repo:* {{ $json.repo_name }}
*Files changed:* {{ $json.files_changed }}

*Diff summary:*
```{{ $json.diff_stat }}```

Review and respond:
✅ Approve: {{ $json.approve_url }}
❌ Reject: {{ $json.reject_url }}
```

### Alternative: Webhook-based approval (no Slack needed)

Use an n8n **Respond to Webhook** approach:
1. Generate unique approval URLs
2. Serve a simple HTML page with Approve/Reject buttons
3. The buttons call back to n8n

### Node 18: Wait (Approval Gate)

- **Type:** Wait → Resume on Webhook Call
- **Timeout:** 24 hours (configurable)
- This node **pauses the entire workflow** until the dev responds

The Wait node gives you a unique resume URL. Build your approve/reject URLs from it:

```
Approve: {resumeUrl}?action=approve
Reject:  {resumeUrl}?action=reject&feedback=YOUR_FEEDBACK
```

### Node 19: IF — Approved?

```
{{ $json.query.action }} === "approve"
```

**If rejected:**
- Extract feedback from `$json.query.feedback`
- Add Jira comment: "Changes rejected. Feedback: {feedback}. Reworking..."
- Loop back to Node 14 (Execute Command — AI Coding) with modified prompt that includes the feedback
- (Use n8n's loop/retry mechanism or a separate sub-workflow)

**If approved:**
- Continue to commit

---

## Phase 6: Commit, PR & Code Review

### Node 20: Execute Command — Git Commit + Push

```bash
cd {{ $json.local_path }} && \
git checkout {{ $json.branch_name }} && \
git add -A && \
git commit -m "{{ $json.type }}({{ $json.ticket_key }}): {{ $json.summary }}" && \
git push origin {{ $json.branch_name }} && \
echo "COMMITTED"
```

**Important:** Commit message should NOT mention Claude or AI as co-author.

### Node 21: Jira — Add Comment

```
🤖 *Changes committed and pushed.*

*Commit summary:*
{{ $json.diff_stat }}

*Files changed:* {{ $json.files_changed }}

_Waiting for developer decision on PR creation..._
```

### Node 22: Slack — Ask About PR

```
Changes for *{{ $json.ticket_key }}* have been committed to `{{ $json.branch_name }}`.

Should I create a Pull Request?
✅ [Create PR]({{ $json.pr_yes_url }})
⏭️ [Skip PR]({{ $json.pr_no_url }})
```

### Node 23: Wait (PR Decision)

Same pattern as the approval gate — Wait node pausing for webhook callback.

### Node 24: IF — Create PR?

**If yes:**

### Node 25: GitHub — Create Pull Request

- **Owner/Repo:** From repo mapping
- **Title:** `{{ $json.type }}({{ $json.ticket_key }}): {{ $json.summary }}`
- **Base:** `main`
- **Head:** `{{ $json.branch_name }}`
- **Body:**
  ```
  ## {{ $json.ticket_key }}: {{ $json.summary }}

  ### Changes
  {{ $json.diff_stat }}

  ### Files Modified
  {{ $json.files_changed }}

  ### Jira Ticket
  [{{ $json.ticket_key }}]({{ $json.jira_base_url }}/browse/{{ $json.ticket_key }})

  ---
  _This PR was created by AI Developer._
  ```

### Node 26: Execute Command — AI Code Review

```bash
#!/bin/bash
# scripts/ai-review.sh

REPO_PATH="$1"
PR_NUMBER="$2"
GITHUB_REPO="$3"

cd "$REPO_PATH" || exit 1

# Get PR diff using GitHub CLI
DIFF=$(gh pr diff "$PR_NUMBER" --repo "$GITHUB_REPO" 2>/dev/null)

# Use Ollama for review (free, local)
REVIEW=$(curl -s http://localhost:11434/api/generate \
  -d "{
    \"model\": \"qwen2.5-coder:14b\",
    \"prompt\": \"Review this pull request diff. Provide a structured review covering:\\n1. Code quality issues\\n2. Potential bugs\\n3. Security concerns\\n4. Suggestions for improvement\\n\\nFormat your review as markdown with severity levels: 🔴 Critical, 🟡 Warning, 🟢 Suggestion.\\n\\nDiff:\\n$DIFF\",
    \"stream\": false
  }" | jq -r '.response')

echo "$REVIEW"
```

**Or use Groq for faster review (still free):**

```bash
REVIEW=$(curl -s https://api.groq.com/openai/v1/chat/completions \
  -H "Authorization: Bearer $GROQ_API_KEY" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"llama-3.3-70b-versatile\",
    \"messages\": [
      {\"role\": \"system\", \"content\": \"You are a senior code reviewer. Review this PR diff and provide structured feedback with severity levels.\"},
      {\"role\": \"user\", \"content\": \"$DIFF\"}
    ]
  }" | jq -r '.choices[0].message.content')
```

### Node 27: GitHub — Create PR Comment

Post the AI review as a comment on the PR.

### Node 28: Jira — Add Comment + Transition

```
🤖 *Pull Request created:* [PR #{{ $json.pr_number }}]({{ $json.pr_url }})

AI code review has been posted on the PR.
Status → In Review
```

Transition Jira ticket to **"In Review"**.

---

## Phase 7: Jira Status Management

### Status Transitions Map

| Workflow Point | Jira Status | Jira Comment |
|---|---|---|
| AI picks up ticket | → In Progress | "AI Developer started work" |
| Branch created | (stays In Progress) | "Branch: `{branch}`" |
| Coding complete | (stays In Progress) | "Implementation complete, awaiting review" |
| Dev approved changes | (stays In Progress) | "Changes approved by developer" |
| PR created | → In Review | "PR: #{pr_number}" |
| Coding failed | (stays current) | "⚠️ Implementation failed — needs attention" |
| Changes rejected | (stays In Progress) | "Reworking based on feedback..." |

### Getting Jira Transition IDs

You need the numeric transition IDs for your specific project. Get them:

```bash
curl -u email@example.com:API_TOKEN \
  "https://your-domain.atlassian.net/rest/api/3/issue/PROJ-123/transitions" \
  | jq '.transitions[] | {id, name}'
```

Save these in `config/jira-config.json`:

```json
{
  "project_key": "PROJ",
  "transitions": {
    "in_progress": "21",
    "in_review": "31",
    "done": "41"
  },
  "ai_dev_account_id": "557058:xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
}
```

---

## Build Order (Recommended)

### Sprint 1: Foundation (Day 1-2)

```
[ ] Initialize GitHub repo with project structure
[ ] Install and start n8n locally (Docker)
[ ] Set up ngrok tunnel
[ ] Create Jira Cloud Free project
[ ] Create "AI Developer" Jira user
[ ] Configure Jira webhook
[ ] Set up n8n credentials (Jira, GitHub)
[ ] Build Phase 1: Webhook trigger + IF filter
[ ] Create test/mock-jira-webhook.json
[ ] TEST: Assign a test ticket → verify n8n receives webhook
```

### Sprint 2: Intelligence (Day 2-3)

```
[ ] Get Groq API key, set up in n8n as OpenAI-compatible credential
[ ] Write ticket enrichment prompt (prompts/ticket-enrichment.md)
[ ] Build Phase 2: AI enrichment node + JSON parsing
[ ] Add Jira update node (description, labels)
[ ] Add first Jira comment node
[ ] TEST: Assign ticket → verify enriched description in Jira
```

### Sprint 3: Repo & Branch (Day 3-4)

```
[ ] Create config/repo-mapping.json (start with 1-2 repos)
[ ] Write repo detection prompt
[ ] Build Phase 3: Repo detection + branch creation
[ ] Add Jira transition to "In Progress"
[ ] TEST: Assign ticket → verify correct repo detected + branch created
```

### Sprint 4: AI Coding (Day 4-6)

```
[ ] Install Ollama + pull qwen2.5-coder:14b
[ ] Install aider (pip install aider-chat)
[ ] Write and test scripts/ai-code.sh manually first
[ ] Build Phase 4: Execute Command node for coding
[ ] Add error handling IF node
[ ] TEST: Assign ticket with simple task → verify code changes made
```

### Sprint 5: Approval Loop (Day 6-7)

```
[ ] Set up Slack workspace (or webhook-based approval)
[ ] Build Phase 5: Slack notification with diff
[ ] Implement Wait node for approval gate
[ ] Build approve/reject routing
[ ] TEST: Full flow → coding → notification → approve → verify
```

### Sprint 6: PR & Review (Day 7-8)

```
[ ] Build Phase 6: Git commit + push
[ ] Implement PR creation via GitHub node
[ ] Write scripts/ai-review.sh
[ ] Build code review posting to PR
[ ] Implement "create PR?" prompt
[ ] TEST: Full end-to-end flow
```

### Sprint 7: Polish (Day 8-10)

```
[ ] Add all Jira status transitions
[ ] Add error handling + failure notifications at every phase
[ ] Build rejection → retry loop
[ ] Test with multiple repos (repo detection)
[ ] Export n8n workflow JSON to repo
[ ] Clean up prompts and documentation
[ ] Run 5+ tickets through the full pipeline
```

---

## Testing Strategy

### Test Payloads

Create `test/mock-jira-webhook.json`:

```json
{
  "webhookEvent": "jira:issue_updated",
  "timestamp": 1700000000000,
  "changelog": {
    "id": "12345",
    "items": [
      {
        "field": "assignee",
        "fieldtype": "jira",
        "from": null,
        "fromString": null,
        "to": "YOUR_AI_DEV_ACCOUNT_ID",
        "toString": "AI Developer"
      }
    ]
  },
  "issue": {
    "id": "10001",
    "key": "PROJ-1",
    "self": "https://your-domain.atlassian.net/rest/api/3/issue/10001",
    "fields": {
      "summary": "Add a welcome message to the README file",
      "description": "Add a friendly welcome message at the top of README.md. It should include the project name and a brief one-liner about what the project does.",
      "issuetype": {
        "name": "Task"
      },
      "project": {
        "key": "PROJ"
      },
      "priority": {
        "name": "Low"
      },
      "labels": [],
      "status": {
        "name": "To Do"
      }
    }
  }
}
```

### Test Script

Create `test/test-webhook.sh`:

```bash
#!/bin/bash
# Test the webhook trigger locally

N8N_WEBHOOK_URL="${1:-http://localhost:5678/webhook/jira-ai-trigger}"

echo "Sending test webhook to: $N8N_WEBHOOK_URL"

curl -X POST "$N8N_WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @test/mock-jira-webhook.json \
  -w "\nHTTP Status: %{http_code}\n"

echo "Done. Check n8n execution log."
```

### Recommended Test Tickets

| # | Summary | Tests |
|---|---------|-------|
| 1 | "Add date to README header" | Basic happy path |
| 2 | "Fix typo: 'recieve' → 'receive' in utils.js" | Bug classification |
| 3 | "Add input validation for email field" | Feature with specific scope |
| 4 | "Update API endpoint response format" | Repo detection (backend) |
| 5 | (Intentionally reject AI changes) | Rejection + retry loop |

---

## AI Model Configuration

### Model Selection Guide

```json
{
  "models": {
    "ticket_enrichment": {
      "provider": "groq",
      "model": "llama-3.3-70b-versatile",
      "reason": "Fast, free, good at analysis. Small prompt = low token usage."
    },
    "repo_detection": {
      "provider": "groq",
      "model": "llama-3.3-70b-versatile",
      "reason": "Simple classification task, speed matters more than depth."
    },
    "coding": {
      "provider": "ollama",
      "model": "qwen2.5-coder:14b",
      "reason": "Local, free, good coding ability. Via aider for file editing.",
      "fallback": "groq/llama-3.3-70b-versatile"
    },
    "code_review": {
      "provider": "ollama",
      "model": "qwen2.5-coder:14b",
      "reason": "Can read diffs well. Local = no cost for large diffs.",
      "fallback": "groq/llama-3.3-70b-versatile"
    }
  }
}
```

### Switching Models

To use **Gemini** instead of Groq in n8n:
1. Swap the credential on AI Agent nodes to Google Gemini
2. Model: `gemini-2.0-flash`
3. No other changes needed (prompts work the same)

To use a different **Ollama** model:
1. Pull it: `ollama pull modelname:size`
2. Update `scripts/ai-code.sh` model parameter
3. Update `scripts/ai-review.sh` model parameter

---

## Troubleshooting

### Common Issues

**Webhook not firing from Jira:**
- Check: Jira webhook logs (Settings → System → Webhooks → view logs)
- Check: ngrok is running and URL is correct
- Check: Webhook URL ends with your path (`/webhook/jira-ai-trigger`)

**n8n AI node returning garbage:**
- Check: Groq API key is valid (test at console.groq.com/playground)
- Check: System prompt explicitly says "respond ONLY with JSON"
- Fix: Add a Code node to clean markdown fences from response

**Ollama/aider coding failing:**
- Check: `ollama list` shows your model
- Check: `curl http://localhost:11434/api/tags` returns models
- Check: aider is installed (`aider --version`)
- Test manually first: `cd repo && aider --model ollama_chat/qwen2.5-coder:14b --message "your task"`

**Git push failing:**
- Check: GitHub PAT has `repo` scope
- Fix: Use HTTPS remote with token: `git remote set-url origin https://TOKEN@github.com/org/repo.git`
- Check: Branch name doesn't have invalid characters

**n8n Execute Command timeout:**
- Increase timeout on the node (default may be too low for AI coding)
- Set to 600+ seconds for coding tasks

**Jira transition failing:**
- Get valid transition IDs: `GET /rest/api/3/issue/{key}/transitions`
- Some transitions require specific fields (e.g., resolution)
- Check your Jira workflow allows the transition from current status

---

## Future Enhancements (Post-PoC)

- [ ] Multi-repo changes from single ticket
- [ ] Auto-generate tests alongside implementation
- [ ] Deployment trigger on PR merge
- [ ] Feedback learning loop (track rejections, improve prompts)
- [ ] Time/effort estimation before starting
- [ ] Large ticket decomposition into sub-tasks
- [ ] Dashboard showing AI developer metrics
- [ ] Support for GitLab in addition to GitHub

---

## License

MIT
