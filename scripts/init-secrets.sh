#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="${LITELLM_IMAGE:-docker.litellm.ai/berriai/litellm:latest}"
TOKEN_DIR="$ROOT/secrets/chatgpt"

mkdir -p "$TOKEN_DIR"
chmod 700 "$ROOT/secrets" "$TOKEN_DIR"

# The proxy cannot complete device-code OAuth itself. This foreground container can.
# It writes only the refreshable OAuth token file into secrets/chatgpt/auth.json.
docker run --rm -it \
  --user "$(id -u):$(id -g)" \
  -e CHATGPT_TOKEN_DIR=/tokens/chatgpt \
  -e CHATGPT_AUTH_FILE=auth.json \
  -v "$TOKEN_DIR:/tokens/chatgpt" \
  --entrypoint python \
  "$IMAGE" \
  -c 'from litellm.llms.chatgpt.authenticator import Authenticator; Authenticator().get_access_token()'

chmod 600 "$TOKEN_DIR/auth.json"
printf '\nLogin completed. Token file: %s\n' "$TOKEN_DIR/auth.json"
