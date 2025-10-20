#!/bin/bash
set -euo pipefail

# Activate micromamba environment (micromamba base image provides micromamba)
eval "$(micromamba shell hook --shell=bash)"
micromamba activate espresso

# Ensure the built ESPResSo python path is available
BUILD_PY_PATH="/home/espresso/espresso-build/python"
if [ -d "$BUILD_PY_PATH" ]; then
  export PYTHONPATH="$BUILD_PY_PATH:$PYTHONPATH"
fi

exec jupyter lab --ip=0.0.0.0 --no-browser --NotebookApp.token="" --NotebookApp.password="" --notebook-dir=/home/espresso/notebooks
