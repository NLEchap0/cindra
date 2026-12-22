#!/usr/bin/env bash
# Offline structural checks for the Cindra Linux packages (.deb + portable tar.gz).
# Usage: scripts/tests/linux-package-checks.sh [--out-dir <dir>]
# Requires: bash, python3, dpkg-deb, sha256sum, tar (run on Linux or in the container).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT_DIR="${ROOT}/dist/linux"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --out-dir) OUT_DIR="$2"; shift 2 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

read -r VERSION CHROMIUM_VERSION < <(python3 - "$ROOT/version.json" <<'PY'
import json, sys
v = json.load(open(sys.argv[1], encoding="utf-8"))
print(v["version"], v["chromiumVersion"])
PY
)
DEB="${OUT_DIR}/cindra_${VERSION}+chromium.${CHROMIUM_VERSION}_amd64.deb"
TAR="${OUT_DIR}/cindra-${VERSION}-linux-x64.tar.gz"
SHA="${OUT_DIR}/cindra-${VERSION}-linux-x64.sha256"
PASS=0
FAIL=0

check() {
  local name="$1" ok="$2" detail="${3:-}"
  if [[ "$ok" == "1" ]]; then
    PASS=$((PASS + 1))
    echo "PASS  ${name}${detail:+ - ${detail}}"
  else
    FAIL=$((FAIL + 1))
    echo "FAIL  ${name}${detail:+ - ${detail}}"
  fi
}

for path in "${DEB}" "${TAR}" "${SHA}"; do
  if [[ -s "${path}" ]]; then check "artifact $(basename "${path}")" 1; else check "artifact $(basename "${path}")" 0 "missing"; fi
done
if [[ ! -s "${DEB}" || ! -s "${TAR}" || ! -s "${SHA}" ]]; then
  echo "== summary: ${PASS} pass, ${FAIL} fail =="
  exit 1
fi

check "checksums verify" "$(cd "${OUT_DIR}" && sha256sum -c "$(basename "${SHA}")" >/dev/null 2>&1 && echo 1 || echo 0)"

INFO="$(dpkg-deb -f "${DEB}" Package Version Architecture Depends)"
check "deb package name" "$(grep -qx 'Package: cindra' <<<"${INFO}" && echo 1 || echo 0)"
check "deb version" "$(grep -qx "Version: ${VERSION}+chromium.${CHROMIUM_VERSION}" <<<"${INFO}" && echo 1 || echo 0)"
check "deb architecture" "$(grep -qx 'Architecture: amd64' <<<"${INFO}" && echo 1 || echo 0)"
DEPS="$(dpkg-deb -f "${DEB}" Depends)"
for dep in libgtk-3-0 libnss3 libgbm1 libasound2 libcups2 libatk1.0-0 libatk-bridge2.0-0 libcairo-gobject2 libxshmfence1; do
  if [[ "${DEPS}" == *"${dep}"* ]]; then check "deb depends ${dep}" 1; else check "deb depends ${dep}" 0; fi
done

LIST="$(dpkg-deb -c "${DEB}")"
check "deb has chrome binary" "$(grep -qE '\./usr/lib/cindra/chrome$' <<<"${LIST}" && echo 1 || echo 0)"
check "deb has launcher" "$(grep -qE '\./usr/bin/cindra$' <<<"${LIST}" && echo 1 || echo 0)"
check "deb sandbox is setuid" "$(grep -qE '^-rwsr-xr-x .* \./usr/lib/cindra/chrome_sandbox$' <<<"${LIST}" && echo 1 || echo 0)"
check "deb has desktop entry" "$(grep -qE '\./usr/share/applications/cindra\.desktop$' <<<"${LIST}" && echo 1 || echo 0)"
check "deb has hicolor icons" "$(grep -qE '\./usr/share/icons/hicolor/256x256/apps/cindra\.png$' <<<"${LIST}" && echo 1 || echo 0)"
check "deb has ad-block CRX next to binary" "$(grep -qE '\./usr/lib/cindra/extensions/cindra_adblock\.crx$' <<<"${LIST}" && echo 1 || echo 0)"
check "deb has copyright + notices" "$(grep -qE '\./usr/share/doc/cindra/copyright$' <<<"${LIST}" && echo 1 || echo 0)"
check "deb has postinst + postrm" "$(dpkg-deb -I "${DEB}" postinst >/dev/null 2>&1 && dpkg-deb -I "${DEB}" postrm >/dev/null 2>&1 && echo 1 || echo 0)"

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
dpkg-deb -x "${DEB}" "${TMP}/deb"
check "deb launcher executes packaged chrome" "$(grep -q 'exec "/usr/lib/cindra/chrome"' "${TMP}/deb/usr/bin/cindra" && echo 1 || echo 0)"
check "deb desktop entry valid" "$(grep -qx 'Exec=/usr/bin/cindra %U' "${TMP}/deb/usr/share/applications/cindra.desktop" && grep -qx 'Icon=cindra' "${TMP}/deb/usr/share/applications/cindra.desktop" && echo 1 || echo 0)"
check "deb CRX is non-empty" "$([[ -s "${TMP}/deb/usr/lib/cindra/extensions/cindra_adblock.crx" ]] && echo 1 || echo 0)"

TAR_LIST="$(tar -tzf "${TAR}")"
TOP="cindra-${VERSION}-linux-x64"
for entry in "${TOP}/bin/cindra" "${TOP}/lib/chrome" "${TOP}/lib/extensions/cindra_adblock.crx" "${TOP}/install.sh" "${TOP}/share/applications/cindra.desktop" "${TOP}/share/icons/hicolor/128x128/apps/cindra.png" "${TOP}/share/doc/cindra/copyright"; do
  check "tar contains ${entry#${TOP}/}" "$(grep -qx "${entry}" <<<"${TAR_LIST}" && echo 1 || echo 0)"
done
tar -xzf "${TAR}" -C "${TMP}"
check "tar desktop entry is relocatable" "$(grep -qx 'Exec=cindra %U' "${TMP}/${TOP}/share/applications/cindra.desktop" && grep -qx 'Icon=cindra' "${TMP}/${TOP}/share/applications/cindra.desktop" && echo 1 || echo 0)"
check "tar launcher resolves module dir" "$(grep -q 'HERE=' "${TMP}/${TOP}/bin/cindra" && grep -q '../lib/cindra/chrome' "${TMP}/${TOP}/bin/cindra" && ! grep -q '/tmp/' "${TMP}/${TOP}/bin/cindra" && echo 1 || echo 0)"
# Simulate a raw-tree launch and an install.sh install with a tiny fake chrome.
printf '#!/bin/sh\necho "launcher-ok $*"\n' > "${TMP}/${TOP}/lib/chrome"
chmod 755 "${TMP}/${TOP}/lib/chrome"
RAW_OUT="$(cd / && "${TMP}/${TOP}/bin/cindra" --raw 2>&1 || true)"
check "tar launcher runs from another cwd" "$([[ "${RAW_OUT}" == "launcher-ok --raw" ]] && echo 1 || echo 0)" "${RAW_OUT}"
PREFIX="${TMP}/prefix"
PREFIX="${PREFIX}" "${TMP}/${TOP}/install.sh" >/dev/null 2>&1 || true
INST_OUT="$(cd / && "${PREFIX}/bin/cindra" --installed 2>&1 || true)"
check "install.sh launcher runs from another cwd" "$([[ "${INST_OUT}" == "launcher-ok --installed" ]] && echo 1 || echo 0)" "${INST_OUT}"
check "install.sh keeps ad-block CRX" "$([[ -s "${PREFIX}/lib/cindra/extensions/cindra_adblock.crx" ]] && echo 1 || echo 0)"
check "install.sh desktop entry points to prefix" "$(grep -qF "Exec=${PREFIX}/bin/cindra %U" "${PREFIX}/share/applications/cindra.desktop" && grep -qF "Icon=${PREFIX}/share/icons/hicolor/128x128/apps/cindra.png" "${PREFIX}/share/applications/cindra.desktop" && echo 1 || echo 0)"

echo "== summary: ${PASS} pass, ${FAIL} fail =="
if [[ "${FAIL}" -gt 0 ]]; then exit 1; fi
