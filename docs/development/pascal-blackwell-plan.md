# Pascal GPU support — current state and migration plan

## Current state (v7.0.0)

The project requirement is that NVIDIA GPU images must work on Pascal-class hardware (P100, GTX 10xx). This is achieved as follows:

| Family | Approach | Status |
|---|---|---|
| `datascience-nvidia` | Custom PyTorch + CuPy wheels (sm_60-sm_100) | ✅ Working |
| `llms-nvidia` | Custom PyTorch wheel (sm_60-sm_100) | ✅ Working |
| `kaggle-nvidia` | Custom PyTorch wheel (sm_60-sm_100) | ✅ Working |
| `deeplearning-nvidia` | NGC 24.08 base (pre-compiled TF kernels for CC 6.x) + cp310 PyTorch wheel | ✅ Working |

`deeplearning-nvidia` uses `nvcr.io/nvidia/tensorflow:24.08-tf2-py3` as its base. This provides pre-compiled TF 2.17.x kernels for Pascal GPUs without requiring PTX JIT compilation. Post-24.08 NGC images (25.01, 25.02) either crash on first Pascal GPU use due to PTX JIT instability, or have a hard CC 7.5+ check that disables Pascal entirely.

## Planned migration: custom TF wheel for deeplearning-nvidia

The long-term goal is to move `deeplearning-nvidia` off the NGC base and onto the shared bare CUDA runtime (`nvidia/cuda:12.8.1-cudnn-runtime-ubuntu24.04`) using a custom-built TensorFlow wheel, matching the architecture of all other nvidia images. This would:

- Align deeplearning-nvidia with the other three nvidia families (same base, same Python 3.12)
- Enable CUDA 12.8 native support in TF (not CUDA 12.5 from NGC 24.08)
- Add Blackwell (sm_100) support to TF
- Remove the Python 3.10 constraint from the deeplearning family

### Blocking issue: TF linker version script

Custom TF 2.20.0 wheels fail to import with:
```
ImportError: lib_pywrap_tensorflow_common.so: undefined symbol: _ZN4llvm10CallbackVH6anchorEv
```

The root cause: TF's linker version script (`local: *` default) hides LLVM symbols that `lib_pywrap_tensorflow_common.so` needs. The symbol IS compiled into `libtensorflow_cc.so.2` but with local (hidden) visibility. This cannot be overridden via bazel `--copt` or `--linkopt=--dynamic-list` flags — the version script takes precedence.

**Definitive fix**: Modify TF's source-level linker version script to explicitly export the `llvm::CallbackVH` symbols (anchor, typeinfo, vtable, destructors), then rebuild the wheel (~6 h). See `/memories/repo/tensorflow-llvm-anchor-stub.md` for full diagnostic history.

### Architecture policy (for when migration completes)

All NVIDIA framework wheels should use a consistent explicit GPU target list:

- `sm_60`, `sm_61`, `sm_62` (Pascal)
- `sm_70` (Volta)
- `sm_75` (Turing)
- `sm_80`, `sm_86` (Ampere)
- `sm_89` (Ada)
- `sm_90`, `compute_90` PTX (Hopper + Blackwell forward compat)

### Validation requirements

The migration is not complete until an actual `tf.matmul` executes successfully on Pascal hardware (P100 or GTX 10xx). Import-only checks are not sufficient.

## Problem statement

The project requirement is that the NVIDIA GPU images must work on Pascal-class hardware, especially P100 and GTX 10-series cards. The current deep-learning NVIDIA image still starts from the upstream NVIDIA TensorFlow NGC base image. That base image is not a safe compatibility match for this requirement because prebuilt TensorFlow container images do not provide executable kernels for Pascal GPUs.

This is why the project has been drifting away from the upstream TensorFlow image and toward a custom wheel strategy with explicit GPU architecture targets.

## Decision

The NVIDIA images should all share one runtime model:

- Ubuntu 24.04
- Python 3.12
- CUDA 12.8
- cuDNN runtime from the same CUDA family
- a single GPU compatibility policy from Pascal through Blackwell

The deep-learning NVIDIA image should no longer inherit from the upstream TensorFlow NGC base. Instead, it should be built from `nvidia/cuda` and install custom-built TensorFlow, PyTorch, and CuPy wheels with explicit architecture targets.

## Architecture policy

All NVIDIA framework wheels should be built with a consistent explicit GPU target list. For TensorFlow 2.20 in this toolchain, the supported range is Pascal through Hopper plus PTX for Blackwell compatibility:

- `sm_60`, `sm_61`, `sm_62`
- `sm_70`
- `sm_75`
- `sm_80`, `sm_86`
- `sm_89`
- `sm_90`
- `compute_90` PTX for Blackwell forward compatibility

This keeps the stack compatible with Pascal GPUs while matching the supported TensorFlow CUDA toolchain rather than requesting an architecture the compiler rejects.

## Family consistency goal

The GPU image families should remain structurally similar:

- same CUDA 12.8 runtime baseline
- same Python 3.12 baseline
- same GPU compatibility policy
- family-specific package differences only

This means the primary differences between the NVIDIA family images should be the Python package set, not the CUDA or GPU support model.

## Framework strategy

### TensorFlow

Build TensorFlow from source in a CUDA 12.8 builder container with Pascal-through-Blackwell arch targets. This is necessary because the upstream prebuilt TensorFlow container does not include support for Pascal kernels.

### PyTorch

Build a custom PyTorch wheel with the same architecture policy and reuse it across the deep-learning and LLM NVIDIA images when appropriate.

### CuPy

Build a custom CuPy wheel using the same arch targets and use it across the NVIDIA data-science image family.

## Implementation phases

### Phase 1: base alignment

Move the deep-learning NVIDIA image off the upstream TensorFlow base and onto the shared `nvidia/cuda` runtime foundation. This is the first step in aligning the image with the project requirement.

### Phase 2: wheel alignment

Build TensorFlow, PyTorch, and CuPy using the same GPU architecture policy and publish them through the same wheel-release workflow.

### Phase 3: CI validation

Add or tighten GPU validation for Pascal hardware in the GitHub Actions workflow. Import-only checks are not adequate; the images must execute real GPU operations.

### Phase 4: documentation cleanup

Update the docs to describe the actual architecture and remove references that imply the upstream TensorFlow container is the supported compatibility path.

## Validation requirements

The build is not considered valid unless the image runs real GPU work on Pascal hardware, not just imports successfully.

Required smoke tests:

- TensorFlow executes a real GPU op on Pascal
- PyTorch executes a real GPU op on Pascal
- CuPy executes a real kernel on Pascal
- the same tests also pass on a newer GPU architecture

## Notes

This is the strategy that best matches the project requirement and the repo’s stated design goal: keep the NVIDIA stack on a common CUDA runtime and make GPU compatibility explicit rather than inheriting a prebuilt framework image’s limited architecture support.
