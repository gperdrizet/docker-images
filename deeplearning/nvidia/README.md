# Deep learning GPU development environment

A ready-to-use deep learning environment with NVIDIA GPU support for VS Code. Includes both **PyTorch** and **TensorFlow** frameworks with **Pascal-through-Hopper GPU support** (GTX 10xx through RTX 30xx).

**Base image**: `nvcr.io/nvidia/tensorflow:24.08-tf2-py3`

> **Note:** This container is designed to be used as part of a VS Code Dev Container environment, not run directly. See the [full environment setup on GitHub](https://github.com/gperdrizet/deeplearning-devcontainer) for devcontainer configuration and usage instructions.

> **GPU compatibility note:** This image is based on NVIDIA's TensorFlow NGC 24.08 container which includes pre-compiled TF kernels for Pascal (CC 6.x) through Hopper (CC 9.x) GPUs. Pascal GPUs (GTX 10xx, P100) will JIT-compile missing kernels from PTX on first use after a container rebuild — this is one-time and takes 1–5 minutes. CUDA 12.6 requires host driver ≥ 555.x on Linux.

## 1. Features

- **Dual framework support:** Both TensorFlow 2.17 and PyTorch 2.5.1 pre-installed and GPU-ready
- **Wide Pascal GPU support:** Pre-compiled TF kernels for CC 6.0+ via NVIDIA NGC; PyTorch via custom wheel (sm_60-sm_90)
- **VS Code Dev Container ready:** Pre-configured `vscode` user for seamless devcontainer integration

## 2. Included software

| Component | Version |
|-----------|----------|
| Base Image | `nvcr.io/nvidia/tensorflow:24.08-tf2-py3` |
| TensorFlow | 2.17.x (NGC pre-installed) |
| Keras | 3.x |
| PyTorch | 2.5.1 (custom wheel, CUDA 12.4+, sm_60-sm_90) |
| Python | 3.10 |
| CUDA | 12.6 |
| GPU Support | Pascal through Hopper (sm_60 - sm_90) |

### 2.1. Additional Python packages
- `jupyterlab` - Notebook interface
- `pandas` 2.2.3 - Data manipulation
- `scikit-learn` 1.5.2 - Machine learning utilities
- `scipy` 1.13.1 - Scientific computing
- `numpy` 1.26.4 - Numerical computation
- `matplotlib` - Data visualization
- `seaborn` - Statistical data visualization
- `keras_tuner` - Hyperparameter tuning for Keras
- `optuna` - Hyperparameter optimization framework
- `ipywidgets` - Interactive widgets for Jupyter

## 3. Usage with VS Code Dev Containers

This image is designed for use with the [deeplearning-devcontainer](https://github.com/gperdrizet/deeplearning-devcontainer) repository, which provides ready-to-use VS Code Dev Container configurations. The `vscode` user (UID 1000) is pre-configured with sudo access for a seamless development experience.

## 4. Running directly with Docker

```bash
docker run --rm -it \
  --gpus all \
  -p 8888:8888 \
  -v $(pwd):/workspace \
  gperdrizet/deeplearning-nvidia:latest \
  jupyter lab --ip=0.0.0.0 --no-browser --allow-root
```

## 5. Custom TensorFlow wheen

- Binutils 2.42 Compilation: Default Ubuntu assembler binaries (as) lack support for AVX-VNNI vector instructions produced by GCC 13 during optimizations. Upgrading binutils resolves Assembler messages: Error: unrecognized instruction errors.

- Hermetic CUDA Isolation: Setting HERMETIC_CUDA_VERSION="12.8.0" forces Bazel to download sandboxed NVIDIA toolchains, while rm -rf /usr/local/cuda* prevents compiler path collisions with preinstalled base container SDKs.

- Context-Aware AST/Token Parsing: The inline patch_llvm.py script resolves GCC 13 ISO C++ template lookup errors without invalidating class member templates by checking token prefixes (., ->, ::, template).

- Multi-Stage Scratch Layer: Using FROM scratch as the final image stage separates compiled output wheels from multi-gigabyte build tools, producing a lightweight container optimized for host file extraction via docker cp.

## 6. Requirements

- Docker with NVIDIA GPU support and host driver >= 570.x
- NVIDIA Container Toolkit

## 7. License

See the [GitHub repository](https://github.com/gperdrizet/deeplearning-devcontainer) for license information.
