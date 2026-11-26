#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/scripts" "$TMP/secrets" "$TMP/bin"
cp "$ROOT/scripts/run-claude-code.sh" "$TMP/scripts/"
printf '%s\n' 'LITELLM_MASTER_KEY=sk-test' > "$TMP/secrets/proxy.env"
cat > "$TMP/bin/claude" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ "$ANTHROPIC_BASE_URL" == 'http://127.0.0.1:4000' ]]
[[ "$ANTHROPIC_AUTH_TOKEN" == 'sk-test' ]]
[[ "$ANTHROPIC_MODEL" == 'claude-sonnet-4-5' ]]
[[ "$ANTHROPIC_DEFAULT_OPUS_MODEL" == 'claude-opus-4-5' ]]
[[ "$ANTHROPIC_DEFAULT_HAIKU_MODEL" == 'claude-haiku-4-5' ]]
[[ "$ANTHROPIC_DEFAULT_SONNET_MODEL" == 'claude-sonnet-4-5' ]]
[[ "$#" == 2 && "$1" == '--resume' && "$2" == 'session id' ]]
EOF
chmod +x "$TMP/bin/claude"
PATH="$TMP/bin:$PATH" bash "$TMP/scripts/run-claude-code.sh" --resume 'session id'
rm "$TMP/secrets/proxy.env"
if PATH="$TMP/bin:$PATH" bash "$TMP/scripts/run-claude-code.sh" 2>/dev/null; then
  exit 1
fi
printf '%s\n' 'OK'
