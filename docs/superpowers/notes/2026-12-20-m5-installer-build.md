# M5 scaffold - Cindra mini_installer built (2026-12-20)

Status: installer artifact built locally from `out/PgoUse`; **unsigned**
(signing remains blocked on the Authenticode certificate); not yet installed
on a clean VM.

## Build

    ninja -C out/PgoUse mini_installer

Prerequisite fixed on the build machine: the `create_installer_archive.py`
step needs `third_party/lzma_sdk/bin/host_platform/7za.exe`, which comes from
the CIPD package `infra/3pp/tools/7z/windows-amd64` (unavailable here because
CIPD cannot bootstrap). Fetched 7-Zip Extra 26.06
(`https://github.com/ip7z/7zip/releases/download/26.06/7z2606-extra.7z`) and
extracted `x64/7za.exe` into
`chromium/src/third_party/lzma_sdk/bin/host_platform/7za.exe` (checkout only,
never committed). Other installer compile steps needed no extra tools.

## Artifacts (in `chromium/src/out/PgoUse`, not committed)

| File | Size | Notes |
|---|---|---|
| `mini_installer.exe` | 179.6 MB | self-contained installer, unsigned |
| `chrome.packed.7z` | 176.6 MB | compressed archive |
| `chrome.7z` | 624.5 MB | uncompressed archive |
| `setup.exe` | 6.6 MB | installer setup engine |

Version resources verified with `VersionInfo`:

- ProductName / FileDescription: `Cindra Installer`
- CompanyName: `Cindra`
- ProductVersion / FileVersion: `162.0.8223.0`
- LegalCopyright: `Copyright 2026 The Chromium Authors and the Cindra contributors. All rights reserved.`
- Authenticode: `NotSigned`

SHA-256 hashes: `docs/evidence/batch2/installer-hashes.txt`.

## Still open for M5

- Sign all binaries with the user's Authenticode certificate and set up
  timestamping + SmartScreen reputation; never commit the certificate.
- Verify install/uninstall/default-browser registration on a clean VM, and
  the installer icon (the Lava `mini_installer.ico` replaced in patch 0004).
- Update the distribution tag `_chromium` passed by
  `chrome/installer/mini_installer/BUILD.gn` if needed for Cindra identity.
- Implement the minimal signed updater and its feed.

## Update 2026-12-22

Installer/updater tooling is implemented (see `docs/release-checklist.md`,
`scripts/verify-installer.ps1`, `scripts/release-feed.ps1`,
`scripts/sign-release.ps1`, `scripts/updater/` and 47 offline updater tests).
The final 0.1.0 completion build also bundles the opt-in ad-block CRX in
`Extensions\` via `default_extensions`; signing and clean-VM validation remain
blocked on the user's Authenticode certificate and VM tooling.
