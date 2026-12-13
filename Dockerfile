ARG COMFYUI_VERSION=0.41.3
ARG COMFYUI_COMMIT=8713616fcc321624e306bbd36be5906203dcb0dc
ARG COMFYUI_GGUF_COMMIT=373048b8403a7820620065210a691263d4da0a61
ARG PYTORCH_IMAGE=nvidia/cuda:13.0.3-base-ubuntu24.04@sha256:7c7413a56200486f71f181cad9310f6fd31b6bb21816ade15fc9c1e1e927a5c1

FROM ${PYTORCH_IMAGE}
ARG COMFYUI_VERSION
ARG COMFYUI_COMMIT
ARG COMFYUI_GGUF_COMMIT

LABEL org.opencontainers.image.title="comfyui-extended" \
    org.opencontainers.image.description="ComfyUI with the PyTorch CUDA runtime" \
    org.opencontainers.image.source="https://github.com/mizucopo/comfyui-extended"

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates gcc git libc6-dev libgl1 libglib2.0-0t64 libgomp1 python3-dev python3-venv \
    && rm -rf /var/lib/apt/lists/*

RUN git init /opt/ComfyUI \
    && cd /opt/ComfyUI \
    && git remote add origin https://github.com/Comfy-Org/ComfyUI.git \
    && git fetch --depth 1 origin "refs/tags/v${COMFYUI_VERSION}" \
    && git checkout --detach FETCH_HEAD \
    && test "$(git rev-parse HEAD)" = "$COMFYUI_COMMIT"

# This fork accepts the qwen_image21 GGUF architecture.
RUN git init /opt/ComfyUI/custom_nodes/ComfyUI-GGUF \
    && cd /opt/ComfyUI/custom_nodes/ComfyUI-GGUF \
    && git remote add origin https://github.com/leejet/ComfyUI-GGUF.git \
    && git fetch --depth 1 origin "$COMFYUI_GGUF_COMMIT" \
    && git checkout --detach FETCH_HEAD \
    && test "$(git rev-parse HEAD)" = "$COMFYUI_GGUF_COMMIT"

RUN python3 -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    HOME=/tmp \
    HF_HOME=/models/huggingface

# PyPI supplies CUDA wheels and cuDNN on both amd64 and arm64. Use the
# CUDA base image to avoid shipping a second copy of the runtime libraries.
RUN python -m pip install --no-cache-dir --no-compile --only-binary=:all: \
        torch==2.14.1 torchvision==0.29.1 torchaudio==2.11.1 \
        -r /opt/ComfyUI/requirements.txt \
        -r /opt/ComfyUI/custom_nodes/ComfyUI-GGUF/requirements.txt \
    && python -m pip check

WORKDIR /opt/ComfyUI
EXPOSE 8188
ENTRYPOINT ["python", "main.py", "--listen", "0.0.0.0", "--port", "8188", "--disable-all-custom-nodes", "--whitelist-custom-nodes", "ComfyUI-GGUF", "--disable-partner-nodes"]
