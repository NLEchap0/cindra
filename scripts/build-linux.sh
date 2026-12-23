#!/usr/bin/env bash
# Builds Cindra for Linux x64 and packages .deb + portable .tar.gz.
# Run on a Linux host with the Chromium checkout already synced and patched
# (`scripts/apply-patches.ps1` or equivalent `git apply` of src/patches/*.patch).
#
# Requirements: Linux x64, Chromium build dependencies, clang/rust/sysroot from
# Chromium's gclient hooks, gn and ninja on PATH.
#
# Usage: scripts/build-linux.sh [--jobs N] [--config LinuxRelease]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${ROOT}/chromium/src"
CONFIG="LinuxRelease"
JOBS="${JOBS:-10}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --jobs) JOBS="$2"; shift 2 ;;
    --config) CONFIG="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [[ ! -f "${SRC}/BUILD.gn" ]]; then
  echo "Missing Chromium checkout at ${SRC}" >&2
  exit 1
fi

mkdir -p "${SRC}/out/${CONFIG}"
cp "${ROOT}/src/args/linux-release.gn" "${SRC}/out/${CONFIG}/args.gn"
(
  cd "${SRC}"
  gn gen "out/${CONFIG}"
  ninja -C "out/${CONFIG}" -j "${JOBS}" chrome chrome_sandbox
)
bash "${ROOT}/scripts/package-linux-installer.sh" \
  --build-dir "${SRC}/out/${CONFIG}" \
  --out-dir "${ROOT}/dist/linux"
