# ESPResSo + JupyterLab Docker setup

This repository provides a single micromamba-based Docker setup that compiles ESPResSo and runs JupyterLab with prebuilt scientific packages from conda-forge (recommended for Apple Silicon / linux-aarch64).

Files of interest:
- `Dockerfile` - multi-stage Dockerfile: builder stage compiles ESPResSo; runtime stage uses `mambaorg/micromamba` and installs runtime packages including `MDAnalysis` from `conda-forge`.
- `docker-compose.yml` - convenience compose file exposing JupyterLab on port 8888 and mounting `notebooks` and `work`.
- `start.sh` - activates the micromamba env and starts JupyterLab, ensuring the ESPResSo python bindings from the build are available.

Quick start (on macOS):

1. Build the image (from project root):

   docker-compose build

2. Start the container:

   docker-compose up

3. Open http://localhost:8888 in your browser. No token or password is set by default (convenient for local development). For production, set a token or password.

Notes:
- The Dockerfile clones ESPResSo's `4.2.2` tag by default. Change `ESPRESSO_REF` build-arg to use a different tag or branch.
- Building ESPResSo in the builder stage can take several minutes depending on host resources. Ensure Docker Desktop has enough CPU and RAM allocated.
- This micromamba variant installs `MDAnalysis` and other compiled dependencies from `conda-forge`, which avoids pip source compilation issues on arm64.

- The runtime micromamba environment uses Python 3.11 to match the builder stage.

- Compiler requirement: ESPResSo requires a recent GCC (>= 12.2.0) for some features. The Dockerfile installs `gcc-12`/`g++-12` in the builder stage and forces CMake to use them when compiling.

Troubleshooting Build Issues
- If `micromamba create` fails with extraction errors or `No space left on device`, you may be hitting Docker build disk limits.
   - Free disk space or increase Docker Desktop disk size (Docker Desktop > Preferences > Resources > Disk).
   - Enable BuildKit when building to use the cache mount in the Dockerfile (BuildKit is used by default in modern Docker). From a shell:

      DOCKER_BUILDKIT=1 docker-compose build --no-cache

   - You can also prune unused Docker objects to free space:

      docker system prune --all --volumes



