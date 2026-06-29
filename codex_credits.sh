#!/bin/bash
# Check Codex reset credits using the local Codex auth file via curl.

DEFAULT_AUTH_PATH="$HOME/.codex/auth.json"
DEFAULT_TIMEOUT=20
DEFAULT_URL="https://chatgpt.com/backend-api/wham/rate-limit-reset-credits"

show_help() {
  echo "Usage: $0 [--auth-path PATH] [--timeout SECONDS]"
  echo ""
  echo "Options:"
  echo "  --auth-path PATH     Path to the Codex auth.json file (default: ~/.codex/auth.json)"
  echo "  --timeout SECONDS    Request timeout in seconds (default: $DEFAULT_TIMEOUT)"
  echo "  -h, --help           Show this help message and exit"
}

# Convert an ISO 8601 or Unix timestamp to local time.
# Falls back to the raw value if parsing fails.
to_local_time() {
  local value="$1"
  [[ -z "$value" || "$value" == "null" ]] && echo "None" && return

  # Unix timestamp (seconds or milliseconds)
  if [[ "$value" =~ ^[0-9]+\.?[0-9]*$ ]]; then
    local int_val="${value%%.*}"
    if [[ ${#int_val} -ge 13 ]]; then
      int_val=$(( int_val / 1000 ))
    fi
    if date -r "$int_val" '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null; then
      return
    elif date -d "@$int_val" '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null; then
      return
    fi
    echo "$value"
    return
  fi

  # ISO 8601 string — strip trailing Z, fractional seconds, and timezone offset
  local clean="${value%Z}"
  clean="${clean%%+*}"
  clean="${clean%%.*}"

  # macOS date
  if date -j -f '%Y-%m-%dT%H:%M:%S' -u "$clean" '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null; then
    return
  fi
  # GNU/Linux date
  if date -d "$value" '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null; then
    return
  fi

  # Fallback: return raw value
  echo "$value"
}

AUTH_PATH="$DEFAULT_AUTH_PATH"
TIMEOUT="$DEFAULT_TIMEOUT"

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    --auth-path)
      if [[ -z "$2" ]]; then
        echo "Error: --auth-path requires a value." >&2
        exit 1
      fi
      AUTH_PATH="$2"
      shift 2
      ;;
    --timeout)
      if [[ -z "$2" ]]; then
        echo "Error: --timeout requires a value." >&2
        exit 1
      fi
      TIMEOUT="$2"
      shift 2
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      show_help >&2
      exit 1
      ;;
  esac
done

# Check for jq
if ! command -v jq &>/dev/null; then
  echo "Error: jq is required but not found." >&2
  echo "Install it with: brew install jq (macOS) or apt install jq (Linux)" >&2
  exit 1
fi

if [[ ! -f "$AUTH_PATH" ]]; then
  echo "Error: Codex auth file not found at $AUTH_PATH" >&2
  exit 1
fi

# Extract access_token from auth.json
TOKEN=$(jq -r '.tokens.access_token // empty' "$AUTH_PATH" 2>/dev/null)

if [[ -z "$TOKEN" ]]; then
  echo "Error: Could not find tokens.access_token in $AUTH_PATH" >&2
  exit 1
fi

# Request the rate limit endpoint using curl
RESP_FILE=$(mktemp)
trap 'rm -f "$RESP_FILE"' EXIT

HTTP_STATUS=$(curl -s -w "%{http_code}" -o "$RESP_FILE" \
  --max-time "$TIMEOUT" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Accept: application/json" \
  "$DEFAULT_URL")

if [[ "$HTTP_STATUS" -eq 401 ]]; then
  echo "HTTP 401: credentials are invalid or the Authorization header was rejected." >&2
  exit 1
elif [[ "$HTTP_STATUS" -lt 200 ]] || [[ "$HTTP_STATUS" -ge 300 ]]; then
  echo "HTTP $HTTP_STATUS" >&2
  echo "Request failed. Sensitive data was not printed." >&2
  exit 1
fi

# Format output
AVAILABLE=$(jq -r '.available_count // "null"' "$RESP_FILE")
echo "available_count: $AVAILABLE"
echo

CREDIT_COUNT=$(jq '.credits | length' "$RESP_FILE")
for (( i=0; i<CREDIT_COUNT; i++ )); do
  IDX=$((i + 1))
  STATUS=$(jq -r ".credits[$i].status // \"null\"" "$RESP_FILE")
  TITLE=$(jq -r ".credits[$i].title // \"null\"" "$RESP_FILE")
  GRANTED=$(jq -r ".credits[$i].granted_at // \"null\"" "$RESP_FILE")
  EXPIRES=$(jq -r ".credits[$i].expires_at // \"null\"" "$RESP_FILE")

  echo "credit #$IDX"
  echo " status: $STATUS"
  echo " title: $TITLE"
  echo " granted_at: $(to_local_time "$GRANTED")"
  echo " expires_at: $(to_local_time "$EXPIRES")"
done
