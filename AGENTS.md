# AGENTS.md — Project orientation for AI assistants

## What this project is

Twelve containerized ML/AI development environments published to DockerHub as
`gperdrizet/<family>-<platform>`. Four image families × three platforms:

| Family | Purpose |
|---|---|
| `datascience` | Data science stack (XGBoost, CuPy, sklearn, pandas) |
| `deeplearning` | Deep learning (TensorFlow + PyTorch, Python 3.10) |
| `llms` | LLM inference and fine-tuning (PyTorch + Ollama) |
| `kaggle` | Mirrors the Kaggle GPU notebook environment |

**IMPORTANT — deeplearning-nvidia is different from all other nvidia images:**

| Platform | `deeplearning` base | Other families base | Python |
|---|---|---|---|
| `nvidia` | `nvcr.io/nvidia/tensorflow:24.08-tf2-py3` (Ubuntu 22.04) | `nvidia/cuda:12.8.1-cudnn-runtime-ubuntu24.04` (Ubuntu 24.04) | 3.10 |
| `cpu` | `python:3.10-slim` (pinned SHA) | `python:3.12-slim` (pinned SHA) | 3.10 |
| `mac` | `python:3.10-slim` (pinned SHA, arm64 via buildx) | `python:3.12-slim` (pinned SHA, arm64 via buildx) | 3.10 |

The deeplearning family uses Python **3.10** (forced by the 24.08 NGC base) while all
other families use Python **3.12**. This is intentional — see WIP section below.

## Repository layout

```
<family>/<platform>/
    Dockerfile              # runtime image
    requirements.txt        # pip dependencies
    motd.sh                 # login banner
    bash.bashrc             # (cpu/mac only) replaces /etc/bash.bashrc
    README.md               # pushed to DockerHub
    Dockerfile.build-*      # (nvidia only) custom wheel builder images
deeplearning/nvidia/
    Dockerfile.build-pytorch
    Dockerfile.build-tensorflow
datascience/nvidia/
    Dockerfile.build-cupy
tests/
    test-<family>-<platform>.sh
wheels/
    *.whl                   # extracted custom wheels (not committed to git;
                            #   uploaded to GitHub Releases and fetched by URL)
Makefile                    # all build / test / push / wheel / release targets
```

## Build workflow

### Standard images
```
make build-<family>-<platform>   # e.g. make build-deeplearning-nvidia
make test-<family>-<platform>
make push-<family>-<platform>
```

### Custom wheel images
Custom wheels are built from source and uploaded to GitHub Releases so the
Dockerfiles can fetch them by URL at build time:

| Wheel | Target images | Python | Builder Dockerfile |
|---|---|---|---|
| `torch-2.11.0-cu128-cp312` | datascience, llms, kaggle nvidia | 3.12 | `deeplearning/nvidia/Dockerfile.build-pytorch` |
| `torch-2.5.1-cu124-cp310` | deeplearning nvidia | 3.10 | (existing release) |
| `cupy-13.6.0-cu128-cp312` | datascience nvidia | 3.12 | `datascience/nvidia/Dockerfile.build-cupy` |

Wheel builds are expensive (PyTorch: 3–4 h, CuPy: ~1 h).
Only rebuild when the CUDA version, Python version, or GPU arch list changes.

The cp312 wheels target **CUDA 12.8 / sm_60–sm_100** (Pascal through Blackwell).
The cp310 wheel targets **CUDA 12.4 / sm_60–sm_90** (Pascal through Hopper).

### Makefile release targets
```
make release-pytorch-wheel     # upload cp312 pytorch wheel to GitHub Releases
make release-tensorflow-wheel  # upload custom TF wheel (parked, see WIP section)
make release-cupy-wheel        # upload cupy wheel to GitHub Releases
```

### Version bumping
`VERSION` defaults to the most recent git tag (e.g. `v7.0.0` → `7.0.0`).
Override: `make build-all VERSION=7.0.0`.

## Key design decisions

- **deeplearning-nvidia uses NGC base, not bare CUDA**: The NVIDIA TF NGC 24.08 image
  provides pre-compiled TF kernels for Pascal GPUs (CC 6.x). The bare CUDA images do not.
  This is why deeplearning is an exception to the "all nvidia images share the same base" rule.
- **All other nvidia images share the bare CUDA base**: `nvidia/cuda:12.8.1-cudnn-runtime-ubuntu24.04`.
  This cannot be swapped for `python:3.12-slim` because CUDA is a system-level runtime.
- **Python path consistency within each family**:
  - deeplearning: Python 3.10 at `/usr/bin/python3` (NGC), `/usr/local/bin/python` (cpu/mac)
  - Other families: Python 3.12 with `/usr/local/bin/python` symlink everywhere
- **`EXTERNALLY-MANAGED` removed**: All non-deeplearning nvidia images delete this file.
  deeplearning-nvidia uses the NGC base which manages this differently.
- **Pip upgrade uses `--ignore-installed`**: The apt-installed pip has no RECORD file;
  `--ignore-installed` skips the uninstall step that would otherwise fail.
- **Custom wheels use `--no-deps --force-reinstall`**: Prevents pip from swapping out
  the custom PyTorch/CuPy wheels during dependency resolution.
- **No CuPy in deeplearning images**: Only datascience and kaggle images include CuPy.
  No cp310 CuPy wheel exists; this will be addressed when deeplearning migrates to 3.12.

## Consistency rules (enforced across all images)

- All images create a `vscode` user (uid/gid 1000) with passwordless sudo.
- `HF_HOME` is set in `.bashrc` for all images (huggingface cache location).
- `procps` must be in every apt block (provides `free`, used by motd.sh).
- `libopenmpi3t64`, `libcusparselt0`, `libgomp1` must be in every non-deeplearning
  nvidia apt block (runtime dependencies of the PyTorch cp312 wheel).
- `DEBIAN_FRONTEND=noninteractive` and `LD_LIBRARY_PATH` must be set in every
  non-deeplearning nvidia image.

## Deeplearning package versions (Python 3.10, all three platforms)

| Package | Version | Note |
|---|---|---|
| TensorFlow | 2.17.x | NGC pre-installed on nvidia; `==2.17.0` from PyPI on cpu/mac |
| PyTorch | 2.5.1 | cp310 custom wheel on nvidia; pip from PyPI on cpu/mac |
| torchvision | 0.20.1+cu124 (nvidia) / 0.20.1 (cpu/mac) | Installed with `--no-deps`; see note below |
| numpy | ==1.26.4 | Required for TF 2.17 + PyTorch 2.5.1 compatibility |
| pandas | ==2.2.3 | |
| scikit-learn | ==1.5.2 | |
| scipy | ==1.13.1 | |
| sympy | latest | |

### torchvision on deeplearning-nvidia: critical install note

torchvision must be installed with `--no-deps` to prevent pip from replacing the
custom PyTorch wheel with a standard PyPI build (which would also upgrade numpy
and break TensorFlow). In the Dockerfile it is installed as:
```
pip install --no-deps torchvision==0.20.1+cu124 --extra-index-url https://download.pytorch.org/whl/cu124
pip install pillow  # torchvision's only non-torch dependency
```
At runtime, the same `--no-deps` flag is required. See the devcontainer README for details.

## Work in progress — deeplearning Python 3.12 migration

`deeplearning-nvidia` uses the **NVIDIA TF NGC 24.08 image** (`nvcr.io/nvidia/tensorflow:24.08-tf2-py3`)
as its base. This provides pre-compiled TF 2.17.x kernels for Pascal GPUs (CC 6.0/6.1) and
requires **Python 3.10**. The entire deeplearning family is kept at Python 3.10 for consistency.

**Why not a newer NGC image?**
- `25.01` and `25.02` NGC images use TF 2.17 but with CC 7.5+ runtime check — Pascal GPU
  is discovered but JIT compilation crashes the Jupyter kernel on first use.
- The plan was to migrate to a bare CUDA base with a custom TF wheel built from source with
  explicit Pascal arch targets, but this hit a blocker: see below.

**Blocking issue: LLVM `CallbackVH` hidden symbols**

The custom TF 2.20.0 wheel fails to import with:
```
ImportError: lib_pywrap_tensorflow_common.so: undefined symbol: _ZN4llvm10CallbackVH6anchorEv
```

Root cause: TF's linker version script (`local: *` default) hides LLVM symbols needed by
`lib_pywrap_tensorflow_common.so`. The symbols ARE defined in `libtensorflow_cc.so.2` but
with local (`t`) visibility. `--dynamic-list`, `--copt=-fvisibility=default`, using the
`tensorflow/build` Docker container, and runtime stubs were all attempted and failed.

**Current approach** (in progress on `dev/tf-custom-wheel` branch): Pass an additional
`--version-script` that exports all LLVM/MLIR namespace symbols. lld merges version scripts
and `global: pattern;` overrides `local: *;`. Requires `--undefined-version` for lld.
Symbol namespaces discovered so far: `_ZN4llvm*`, `_ZTVN4llvm*`, `_ZN4mlir*`, `memref*`,
`mlir*`, `orc*`, `tfrt*` — more may surface with each import test. Also requires
`tensorflow/build` as builder base and `--copt=-fvisibility=default`.
See `/memories/repo/tensorflow-llvm-anchor-stub.md` for full diagnostic history.

**Python 3.10 EOL note**: Python 3.10 reaches EOL October 2026. This migration needs to
happen before then. The path is: fix the TF wheel build → migrate deeplearning-nvidia to bare
CUDA base + custom TF wheel → switch deeplearning/cpu and mac back to Python 3.12.

## Future work

### Maxwell GPU support (CC 5.0 — GTX 960M / GTX 750 Ti)

Currently the deeplearning cp310 PyTorch wheel targets `sm_60` through `sm_90` (Pascal through
Hopper), excluding Maxwell (CC 5.0/5.2). Adding Maxwell support requires:

1. Rebuild the cp310 PyTorch wheel with `sm_50;sm_52` added to `CUDA_ARCH_LIST` (~4 h)
2. Verify TF from NGC 24.08 works on CC 5.0 — test with:
   ```
   docker run --gpus all --rm nvcr.io/nvidia/tensorflow:24.08-tf2-py3 \
       python3 -c "import tensorflow as tf; print(tf.config.list_physical_devices('GPU'))"
   ```
   If TF sees the GPU and doesn't crash (PTX JIT will cover CC 5.0 if PTX is present), a
   wheel rebuild is the only change needed. CUDA 12.6 and cuDNN 9 both support CC 5.0.

No base image change is required for Maxwell support.

### CUDA version alignment (compile = runtime) + torchvision custom wheel

The deeplearning family currently has a compile/runtime CUDA mismatch:

| Component | Compile CUDA | Runtime CUDA |
|---|---|---|
| PyTorch cp310 wheel | 12.4 (`cu124`) | 12.6 (NGC 24.08) |
| TF custom wheel (planned) | 12.5 hermetic | 12.6 (NGC 24.08) |

**torchvision is not currently included in deeplearning-nvidia.** Pre-built torchvision
binaries are incompatible with the custom PyTorch ABI. A custom torchvision wheel must
be built from source against the custom torch wheel (~1 h build).

To align everything and add torchvision:
1. Rebuild the cp310 PyTorch wheel with `cu126` added to `CUDA_ARCH_LIST`, `HERMETIC_CUDA_VERSION=12.6.x`
2. Build a cp310 torchvision wheel against the new torch wheel
3. Update the TF hermetic CUDA to 12.6.x
4. Update release tags (`cu126`) and Dockerfile `ARG` URLs throughout

Do these together in one session to avoid partial states.

## Testing

```
make test-deeplearning-nvidia   # torch import, tf import, tf GPU kernel on Pascal
make test-deeplearning-cpu
make test-nvidia                # all four nvidia images
make test-all
```

The `tensorflow GPU kernel` test runs an actual `tf.matmul` on the device — this is the
Pascal compatibility gate. For deeplearning-nvidia, the first run after a container rebuild
may take 1–5 min for PTX JIT on smaller ops, but should not crash.


## Work in progress — deeplearning Python 3.12 migration

`deeplearning-nvidia` uses the **NVIDIA TF NGC 24.08 image** (`nvcr.io/nvidia/tensorflow:24.08-tf2-py3`)
as its base. This provides pre-compiled TF 2.17.x kernels for Pascal GPUs (CC 6.0/6.1) and
requires **Python 3.10**. The entire deeplearning family is kept at Python 3.10 for consistency.

**Why not a newer NGC image?**
- `25.01` and `25.02` NGC images use TF 2.17 but with CC 7.5+ runtime check — Pascal GPU
  is discovered but JIT compilation crashes the Jupyter kernel on first use.
- The plan was to migrate to a bare CUDA base with a custom TF wheel built from source with
  explicit Pascal arch targets, but this hit a blocker: see below.

**Blocking issue: LLVM `CallbackVH` hidden symbols**

The custom TF 2.20.0 wheel fails to import with:
```
ImportError: lib_pywrap_tensorflow_common.so: undefined symbol: _ZN4llvm10CallbackVH6anchorEv
```

Root cause: TF's linker version script (`local: *` default) hides LLVM symbols needed by
`lib_pywrap_tensorflow_common.so`. The symbols ARE defined in `libtensorflow_cc.so.2` but
with local (`t`) visibility. `--dynamic-list`, `--copt=-fvisibility=default`, using the
`tensorflow/build` Docker container, and runtime stubs were all attempted and failed.

**Definitive fix** (not yet implemented): Modify TF's source-level linker version script to
explicitly export the CallbackVH symbols, then rebuild the wheel (~6 h). The relevant file is
somewhere in `tensorflow/core/` BUILD rules. Until then, deeplearning remains on NGC 24.08.

See also: `/memories/repo/tensorflow-llvm-anchor-stub.md`

**Python 3.10 EOL note**: Python 3.10 reaches EOL October 2026. This migration needs to
happen before then. The path is: fix the TF wheel build → migrate deeplearning-nvidia to bare
CUDA base + custom TF wheel → switch deeplearning/cpu and mac back to Python 3.12.

## Testing

```
make test-deeplearning-nvidia   # torch import, tf import, tf GPU kernel on Pascal
make test-deeplearning-cpu
make test-nvidia                # all four nvidia images
make test-all
```

The `tensorflow GPU kernel` test runs an actual `tf.matmul` on the device — this is the
Pascal compatibility gate. For deeplearning-nvidia, the first run after a container rebuild
may take 1–5 min for PTX JIT on smaller ops, but should not crash.


