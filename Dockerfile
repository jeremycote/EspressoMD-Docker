# syntax=docker/dockerfile:1.4
### Micromamba-based runtime: builder (build ESPResSo) + micromamba runtime stage
ARG DEBIAN_FRONTEND=noninteractive

FROM ubuntu:24.04 AS builder

ENV PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential cmake cmake-curses-gui python3-dev openmpi-bin \
    libboost-all-dev libfftw3-dev libfftw3-mpi-dev libhdf5-dev libhdf5-openmpi-dev \
    python3-pip libgsl-dev freeglut3-dev git python3-venv \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -ms /bin/bash espresso
WORKDIR /home/espresso
USER espresso

USER root
RUN git clone -b python https://github.com/espressomd/espresso.git && mv espresso espresso-src
RUN chown -R espresso:espresso /home/espresso/espresso-src
USER espresso

# Create a Python virtual environment
RUN python3 -m venv /home/espresso/venv
ENV PATH="/home/espresso/venv/bin:$PATH"

WORKDIR /home/espresso/espresso-src

RUN python3 -m pip install --upgrade -c requirements.txt \
    cmake cython numpy scipy packaging setuptools h5py pip setuptools wheel

RUN mkdir -p build
WORKDIR /home/espresso/espresso-src/build

# Build with Python bindings: force cmake to use gcc-12/g++-12
RUN cmake .. -DWITH_PYTHON=ON -DCMAKE_BUILD_TYPE=Release && \
    make -j$(nproc)

# Final micromamba runtime
FROM mambaorg/micromamba:1.4.0 AS runtime

ARG DEBIAN_FRONTEND=noninteractive
USER root
# Install runtime system libraries. Use -dev packages that are available across Debian/Ubuntu
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates libfftw3-dev libhdf5-dev openmpi-bin libgsl-dev \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -ms /bin/bash espresso
WORKDIR /home/espresso
USER espresso

# Create a micromamba environment and install runtime python packages (from conda-forge)
ENV MAMBA_DOCKERFILE_ACTIVATE=1
# Use Python 3.12 in the runtime env
RUN micromamba create -n espresso -y -c conda-forge python=3.12 jupyterlab numpy scipy matplotlib pint tqdm MDAnalysis
ENV PATH="/opt/conda/envs/espresso/bin:$PATH"

# Copy prebuilt venv/build (we copy the built python extension folder so Python can import espressomd)
COPY --from=builder --chown=espresso:espresso /home/espresso/espresso-src/build /home/espresso/espresso-build

RUN mkdir -p /home/espresso/notebooks /home/espresso/work

COPY start.sh /usr/local/bin/start.sh

USER root
RUN chmod +x /usr/local/bin/start.sh
USER espresso

EXPOSE 8888
WORKDIR /home/espresso
CMD ["/bin/bash", "/usr/local/bin/start.sh"]
