#!/bin/bash
# Test the webhook trigger locally

N8N_WEBHOOK_URL="${1:-http://localhost:5678/webhook/jira-ai-trigger}"

echo "Sending test webhook to: $N8N_WEBHOOK_URL"

curl -X POST "$N8N_WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @test/mock-jira-webhook.json \
  -w "\nHTTP Status: %{http_code}\n"

echo "Done. Check n8n execution log."
