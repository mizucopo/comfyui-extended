#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  before)
    python3 -B -m unittest discover -s tests -v
    ;;
  after)
    : "${LOCAL_IMAGE:?the Docker quality workflow must set LOCAL_IMAGE}"
    sh tests/check-docker-startup.sh "$LOCAL_IMAGE"
    smoke_command=$(cat <<'SMOKE'
python -c 'import sys; sys.argv += ["--cpu", "--disable-all-custom-nodes", "--whitelist-custom-nodes", "ComfyUI-GGUF", "--disable-partner-nodes"];
import comfy.options; comfy.options.enable_args_parsing();
import asyncio, nodes; asyncio.run(nodes.init_external_custom_nodes());
assert "UnetLoaderGGUF" in nodes.NODE_CLASS_MAPPINGS;
assert nodes.NODE_CLASS_MAPPINGS["CheckpointLoaderSimple"] is nodes.CheckpointLoaderSimple;
assert "qwen_image" in nodes.CLIPLoader.INPUT_TYPES()["required"]["type"][0]'
SMOKE
)
    docker run --rm --entrypoint sh "$LOCAL_IMAGE" -eu -c "$smoke_command"
    ;;
  cleanup)
    # Both container checks already use --rm; there is no separate test resource.
    ;;
  *)
    printf 'Usage: %s before|after|cleanup\n' "$0" >&2
    exit 2
    ;;
esac
