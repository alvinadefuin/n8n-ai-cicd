# CLAUDE.md — Project Settings for Claude Code

## Project Overview

n8n AI CI/CD pipeline: automated Jira ticket → AI coding → PR creation using n8n, Jira, GitHub, and open-source AI models (Ollama + aider).

## Rules

- **Never commit or push to `main`** — always use feature branches (`feat/`, `fix/`, `docs/`)
- **Never add Claude co-author attribution** in commit messages
- **Keep shell scripts POSIX-compatible** where possible
- **All scripts must return JSON** for n8n Execute Command node parsing
- **Prompts in `/prompts/` are the single source of truth** — n8n nodes reference these
- Test scripts manually before wiring into n8n

## Ignored Paths

Do not read, modify, commit, or include in PRs:

- `/scratch/` — local scratch/notes directory, not part of the project

## Project Structure

```
config/       — env vars, repo mapping, jira config, model config
scripts/      — shell scripts (ai-code, ai-review, git-operations, etc.)
prompts/      — AI prompt templates (enrichment, repo detection, code review)
workflows/    — n8n workflow JSON exports
test/         — mock payloads and test scripts
docs/         — setup guides and documentation
```

## Tech Stack

- **Orchestration:** n8n (self-hosted, Docker)
- **AI Models:** Ollama (local), Groq (cloud fallback)
- **AI Coding:** aider CLI
- **VCS:** GitHub (gh CLI)
- **Project Mgmt:** Jira
- **Notifications:** Slack (optional)

## Conventions

- Branch naming: `feat/<name>`, `fix/<name>`, `docs/<name>`
- Commit messages: concise, imperative tense, no Claude attribution
- Scripts should handle errors gracefully and return JSON status objects
- Config files use `.example` suffixes for templates (never commit real `.env`)
