#!/bin/bash
# Run inside the build container, with the ROM source mounted at /android.
# Never needs "clean" for a rebuild. The memory settings keep soong_build near 21 GB.
set -o pipefail
cd "${ROM_DIR:-/android}" || exit 1
source build/envsetup.sh
breakfast beryllium_mainline || exit 90
export GOMEMLIMIT="${GOMEMLIMIT:-24GiB}" GOGC="${GOGC:-35}" SOONG_INCREMENTAL_ANALYSIS=false
mka -j"${JOBS:-8}" bacon
