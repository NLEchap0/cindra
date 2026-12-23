# Cindra 0.1.0 — Linux x64 preview evidence (2026-12-23)

First real Cindra Linux x64 build (not a wrapper or repackaged Chrome for
Testing): Chromium `162.0.8223.0` with the full Cindra patch series, built from
source in the Docker Desktop Linux container `cindra-linux-build`
(Ubuntu 24.04.5 LTS, WSL2 kernel 6.6.87.2, 6 physical cores / 12 logical CPUs,
`-j 10`, 15 GB container RAM). GN args: `src/args/linux-release.gn` (official
build, `is_debug=false`, `is_component_build=false`, `use_thin_lto=false`,
`chrome_pgo_phase=0`, `symbol_level=0`, `blink_symbol_level=0`,
`target_os="linux"`, `target_cpu="x64"`, `proprietary_codecs=true`,
`ffmpeg_branding="Chrome"`, `enable_widevine=true`, `dcheck_always_on=false`,
`is_cfi=false`, `treat_warnings_as_errors=false`).

## Port fixes discovered during the build

1. **Patch 0016 (`lava-color-mixer`)**: nine Windows-only caption colour IDs
   (`kColorAccentBorder*`, `kColorCaption*`) are declared only when
   `BUILDFLAG(IS_WIN)`; they are now guarded with `#if BUILDFLAG(IS_WIN)` and
   `build/build_config.h` is included. Commit `8758939`; `verify-patches.ps1`
   passes 24/24 clean apply.
2. **Sandbox helper**: `chrome` target does not build `chrome_sandbox` on Linux;
   built `ninja -C out/LinuxRelease chrome_sandbox` (45,208 bytes) and added it
   to `scripts/build-linux.sh`; packaging now refuses to run without it.
3. **Portable package**: CRX copied to `<module dir>/extensions/` in both
   `.deb` and `.tar.gz` layouts (matches Linux `DIR_EXTERNAL_EXTENSIONS`), the
   portable launcher resolves its own directory before/after `install.sh`,
   desktop icon/Exec are relocatable, and `.deb` dependencies include
   ATK/CUPS/cairo-gobject/xshmfence with Debian `t64` alternatives. Commit
   `091fdcb`; package structure test added (`62f8f34`).
4. **Setuid sandbox in postinst**: `chown root:root` was called after
   `chmod 4755`, which clears the setuid bit on Linux. Ownership is now set
   before the mode; a real `dpkg -i` in the Ubuntu 24.04 container leaves
   `/usr/lib/cindra/chrome_sandbox` as `4755 root:root` and `/usr/bin/cindra
   --version` reports `Cindra 162.0.8223.0`.

## Artifacts

| Artifact | Size (bytes) | SHA-256 |
|---|---:|---|
| `cindra_0.1.0+chromium.162.0.8223.0_amd64.deb` | 156,894,472 | `be7d7f1420c96b9070fd59da12820702c5f52a8f5f7a895b58f67b7d54277971` |
| `cindra-0.1.0-linux-x64.tar.gz` | 213,279,222 | `653dc18c3332aed176f701e4fce4d1c08ee179a025416791439b947732243fb8` |
| `cindra-0.1.0-linux-x64.sha256` | 207 | checksums for both artifacts above |

Checksum file:

```text
be7d7f1420c96b9070fd59da12820702c5f52a8f5f7a895b58f67b7d54277971  cindra_0.1.0+chromium.162.0.8223.0_amd64.deb
653dc18c3332aed176f701e4fce4d1c08ee179a025416791439b947732243fb8  cindra-0.1.0-linux-x64.tar.gz
```

A real `dpkg -i` in the Ubuntu 24.04 container succeeds; the installed
`/usr/lib/cindra/chrome_sandbox` is `4755 root:root`, `/usr/bin/cindra` is
present, `/usr/lib/cindra/extensions/cindra_adblock.crx` is present and
`/usr/bin/cindra --version` prints `Cindra 162.0.8223.0`.

## Automated verification (Linux container)

| Check | Result | Report |
|---|---|---|
| `chrome --version` (build, extracted deb, extracted tar) | `Cindra 162.0.8223.0` | `environment.txt` |
| `ldd chrome` missing libraries | 0 | `environment.txt` |
| Package structure/checksums/launchers (`scripts/tests/linux-package-checks.sh`) | **40 / 40** | `linux-package-checks.txt` |
| UI smoke IT (`ui-smoke.mjs --lang it`) | **15 / 15** | `ui-smoke-it.json` |
| UI smoke EN (`ui-smoke.mjs --lang en`) | **15 / 15** | `ui-smoke-en.json` |
| UI smoke IT on extracted `.deb` install layout | **15 / 15** | `ui-smoke-deb-it.json` |
| Accessibility audit IT (AX, contrast, targets, focus, reflow, zoom, preferences, completed page) | **40 / 40** | `accessibility-audit.json` |
| Bundled ad-block smoke (off, opt-in CRX, block, Settings toggle, off/on, restart) | **10 / 10** | `adblock-smoke.json` |
| Session preservation smoke (4 tabs, 25 s background) | **9 / 9** | `session-smoke.json` |
| Compatibility smoke (unpacked MV3, SW, alarms, content script, messaging, DNR static/dynamic, popup, DevTools targets, storage restart) | **12 / 12** | `compat-smoke.json` |
| Privacy audit (NetLog, 8 s settle) | 5 hosts, **0 unexpected** | `privacy-audit.json` |

Privacy hosts observed on Linux: `clients2.google.com`, `edgedl.me.gvt1.com`,
`fonts.gstatic.com`, `update.googleapis.com`, `www.gstatic.com` — the expected
component/extension update and NTP static assets; no telemetry/UKM/crash hosts.

Notes on test environment: the container runs as root without a desktop
session, so browser tests ran under Xvfb with a wrapper adding `--no-sandbox`;
the packaged `.deb` installs `chrome_sandbox` setuid root via `postinst` on real
systems. Chromium locale comes from the environment on Linux; tests set
`LANG=it_IT.UTF-8` / `LANG=en_US.UTF-8`.

## Install instructions

```bash
# Debian/Ubuntu (resolves runtime dependencies)
sudo apt install ./cindra_0.1.0+chromium.162.0.8223.0_amd64.deb
cindra

# Portable tree
tar -xzf cindra-0.1.0-linux-x64.tar.gz
cd cindra-0.1.0-linux-x64
./install.sh            # installs into ~/.local (bin/cindra, lib, desktop entry, icons)
# or run in place:
./bin/cindra

# Verify checksums
sha256sum -c cindra-0.1.0-linux-x64.sha256
```

## Known limitations of the Linux preview

- Chrome profile importer is Windows-only (the Settings dialog lists no Chrome
  profile on Linux); listed as a 0.5 roadmap item.
- The Windows working-set trim patch (0017) is Windows-specific; the Linux
  build preserves sessions (9/9 session smoke) but does not yet have a Linux
  memory-reclaim policy (roadmap 0.5).
- No custom Linux updater yet: updates are manual or via the package manager
  (roadmap 0.5/1.0).
- No PGO/ThinLTO for the Linux preview build (official settings with
  `use_thin_lto=false`, `chrome_pgo_phase=0`); binary size is 478 MB and the
  `.deb` is 150 MB.
- Clean Ubuntu LTS / Debian desktop VM install, Wayland/X11, GPU/compositing,
  system theme integration, audio and Widevine licensed playback still require
  manual validation on a real desktop (not possible in the headless container).
- First-run setup copy still mentions Windows settings on Linux; native Linux
  strings polish is pending.
