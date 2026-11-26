#!/usr/bin/env python3
"""Patch LiteLLM's system-message conversion for Anthropic content blocks.

Claude Code sends content as lists of typed blocks; an affected LiteLLM converter
concatenates that list with a string and raises TypeError. The replacement keeps
all textual instructions while ensuring no system role reaches the ChatGPT route.
"""

from __future__ import annotations

import ast
import os
from pathlib import Path

TARGET = Path(
    os.environ.get(
        "LITELLM_FACTORY_PATH",
        "/app/.venv/lib/python3.13/site-packages/litellm/litellm_core_utils/prompt_templates/factory.py",
    )
)

REPLACEMENT = '''def map_system_message_pt(messages: list) -> list:
    """Turn system messages into user context, including content-block arrays."""
    def _to_text(content) -> str:
        if isinstance(content, str):
            return content
        if isinstance(content, list):
            parts = []
            for block in content:
                if isinstance(block, dict):
                    text = block.get("text")
                    if text:
                        parts.append(str(text))
                elif isinstance(block, str):
                    parts.append(block)
            return "\\n".join(parts)
        return str(content)

    converted = []
    pending_system = []
    for original in messages:
        message = dict(original)
        if message.get("role") == "system":
            text = _to_text(message.get("content", ""))
            if text:
                pending_system.append(text)
            continue

        if pending_system:
            system_context = "\\n\\n".join(pending_system)
            pending_system = []
            if message.get("role") == "user":
                message["content"] = (
                    "Instructions for this conversation:\\n"
                    + system_context
                    + "\\n\\nUser request:\\n"
                    + _to_text(message.get("content", ""))
                )
            else:
                converted.append({"role": "user", "content": system_context})
        converted.append(message)

    if pending_system:
        converted.append({"role": "user", "content": "\\n\\n".join(pending_system)})
    return converted
'''

if not TARGET.exists():
    raise SystemExit(f"Expected LiteLLM module not found: {TARGET}")

source = TARGET.read_text()
tree = ast.parse(source)
target_node = next(
    (node for node in tree.body if isinstance(node, ast.FunctionDef) and node.name == "map_system_message_pt"),
    None,
)
if target_node is None:
    raise SystemExit("LiteLLM no longer contains map_system_message_pt; review the patch before building.")

lines = source.splitlines(keepends=True)
start = sum(len(line) for line in lines[: target_node.lineno - 1])
end = sum(len(line) for line in lines[: target_node.end_lineno])
patched = source[:start] + REPLACEMENT + source[end:]
ast.parse(patched)
TARGET.write_text(patched)
print(f"Patched {TARGET}")
