#!/bin/bash
set -euo pipefail

# Activate micromamba environment (micromamba base image provides micromamba)
eval "$(micromamba shell hook --shell=bash)"
micromamba activate espresso

cat espresso-src/build/ipypresso
exec espresso-src/build/ipypresso lab --ip=0.0.0.0 --no-browser --NotebookApp.token="" --NotebookApp.password="" --notebook-dir=/home/espresso/notebooks
