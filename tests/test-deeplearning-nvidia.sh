#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:-gperdrizet/deeplearning-nvidia:latest}"
FAILS=0

check() {
    local desc="$1"; shift
    if docker run --rm --gpus all "$IMAGE" "$@" > /dev/null 2>&1; then
        echo "  PASS: $desc"
    else
        echo "  FAIL: $desc"
        ((FAILS++)) || true
    fi
}

echo "==> Testing $IMAGE"

check "Python 3.10"          python3 -c "import sys; assert sys.version_info[:2] == (3, 10), sys.version"
check "torch import"         python3 -c "import torch"
check "torch CUDA available" python3 -c "import torch; assert torch.cuda.is_available(), 'CUDA not available'"
check "tensorflow import"    python3 -c "import tensorflow"
check "tensorflow GPU kernel" python3 -c "import tensorflow as tf; assert tf.config.list_physical_devices('GPU'), 'GPU not available'; x = tf.random.normal((32, 32)); assert bool(tf.reduce_all(tf.math.is_finite(tf.matmul(x, x))).numpy())"
check "jupyterlab import"    python3 -c "import jupyterlab"
check "ipykernel import"     python3 -c "import ipykernel"
check "keras_tuner import"   python3 -c "import keras_tuner"
check "optuna import"        python3 -c "import optuna"
check "matplotlib import"    python3 -c "import matplotlib"
check "seaborn import"       python3 -c "import seaborn"

echo ""
if [ "$FAILS" -eq 0 ]; then
    echo "All tests passed for $IMAGE"
else
    echo "$FAILS test(s) failed for $IMAGE"
    exit 1
fi
