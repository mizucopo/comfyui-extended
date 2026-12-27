#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 1 || -z $1 || $1 == -* ]]; then
  echo "Usage: $0 IMAGE" >&2
  exit 2
fi

image=$1
sh tests/check-docker-startup.sh "$image"

exec docker run --rm --network none -i --entrypoint python "$image" - <<'PY'
import asyncio
import os
import sys

import gguf
import google.protobuf
import sentencepiece
import torch
import torchaudio
import torchvision

# Check the installed GPU runtime even on CI runners without an NVIDIA GPU.
assert torch.backends.cuda.is_built()
assert torch.version.cuda == os.environ["CUDA_VERSION"].rsplit(".", 1)[0]
assert torch.backends.cudnn.is_available()

sys.argv += ["--cpu", "--disable-all-custom-nodes", "--whitelist-custom-nodes",
             "ComfyUI-GGUF", "--disable-partner-nodes"]
import comfy.options
comfy.options.enable_args_parsing()
import nodes

asyncio.run(nodes.init_external_custom_nodes())
for name in ("UnetLoaderGGUF", "UnetLoaderGGUFAdvanced", "CLIPLoaderGGUF",
             "DualCLIPLoaderGGUF", "TripleCLIPLoaderGGUF", "QuadrupleCLIPLoaderGGUF"):
    assert name in nodes.NODE_CLASS_MAPPINGS, name
for loader in (nodes.CheckpointLoaderSimple, nodes.CLIPLoader, nodes.VAELoader):
    assert nodes.NODE_CLASS_MAPPINGS[loader.__name__] is loader, loader.__name__
assert nodes.CLIPLoader.INPUT_TYPES()["required"]["type"][0]
PY
