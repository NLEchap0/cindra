#!/usr/bin/env bash
# Packages an existing Cindra Linux build directory into:
#   - cindra_<version>_amd64.deb (Debian/Ubuntu installer)
#   - cindra-<version>-linux-x64.tar.gz (portable tree + install helper)
# Run on Linux (or inside the Cindra Linux build container) after building
# `chrome` with src/args/linux-release.gn.
#
# Usage: scripts/package-linux-installer.sh [--build-dir DIR] [--out-dir DIR]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT}/chromium/src/out/LinuxRelease"
OUT_DIR="${ROOT}/dist/linux"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --build-dir) BUILD_DIR="$2"; shift 2 ;;
    --out-dir) OUT_DIR="$2"; shift 2 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [[ ! -x "${BUILD_DIR}/chrome" ]]; then
  echo "Missing Linux build binary: ${BUILD_DIR}/chrome" >&2
  echo "Build it first on Linux with src/args/linux-release.gn." >&2
  exit 1
fi
if [[ ! -x "${BUILD_DIR}/chrome_sandbox" && ! -x "${BUILD_DIR}/chrome-sandbox" ]]; then
  echo "Missing Linux sandbox helper: ${BUILD_DIR}/chrome_sandbox" >&2
  echo "Build both targets: ninja -C out/LinuxRelease chrome chrome_sandbox" >&2
  exit 1
fi

read -r VERSION CHROMIUM_VERSION < <(python3 - "$ROOT/version.json" <<'PY'
import json, sys
v = json.load(open(sys.argv[1], encoding="utf-8"))
print(v["version"], v["chromiumVersion"])
PY
)
FULL_VERSION="${VERSION}+chromium.${CHROMIUM_VERSION}"

mkdir -p "${OUT_DIR}"
WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT

# Shared runtime file list; only existing files are copied so minor output
# differences between configurations do not break packaging.
RUNTIME_FILES=(
  chrome
  chrome_crashpad_handler
  chrome_sandbox
  chrome_100_percent.pak
  chrome_200_percent.pak
  resources.pak
  icudtl.dat
  v8_context_snapshot.bin
  snapshot_blob.bin
  natives_blob.bin
  libEGL.so
  libGLESv2.so
  libvk_swiftshader.so
  vk_swiftshader_icd.json
  libvulkan.so.1
)
RUNTIME_DIRS=(locales resources MEIPreload IwaKeyDistribution WidevineCdm)

copy_runtime() {
  local dest="$1"
  install -d "${dest}"
  for f in "${RUNTIME_FILES[@]}"; do
    if [[ -f "${BUILD_DIR}/${f}" ]]; then
      cp -a "${BUILD_DIR}/${f}" "${dest}/${f}"
    fi
  done
  for d in "${RUNTIME_DIRS[@]}"; do
    if [[ -d "${BUILD_DIR}/${d}" ]]; then
      cp -a "${BUILD_DIR}/${d}" "${dest}/${d}"
    fi
  done
  # Some Chromium builds name the sandbox helper chrome-sandbox.
  if [[ -f "${BUILD_DIR}/chrome-sandbox" ]]; then
    cp -a "${BUILD_DIR}/chrome-sandbox" "${dest}/chrome_sandbox"
  fi
  # On Linux chrome::DIR_EXTERNAL_EXTENSIONS is <module dir>/extensions, so
  # the bundled ad-block CRX must live next to the binary in every package
  # layout (deb, portable tar.gz and installed portable tree).
  if [[ -f "${ROOT}/src/overrides/adblock/cindra_adblock.crx" ]]; then
    install -d "${dest}/extensions"
    cp -a "${ROOT}/src/overrides/adblock/cindra_adblock.crx" \
      "${dest}/extensions/cindra_adblock.crx"
  fi
}

write_deb_launcher() {
  local path="$1"
  cat > "${path}" <<'EOF'
#!/bin/sh
# Cindra launcher
export CHROME_WRAPPER="${CHROME_WRAPPER:-/usr/bin/cindra}"
exec "/usr/lib/cindra/chrome" "$@"
EOF
  chmod 755 "${path}"
}

write_portable_launcher() {
  local path="$1"
  cat > "${path}" <<'EOF'
#!/bin/sh
# Cindra portable launcher: works from the extracted tree and after install.sh
HERE="$(cd "$(dirname "$0")" && pwd)"
LIB="$HERE/../lib"
if [ -x "$HERE/../lib/cindra/chrome" ]; then
  LIB="$HERE/../lib/cindra"
fi
export CHROME_WRAPPER="${CHROME_WRAPPER:-$HERE/cindra}"
exec "$LIB/chrome" "$@"
EOF
  chmod 755 "${path}"
}

write_copyright() {
  local dir="$1"
  install -d "${dir}"
  {
    echo "Cindra ${VERSION} (Chromium ${CHROMIUM_VERSION})"
    echo "Copyright 2026 The Cindra Authors."
    echo "Based on Chromium, Copyright The Chromium Authors, BSD-3-Clause."
    echo "Bundled fonts: Instrument Sans and JetBrains Mono, SIL Open Font License 1.1."
    echo
    cat "${ROOT}/LICENSE"
    if [[ -f "${ROOT}/chromium/src/LICENSE" ]]; then
      echo
      echo "--- Chromium LICENSE ---"
      cat "${ROOT}/chromium/src/LICENSE"
    fi
  } > "${dir}/copyright"
  for n in OFL-InstrumentSans.txt OFL-JetBrainsMono.txt; do
    if [[ -f "${ROOT}/branding/fonts/${n}" ]]; then
      cp -a "${ROOT}/branding/fonts/${n}" "${dir}/${n}"
    fi
  done
  if [[ -f "${ROOT}/docs/evidence/completion-2026-12-22/THIRD_PARTY_NOTICES.md" ]]; then
    cp -a "${ROOT}/docs/evidence/completion-2026-12-22/THIRD_PARTY_NOTICES.md" "${dir}/THIRD_PARTY_NOTICES.md"
  fi
}

write_desktop() {
  local path="$1" exec_line="$2" icon_name="$3"
  cat > "${path}" <<EOF
[Desktop Entry]
Version=1.0
Name=Cindra
GenericName=Web Browser
Comment=Calm, private, Chromium-based web browser
Exec=${exec_line}
Icon=${icon_name}
Terminal=false
Type=Application
Categories=Network;WebBrowser;
MimeType=text/html;text/xml;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;
StartupNotify=true
StartupWMClass=chrome
EOF
}

# ---------------------------------------------------------------- .deb package
DEB_ROOT="${WORK}/debroot"
APP_DIR="${DEB_ROOT}/usr/lib/cindra"
copy_runtime "${APP_DIR}"
chmod 755 "${APP_DIR}/chrome"
if [[ -f "${APP_DIR}/chrome_sandbox" ]]; then
  chmod 4755 "${APP_DIR}/chrome_sandbox"
fi
# Setuid bit cannot be represented consistently in all archives; postinst sets
# it on install as well.
install -d "${DEB_ROOT}/usr/bin" "${DEB_ROOT}/usr/share/applications" \
  "${DEB_ROOT}/usr/share/icons/hicolor" "${DEB_ROOT}/usr/share/doc/cindra" \
  "${DEB_ROOT}/DEBIAN"
write_deb_launcher "${DEB_ROOT}/usr/bin/cindra"
write_desktop "${DEB_ROOT}/usr/share/applications/cindra.desktop" "/usr/bin/cindra %U" "cindra"
for spec in 16:16x16 24:24x24 32:32x32 48:48x48 64:64x64 128:128x128 256:256x256; do
  size="${spec%%:*}"; dir="${spec#*:}"
  src="${ROOT}/branding/png/cindra-${size}.png"
  if [[ -f "${src}" ]]; then
    install -d "${DEB_ROOT}/usr/share/icons/hicolor/${dir}/apps"
    cp -a "${src}" "${DEB_ROOT}/usr/share/icons/hicolor/${dir}/apps/cindra.png"
  fi
done
write_copyright "${DEB_ROOT}/usr/share/doc/cindra"

cat > "${DEB_ROOT}/DEBIAN/control" <<EOF
Package: cindra
Version: ${VERSION}+chromium.${CHROMIUM_VERSION}
Section: web
Priority: optional
Architecture: amd64
Maintainer: Cindra Authors <NLEchap0@users.noreply.github.com>
Installed-Size: $(du -sk "${DEB_ROOT}" | cut -f1)
Depends: libgtk-3-0 | libgtk-3-0t64, libatk1.0-0t64 | libatk1.0-0, libatk-bridge2.0-0t64 | libatk-bridge2.0-0, libcups2t64 | libcups2, libnss3, libnspr4, libgbm1, libdrm2, libasound2 | libasound2t64, libxkbcommon0, libxcomposite1, libxdamage1, libxfixes3, libxrandr2, libx11-6, libxcb1, libxext6, libxshmfence1, libpango-1.0-0, libcairo2, libcairo-gobject2, libexpat1, libdbus-1-3, libudev1, libegl1, libgles2, libvulkan1, libva2
Suggests: fonts-noto-color-emoji
Description: Cindra - a calm, privacy-respecting Chromium-based web browser
 Cindra is a Windows/Linux desktop browser built on Chromium 162. It removes
 sign-in, sync, telemetry and AI features, adds the warm dark Lava interface,
 returns hidden tab memory to the OS while keeping page sessions alive, and
 includes an optional bundled ad blocker and Chrome profile importer.
 .
 This is the Linux preview package. Cindra does not collect telemetry.
Homepage: https://github.com/NLEchap0/cindra
EOF

cat > "${DEB_ROOT}/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ -e /usr/lib/cindra/chrome_sandbox ]; then
  # chown first: changing ownership clears setuid bits on Linux.
  chown root:root /usr/lib/cindra/chrome_sandbox || true
  chmod 4755 /usr/lib/cindra/chrome_sandbox || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi
exit 0
EOF
cat > "${DEB_ROOT}/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
exit 0
EOF
chmod 755 "${DEB_ROOT}/DEBIAN/postinst" "${DEB_ROOT}/DEBIAN/postrm"
DEB_PATH="${OUT_DIR}/cindra_${VERSION}+chromium.${CHROMIUM_VERSION}_amd64.deb"
dpkg-deb --root-owner-group --build "${DEB_ROOT}" "${DEB_PATH}"

# ------------------------------------------------------- portable tar.gz tree
TAR_ROOT="${WORK}/tarroot"
TAR_DIR="${TAR_ROOT}/cindra-${VERSION}-linux-x64"
copy_runtime "${TAR_DIR}/lib"
chmod 755 "${TAR_DIR}/lib/chrome"
if [[ -f "${TAR_DIR}/lib/chrome_sandbox" ]]; then
  chmod 4755 "${TAR_DIR}/lib/chrome_sandbox" || true
fi
install -d "${TAR_DIR}/bin" "${TAR_DIR}/share/applications" \
  "${TAR_DIR}/share/icons/hicolor/128x128/apps" "${TAR_DIR}/share/doc/cindra"
write_portable_launcher "${TAR_DIR}/bin/cindra"
write_desktop "${TAR_DIR}/share/applications/cindra.desktop" "cindra %U" "cindra"
if [[ -f "${ROOT}/branding/png/cindra-128.png" ]]; then
  cp -a "${ROOT}/branding/png/cindra-128.png" "${TAR_DIR}/share/icons/hicolor/128x128/apps/cindra.png"
fi
write_copyright "${TAR_DIR}/share/doc/cindra"
cat > "${TAR_DIR}/install.sh" <<'EOF'
#!/bin/sh
# Installs the portable Cindra tree into the current user's ~/.local.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
PREFIX="${PREFIX:-$HOME/.local}"
install -d "$PREFIX/lib" "$PREFIX/bin" "$PREFIX/share/applications" \
  "$PREFIX/share/icons/hicolor/128x128/apps" "$PREFIX/share/doc/cindra"
rm -rf "$PREFIX/lib/cindra"
cp -a "$HERE/lib" "$PREFIX/lib/cindra"
cp "$HERE/bin/cindra" "$PREFIX/bin/cindra"
chmod 755 "$PREFIX/bin/cindra"
if [ -f "$PREFIX/lib/cindra/chrome_sandbox" ]; then
  chmod 4755 "$PREFIX/lib/cindra/chrome_sandbox" || true
fi
sed "s#cindra %U#$PREFIX/bin/cindra %U#; s#^Icon=.*#Icon=$PREFIX/share/icons/hicolor/128x128/apps/cindra.png#" \
  "$HERE/share/applications/cindra.desktop" > "$PREFIX/share/applications/cindra.desktop"
cp -a "$HERE/share/icons/hicolor/128x128/apps/cindra.png" "$PREFIX/share/icons/hicolor/128x128/apps/cindra.png"
cp -a "$HERE/share/doc/cindra/." "$PREFIX/share/doc/cindra/"
echo "Cindra installed in $PREFIX (run: $PREFIX/bin/cindra)"
EOF
chmod 755 "${TAR_DIR}/install.sh"
TAR_PATH="${OUT_DIR}/cindra-${VERSION}-linux-x64.tar.gz"
tar -C "${TAR_ROOT}" -czf "${TAR_PATH}" "cindra-${VERSION}-linux-x64"

# ------------------------------------------------------------------ checksums
(
  cd "${OUT_DIR}"
  sha256sum "$(basename "${DEB_PATH}")" "$(basename "${TAR_PATH}")" > \
    "cindra-${VERSION}-linux-x64.sha256"
)
echo "Built: ${DEB_PATH}"
echo "Built: ${TAR_PATH}"
cat "${OUT_DIR}/cindra-${VERSION}-linux-x64.sha256"
