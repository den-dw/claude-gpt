# The upstream image supplies LiteLLM and its proxy entrypoint.
FROM docker.litellm.ai/berriai/litellm:latest

# Claude Code sends Anthropic content-block arrays. Current LiteLLM builds can
# crash while converting a system message to a user message; fail the build if
# that implementation ever moves, rather than silently running unpatched.
COPY patches/patch_system_message_converter.py /tmp/patch_system_message_converter.py
RUN python /tmp/patch_system_message_converter.py
