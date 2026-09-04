# Deep Learning GPU Development Container
# Migrated to shared nvidia/cuda base (Python 3.12) with custom TF + PyTorch + CuPy wheels.
# Custom TF 2.20.0 with Pascal-through-Blackwell kernels (sm_60-sm_100).
# Requires host driver >= 570.x on Linux.
FROM nvidia/cuda:12.8.1-cudnn-runtime-ubuntu24.04@sha256:ac55d124da4882b497f732d8dfd9a702d5447a5f29d08d56da6f64f0a1eb34bc

LABEL org.opencontainers.image.source="https://github.com/gperdrizet/docker-images" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.authors="gperdrizet"

ARG IMAGE_VERSION=dev
ENV DEBIAN_FRONTEND=noninteractive
ENV LD_LIBRARY_PATH=/usr/local/cuda/lib64:/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}

# Update and install common utilities, create vscode user, and clean up apt caches
# Migrate CUDA APT signing key from legacy keyring to modern per-repo location
RUN if [ -f /etc/apt/trusted.gpg ]; then \
        cp /etc/apt/trusted.gpg /etc/apt/trusted.gpg.d/cuda-keyring.gpg && \
        rm -f /etc/apt/trusted.gpg; \
    fi && \
    chmod 1777 /tmp && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
        python3.12 \
        python3.12-dev \
        python3.12-venv \
        python3-pip \
        procps \
        screen \
        sudo \
        htop \
        bmon \
        curl \
        openssh-client \
        git \
        libopenmpi3t64 \
        libcusparselt0 \
        libgomp1 && \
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
    mkdir -p /workspace && \
    rm -f /usr/lib/python3.12/EXTERNALLY-MANAGED && \
    ln -s /usr/bin/python3.12 /usr/local/bin/python && \
    ln -s /usr/bin/python3.12 /usr/local/bin/python3 && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

# Copy and configure startup script
COPY motd.sh /usr/local/bin/motd.sh
RUN chmod +x /usr/local/bin/motd.sh && \
    echo 'source /usr/local/bin/motd.sh' >> /etc/bash.bashrc

# Upgrade pip
# --ignore-installed: base image pip was installed by apt (no RECORD file), skip uninstall
RUN pip install --no-cache-dir --root-user-action=ignore --upgrade pip --ignore-installed

# Install custom TensorFlow wheel with Pascal-through-Blackwell support
# No --no-deps: TF has Python-level dependencies (keras, protobuf, etc.)
ARG TF_CACHE_BUST=1
ARG TENSORFLOW_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/tensorflow-2.20.0-cu128-cp312/tensorflow-2.20.0.dev0+selfbuilt-cp312-cp312-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore ${TENSORFLOW_WHEEL_URL}

# Install custom PyTorch wheel with Pascal+ support from GitHub release
# --force-reinstall: overwrite any torch pulled in by TF dependencies
# --no-deps: preserve existing nvidia-*-cu12 CUDA packages from the base image
ARG PYTORCH_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/pytorch-2.11.0-cu128-cp312/torch-2.11.0-cp312-cp312-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore --force-reinstall --no-deps ${PYTORCH_WHEEL_URL}

# Install custom CuPy wheel with Pascal+ support from GitHub release
# --force-reinstall: ensure our wheel takes precedence over any PyPI cupy
# --no-deps: preserve existing nvidia-*-cu12 CUDA packages from the base image
ARG CUPY_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/cupy-13.6.0-cu128-cp312/cupy-13.6.0-cp312-cp312-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore fastrlock && \
    pip install --no-cache-dir --root-user-action=ignore --force-reinstall --no-deps ${CUPY_WHEEL_URL}

# Install remaining Python dependencies
COPY requirements.txt requirements.txt
RUN pip install --no-cache-dir --root-user-action=ignore -r requirements.txt

COPY README.md README.md
RUN echo "${IMAGE_VERSION}" > /etc/image-version

# Validate GPU imports at build time
RUN python3 -c "import torch; print('torch', torch.__version__, 'OK')"
RUN python3 -c "import cupy; print('cupy', cupy.__version__, 'OK')"
RUN python3 -c "import tensorflow as tf; print('tensorflow', tf.__version__, 'OK')"

EXPOSE 8888 6006

# docker build -t gperdrizet/deeplearning-nvidia:latest .
# docker push gperdrizet/deeplearning-nvidia:latest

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

# Install nvidia CUDA pip packages first so torchvision._C.so RPATH targets exist.
# Custom torch is installed after with --force-reinstall --no-deps to protect it from replacement.
ARG PYTORCH_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/pytorch-2.5.1-cu124-cp310/torch-2.5.1-cp310-cp310-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore \
        nvidia-cuda-runtime-cu12==12.4.127 \
        nvidia-cudnn-cu12==9.1.0.70 \
        pillow && \
    pip install --no-cache-dir --root-user-action=ignore --force-reinstall --no-deps ${PYTORCH_WHEEL_URL} && \
    pip install --no-cache-dir --root-user-action=ignore --no-deps \
        torchvision==0.20.1+cu124 --extra-index-url https://download.pytorch.org/whl/cu124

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