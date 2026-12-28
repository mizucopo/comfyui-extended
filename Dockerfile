ARG COMFYUI_VERSION=0.50.0
ARG COMFYUI_COMMIT=908b255d84823bcd8449ce149bdd1ef3706a6490
ARG COMFYUI_GGUF_COMMIT=6ea2651e7df66d7585f6ffee804b20e92fb38b8a
ARG PYTORCH_IMAGE=nvidia/cuda:13.2.1-base-ubuntu24.04@sha256:7be56e69d8ae7c3648b8fca009fa35980ecd9c6eefaafbff3ee8c224e0043eb5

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

RUN git init /opt/ComfyUI/custom_nodes/ComfyUI-GGUF \
    && cd /opt/ComfyUI/custom_nodes/ComfyUI-GGUF \
    && git remote add origin https://github.com/city96/ComfyUI-GGUF.git \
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
        torch==2.16.0 torchvision==0.29.2 torchaudio==2.11.1 \
        -r /opt/ComfyUI/requirements.txt \
        -r /opt/ComfyUI/custom_nodes/ComfyUI-GGUF/requirements.txt \
    && python -m pip check

WORKDIR /opt/ComfyUI
EXPOSE 8188
ENTRYPOINT ["python", "main.py", "--listen", "0.0.0.0", "--port", "8188", "--disable-all-custom-nodes", "--whitelist-custom-nodes", "ComfyUI-GGUF", "--disable-partner-nodes"]
