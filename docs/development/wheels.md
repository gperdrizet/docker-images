# Building custom wheels

The NVIDIA images use custom-built wheels for wide GPU architecture support (Pascal through Blackwell, sm_60-sm_100). Pre-built wheels are hosted on GitHub Releases and downloaded during image build; wheel builds are infrequent and manual.

## When to rebuild

- Upgrading PyTorch or CuPy version
- Adding or removing GPU architecture support
- Updating the CUDA version in a base image

---

## TensorFlow wheel (PARKED — not currently used)

**Status**: The custom TF wheel approach is blocked by a TF linker version script issue that hides required LLVM symbols. `deeplearning-nvidia` currently uses the NGC 24.08 base image which provides pre-compiled TF 2.17.x kernels for Pascal. See `docs/development/pascal-blackwell-plan.md` for the full migration plan and blocking issue.

The builder infrastructure remains in place for the eventual fix:

| Image | Python | CUDA | Architectures |
|-------|--------|------|---------------|
| deeplearning-nvidia (future) | 3.12 | 12.8 | sm_60 through sm_90, `compute_90` PTX |

```bash
make build-tensorflow-wheel
make extract-tensorflow-wheel
make release-tensorflow-wheel
```

## PyTorch wheel

There are two PyTorch wheel families — cp310 for deeplearning and cp312 for all other nvidia images:

| Image | Python | CUDA | Wheel |
|-------|--------|------|-------|
| deeplearning-nvidia | 3.10 | 12.4 compat | `torch-2.5.1-cp310-cp310-linux_x86_64.whl` (existing release) |
| llms-nvidia | 3.12 | 12.8 | `torch-2.11.0-cp312-cp312-linux_x86_64.whl` |
| kaggle-nvidia | 3.12 | 12.8 | `torch-2.10.0-cp312-cp312-linux_x86_64.whl` (pinned to match Kaggle) |

The cp310 wheel for deeplearning is an existing GitHub Release (`pytorch-2.5.1-cu124-cp310`) and does not need rebuilding unless the deeplearning family migrates to Python 3.12.

### Build commands

| Command | Description |
|---------|-------------|
| `make build-pytorch-wheel` | Build shared PyTorch wheel (Python 3.12, CUDA 12.8) |
| `make extract-pytorch-wheel` | Extract wheel from builder container to `./wheels/` |

Override defaults via environment variables:

```bash
make build-pytorch-wheel PYTORCH_VERSION=2.12.0
make build-pytorch-wheel MAX_JOBS=8
make build-pytorch-wheel CUDA_ARCH_LIST="7.0;7.5;8.0;8.6"
```

### Full workflow

```bash
# 1. Build (~3-4 hours)
make build-pytorch-wheel

# 2. Extract to ./wheels/
make extract-pytorch-wheel

# 3. Upload to GitHub Releases
gh release create pytorch-2.11.0-cu128-cp312 \
  ./wheels/torch-2.11.0-cp312-cp312-linux_x86_64.whl \
  --title "PyTorch 2.11.0 CUDA 12.8 (Pascal-Blackwell)" \
  --notes "Custom PyTorch wheel with sm_60-sm_100 support"

# 4. Update WHEEL_URL in the relevant Dockerfiles, then rebuild via CI
```

---

## CuPy wheel

Used by `datascience-nvidia`.

| Image | Python | CUDA | Wheel |
|-------|--------|------|-------|
| datascience-nvidia | 3.12 | 12.8 | `cupy-X.Y.Z-cp312-cp312-linux_x86_64.whl` |

### Build commands

| Command | Description |
|---------|-------------|
| `make wheel-datascience-nvidia` | Build CuPy wheel (Python 3.12, CUDA 12.8) |
| `make extract-wheel-datascience-nvidia` | Extract wheel from builder container to `./wheels/` |

Override defaults:

```bash
make wheel-datascience-nvidia CUPY_VERSION=13.7.0
```

### Full workflow

```bash
# 1. Build (~1 hour)
make wheel-datascience-nvidia

# 2. Extract to ./wheels/
make extract-wheel-datascience-nvidia

# 3. Upload to GitHub Releases
gh release create cupy-13.6.0-cu128-cp312 \
  ./wheels/cupy-13.6.0-cp312-cp312-linux_x86_64.whl \
  --title "CuPy 13.6.0 CUDA 12.8 (Pascal-Blackwell)" \
  --notes "Custom CuPy wheel with sm_60-sm_100 support"

# 4. Update WHEEL_URL in datascience/nvidia/Dockerfile, then rebuild via CI
```
