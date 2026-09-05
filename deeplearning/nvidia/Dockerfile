# Deep Learning GPU Development Container
# Shared nvidia/cuda 12.8.1 base (Ubuntu 24.04 + Python 3.12) with custom TF + PyTorch + CuPy wheels.
# Custom TF 2.20.0 with Pascal-through-Blackwell kernels (sm_60-sm_120).
# Requires host driver >= 570.x on Linux.
FROM nvidia/cuda:12.8.1-cudnn-runtime-ubuntu24.04@sha256:ac55d124da4882b497f732d8dfd9a702d5447a5f29d08d56da6f64f0a1eb34bc

LABEL org.opencontainers.image.source="https://github.com/gperdrizet/docker-images" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.authors="gperdrizet"

ARG IMAGE_VERSION=dev
ENV DEBIAN_FRONTEND=noninteractive
ENV LD_LIBRARY_PATH=/usr/local/cuda/lib64:/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}

# Update apt repositories, install system utilities, create 'vscode' user, and clean caches
RUN chmod 1777 /tmp && \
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
RUN pip install --no-cache-dir --root-user-action=ignore --upgrade pip --ignore-installed

# 1. Install custom TensorFlow wheel (resolves standard Python dependencies like keras, protobuf)
ARG TF_CACHE_BUST=1
ARG TENSORFLOW_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/tensorflow-2.20.0-cu128-cp312/tensorflow-2.20.0.dev0+selfbuilt-cp312-cp312-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore ${TENSORFLOW_WHEEL_URL}

# 2. Install custom PyTorch wheel
ARG PYTORCH_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/pytorch-2.11.0-cu128-cp312/torch-2.11.0-cp312-cp312-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore --force-reinstall --no-deps ${PYTORCH_WHEEL_URL}

# 3. Install custom CuPy wheel
ARG CUPY_WHEEL_URL=https://github.com/gperdrizet/docker-images/releases/download/cupy-13.6.0-cu128-cp312/cupy-13.6.0-cp312-cp312-linux_x86_64.whl
RUN pip install --no-cache-dir --root-user-action=ignore fastrlock && \
    pip install --no-cache-dir --root-user-action=ignore --force-reinstall --no-deps ${CUPY_WHEEL_URL}

# 4. Install remaining Python dependencies from requirements.txt
COPY requirements.txt requirements.txt
RUN pip install --no-cache-dir --root-user-action=ignore -r requirements.txt

COPY README.md README.md
RUN echo "${IMAGE_VERSION}" > /etc/image-version

# Validate GPU library imports at build time
RUN python3 -c "import torch; print('torch', torch.__version__, 'OK')"
RUN python3 -c "import cupy; print('cupy', cupy.__version__, 'OK')"
RUN python3 -c "import tensorflow as tf; print('tensorflow', tf.__version__, 'OK')"

EXPOSE 8888 6006