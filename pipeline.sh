#!/bin/bash
set -euo pipefail

# Load config
source .env

echo "==> Fetching new leads from Signals..."
LEADS=$(signals leads:list --business "$SIGNALS_BUSINESS_ID" --per-page 50 2>/dev/null)
COUNT=$(echo "$LEADS" | jq '.leads | length')
echo "    Found $COUNT leads"

if [ "$COUNT" -eq 0 ]; then
  echo "    No new leads. Done."
  exit 0
fi

echo "==> Creating prospects in Overloop..."
echo "$LEADS" | jq -c '.leads[].payload' | while read -r lead; do
  EMAIL=$(echo "$lead" | jq -r '.email // empty')
  FIRST=$(echo "$lead" | jq -r '.first_name // empty')
  LAST=$(echo "$lead" | jq -r '.last_name // empty')

  if [ -z "$EMAIL" ]; then
    continue
  fi

  echo "    Adding $EMAIL..."
  overloop prospects:create \
    --email "$EMAIL" \
    --first-name "$FIRST" \
    --last-name "$LAST" 2>/dev/null || echo "    (skipped -- may already exist)"
done

echo "==> Done. Enroll prospects in your campaign:"
echo "    overloop enrollments:create --campaign $OVERLOOP_CAMPAIGN_ID --prospect <id>"
