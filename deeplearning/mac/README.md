# Deep learning Mac (ARM64) development environment

A ready-to-use deep learning environment for Apple Silicon Macs (M1/M2/M3). Includes both **PyTorch** and **TensorFlow** frameworks. Built as a native `linux/arm64` image; it runs in Docker Desktop without Rosetta emulation.

> **Note:** GPU acceleration is not available inside Docker containers on Apple Silicon: Metal/MPS is a macOS-only framework with no Docker passthrough. This image provides native ARM64 CPU performance only.

> **Note:** This container is designed to be used as part of a VS Code Dev Container environment, not run directly. See the [full environment setup on GitHub](https://github.com/gperdrizet/deeplearning-devcontainer) for devcontainer configuration and usage instructions.

## 1. Features

- **Dual framework support:** Both TensorFlow 2.17 and PyTorch (CPU) pre-installed
- **Native ARM64:** no Rosetta emulation, runs at native speed on Apple Silicon
- **VS Code Dev Container ready:** Pre-configured `vscode` user for seamless devcontainer integration

## 2. Included software

| Component | Version |
|-----------|----------|
| Base Image | `python:3.10-slim` |
| Platform | `linux/arm64` |
| TensorFlow | 2.17.0 |
| Keras | 3.x |
| PyTorch | 2.5.1 (CPU, ARM64) |
| Python | 3.10 |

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
  --platform linux/arm64 \
  -p 8888:8888 \
  -v $(pwd):/workspace \
  gperdrizet/deeplearning-mac:latest \
  jupyter lab --ip=0.0.0.0 --no-browser --allow-root
```

## 5. Requirements

- Docker Desktop for Mac (Apple Silicon)

## 6. License

See the [GitHub repository](https://github.com/gperdrizet/deeplearning-devcontainer) for license information.
