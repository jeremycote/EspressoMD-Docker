# syntax=docker/dockerfile:1.4
### Micromamba-based runtime: builder (build ESPResSo) + micromamba runtime stage
ARG DEBIAN_FRONTEND=noninteractive

FROM ubuntu:24.04 AS builder

ENV PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential cmake cmake-curses-gui python3-dev openmpi-bin \
    libboost-all-dev libfftw3-dev libfftw3-mpi-dev libhdf5-dev libhdf5-openmpi-dev \
    python3-pip libgsl-dev freeglut3-dev git python3-venv curl \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -ms /bin/bash espresso
WORKDIR /home/espresso
USER espresso

USER root
RUN git clone -b python https://github.com/espressomd/espresso.git && mv espresso espresso-src
RUN chown -R espresso:espresso /home/espresso/espresso-src
USER espresso

# Install micromamba
RUN curl -Ls https://micro.mamba.pm/api/micromamba/linux-aarch64/latest | tar -xvj -C /tmp bin/micromamba && \
    mkdir -p /home/espresso/micromamba/bin && \
    mv /tmp/bin/micromamba /home/espresso/micromamba/bin/micromamba && \
    rm -rf /tmp/bin

ENV MAMBA_ROOT_PREFIX=/home/espresso/micromamba
ENV PATH="/home/espresso/micromamba/bin:$PATH"

# Create micromamba environment and install packages
RUN micromamba create -n espresso -y -c conda-forge python=3.12 \
    cmake cython numpy scipy packaging setuptools h5py pip \
    wheel matplotlib pint tqdm "jupyterlab>=4.3" \
    nbformat nbconvert "lxml[html_clean]" jupyter_console MDAnalysis && \
    micromamba clean --all --yes

ENV PATH="/home/espresso/micromamba/envs/espresso/bin:$PATH"

# Install additional packages via pip
RUN pip install PyOpenGL zndraw==0.4.6

WORKDIR /home/espresso/espresso-src

RUN mkdir -p build
WORKDIR /home/espresso/espresso-src/build

# Build with Python bindings: force cmake to use gcc-12/g++-12
RUN cmake .. -DWITH_PYTHON=ON -DCMAKE_BUILD_TYPE=Release && \
    make -j$(nproc)

RUN mkdir -p /home/espresso/notebooks /home/espresso/work

COPY start.sh /usr/local/bin/start.sh

USER root
RUN chmod +x /usr/local/bin/start.sh
USER espresso

EXPOSE 8888
WORKDIR /home/espresso
CMD ["/bin/bash", "/usr/local/bin/start.sh"]
