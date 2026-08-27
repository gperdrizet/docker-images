# Deep Learning GPU Development Container
# NVIDIA TensorFlow 24.08 NGC image — TF with pre-compiled Pascal kernels, Python 3.10.
# PyTorch 2.5.1 custom wheel (Pascal through Hopper, sm_60-sm_90, cp310, CUDA 12.4).
# Note: no CuPy (cp310 wheel not available). Upgrade to cp312 stack when stable TF is ready.
FROM nvcr.io/nvidia/tensorflow:24.08-tf2-py3@sha256:f17bc8e4a88f59657dd44b8787dfeef2091ca2135db4c921e453752e948ca94f

LABEL org.opencontainers.image.source="https://github.com/gperdrizet/docker-images" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.authors="gperdrizet"

ARG IMAGE_VERSION=dev

# Update and install common utilities, create vscode user, and clean up apt caches
# Migrate CUDA APT signing key from legacy keyring to modern per-repo location
RUN if [ -f /etc/apt/trusted.gpg ]; then \
        cp /etc/apt/trusted.gpg /etc/apt/trusted.gpg.d/cuda-keyring.gpg && \
        rm -f /etc/apt/trusted.gpg; \
    fi && \
    chmod 1777 /tmp && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
        procps \
        screen \
        sudo \
        htop \
        bmon \
        curl \
        openssh-client \
        git && \
    mkdir -p /run/screen && chmod 777 /run/screen && \
    (userdel $(getent passwd 1000 | cut -d: -f1) 2>/dev/null || true) && \
    (groupdel $(getent group 1000 | cut -d: -f1) 2>/dev/null || true) && \
    groupadd --gid 1000 vscode && \
    useradd --uid 1000 --gid 1000 --shell /bin/bash --create-home vscode && \
    echo "vscode ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/vscode && \
    chmod 0440 /etc/sudoers.d/vscode && \
    mkdir -p /home/vscode && chown -R vscode:vscode /home/vscode && \
    echo 'export PATH="/home/vscode/.local/bin:$PATH"' >> /home/vscode/.bashrc && \
    echo 'export HF_HOME="/home/vscode/.cache/huggingface"' >> /home/vscode/.bashrc && \
    rm -rf /workspace/docker-examples /workspace/nvidia-examples && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

# Copy and configure startup script
COPY motd.sh /usr/local/bin/motd.sh
RUN chmod +x /usr/local/bin/motd.sh && \
    echo 'source /usr/local/bin/motd.sh' >> /etc/bash.bashrc && \
    mv /workspace/README.md /workspace/NVIDIA_README.md 2>/dev/null || true

# Upgrade pip
# --ignore-installed: base image pip was installed by apt (no RECORD file), skip uninstall
RUN pip install --no-cache-dir --root-user-action=ignore --upgrade pip --ignore-installed

# Install custom PyTorch wheel with Pascal+ support from GitHub release
# Note: 24.08 base uses Python 3.10 — wheel must be cp310
# --force-reinstall: overwrite any torch pulled in by requirements dependencies
# --no-deps: preserve existing CUDA packages from the base image
ARG PYTORCH_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/pytorch-2.5.1-cu124-cp310/torch-2.5.1-cp310-cp310-linux_x86_64.whl
ARG TORCHVISION_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/torchvision-0.20.1-cu124-cp310/torchvision-0.20.1a0+3ac97aa-cp310-cp310-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore --force-reinstall --no-deps ${PYTORCH_WHEEL_URL} && \
    pip install --no-cache-dir --root-user-action=ignore --no-deps ${TORCHVISION_WHEEL_URL} && \
    pip install --no-cache-dir --root-user-action=ignore pillow

# Install remaining Python dependencies
COPY requirements.txt requirements.txt
RUN pip install --no-cache-dir --root-user-action=ignore -r requirements.txt

COPY README.md README.md
RUN echo "${IMAGE_VERSION}" > /etc/image-version

# Validate imports at build time
RUN python3 -c "import torch; print('torch', torch.__version__, 'OK')"
RUN python3 -c "import tensorflow as tf; print('tensorflow', tf.__version__, 'OK')"

EXPOSE 8888 6006

# docker build -t gperdrizet/deeplearning-nvidia:latest .
# docker push gperdrizet/deeplearning-nvidia:latest