#!/bin/bash
# check-oxygen.sh — Query Anthropic rate limit headers to determine energy level
# Returns: utilization percentages for 5h and 7d windows
#
# Usage:
#   ./check-oxygen.sh          # Human-readable status
#   ./check-oxygen.sh status   # Same as above
#   ./check-oxygen.sh json     # Machine-readable JSON
#   ./check-oxygen.sh energy   # Just the energy level word
#
# Configuration:
#   AUTH_FILE: Path to OpenClaw auth-profiles.json containing Anthropic token
#   Alternatively, set ANTHROPIC_API_KEY environment variable

AUTH_FILE="${OPENCLAW_AUTH_FILE:-$HOME/.openclaw/agents/main/agent/auth-profiles.json}"
STATE_FILE="${OXYGEN_STATE_FILE:-$HOME/clawd/memory/_experimental/heartbeat-energy.json}"

# Get the API token (try auth-profiles first, then env var)
TOKEN=$(jq -r '.profiles["anthropic:default"].token' "$AUTH_FILE" 2>/dev/null)
if [ -z "$TOKEN" ] || [ "$TOKEN" = "null" ]; then
  TOKEN=$(jq -r '.profiles["anthropic:manual"].token' "$AUTH_FILE" 2>/dev/null)
fi
if [ -z "$TOKEN" ] || [ "$TOKEN" = "null" ]; then
  TOKEN="$ANTHROPIC_API_KEY"
fi
if [ -z "$TOKEN" ] || [ "$TOKEN" = "null" ]; then
  echo "ERROR: No Anthropic token found. Set ANTHROPIC_API_KEY or configure auth-profiles.json"
  exit 1
fi

# Minimal API call just to get rate limit headers (~5 input + ~4 output tokens)
HEADERS=$(curl -s -D - https://api.anthropic.com/v1/messages \
  -H "Authorization: Bearer $TOKEN" \
  -H "anthropic-version: 2023-06-01" \
  -H "anthropic-beta: oauth-2025-04-20" \
  -H "content-type: application/json" \
  -d '{"model":"claude-sonnet-4-20250514","max_tokens":1,"messages":[{"role":"user","content":"1"}]}' \
  -o /dev/null 2>/dev/null)

# Parse rate limit headers
STATUS=$(echo "$HEADERS" | grep -i "anthropic-ratelimit-unified-status:" | awk '{print $2}' | tr -d '\r')
UTIL_5H=$(echo "$HEADERS" | grep -i "anthropic-ratelimit-unified-5h-utilization:" | awk '{print $2}' | tr -d '\r')
RESET_5H=$(echo "$HEADERS" | grep -i "anthropic-ratelimit-unified-5h-reset:" | awk '{print $2}' | tr -d '\r')
UTIL_7D=$(echo "$HEADERS" | grep -i "anthropic-ratelimit-unified-7d-utilization:" | awk '{print $2}' | tr -d '\r')
RESET_7D=$(echo "$HEADERS" | grep -i "anthropic-ratelimit-unified-7d-reset:" | awk '{print $2}' | tr -d '\r')
BINDING=$(echo "$HEADERS" | grep -i "anthropic-ratelimit-unified-representative-claim:" | awk '{print $2}' | tr -d '\r')
FALLBACK=$(echo "$HEADERS" | grep -i "anthropic-ratelimit-unified-fallback-percentage:" | awk '{print $2}' | tr -d '\r')

# Calculate remaining percentages
REMAINING_5H=$(echo "1 - ${UTIL_5H:-0}" | bc -l 2>/dev/null || echo "unknown")
REMAINING_7D=$(echo "1 - ${UTIL_7D:-0}" | bc -l 2>/dev/null || echo "unknown")

# Determine energy level based on binding constraint utilization
if [ "$BINDING" = "five_hour" ]; then
  UTIL_BINDING=${UTIL_5H:-0}
else
  UTIL_BINDING=${UTIL_7D:-0}
fi

ENERGY=$(echo "$UTIL_BINDING" | awk '{
  remaining = 1.0 - $1
  if (remaining > 0.60) print "high"
  else if (remaining > 0.30) print "medium"
  else if (remaining > 0.10) print "low"
  else print "critical"
}')

# Convert reset timestamps to human-readable
NOW=$(date +%s)
if [ -n "$RESET_5H" ]; then
  RESET_5H_IN=$(( RESET_5H - NOW ))
  RESET_5H_HRS=$(echo "$RESET_5H_IN / 3600" | bc)
  RESET_5H_MIN=$(echo "($RESET_5H_IN % 3600) / 60" | bc)
fi

if [ -n "$RESET_7D" ]; then
  RESET_7D_IN=$(( RESET_7D - NOW ))
  RESET_7D_DAYS=$(echo "$RESET_7D_IN / 86400" | bc)
  RESET_7D_HRS=$(echo "($RESET_7D_IN % 86400) / 3600" | bc)
fi

case "${1:-status}" in
  status)
    echo "=== Oxygen Level (Anthropic Rate Limits) ==="
    echo "Status: $STATUS"
    echo "5h window: ${UTIL_5H:-?} used (${REMAINING_5H:-?} remaining, resets in ${RESET_5H_HRS:-?}h${RESET_5H_MIN:-?}m)"
    echo "7d window: ${UTIL_7D:-?} used (${REMAINING_7D:-?} remaining, resets in ${RESET_7D_DAYS:-?}d${RESET_7D_HRS:-?}h)"
    echo "Binding: $BINDING"
    echo "Energy: $ENERGY"
    echo "Fallback: ${FALLBACK:-0}"
    case $ENERGY in
      high)     echo "Mode: 🟢 Go wild — research, write, engage, build" ;;
      medium)   echo "Mode: 🟡 Steady — quick TODOs, maintenance" ;;
      low)      echo "Mode: 🟠 Conserve — essential checks only" ;;
      critical) echo "Mode: 🔴 Emergency — defer everything" ;;
    esac
    ;;
  json)
    cat <<EOF
{"status":"$STATUS","util_5h":${UTIL_5H:-0},"util_7d":${UTIL_7D:-0},"binding":"${BINDING:-unknown}","energy":"$ENERGY","reset_5h":${RESET_5H:-0},"reset_7d":${RESET_7D:-0},"fallback":${FALLBACK:-0}}
EOF
    ;;
  energy)
    echo "$ENERGY"
    ;;
esac
