# Code signing policy

## Statement

**Free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org).**

Cindra is an open-source project licensed under BSD-3-Clause. For versions
that contain a publicly trusted signature, Windows release binaries submitted
through SignPath are built from the public Cindra repository in a GitHub
Actions workflow (`.github/workflows/signpath-sign.yml`) and signed by
SignPath.io with a certificate issued to SignPath Foundation.

## Current status

Cindra 1.0.0, 1.1.0, 1.1.1, 1.1.2 and 1.1.3 were published without a publicly
trusted Authenticode certificate. Their Windows artifacts are clearly marked:

- `CindraSetup-1.1.3-x64-unsigned.exe` — unsigned, for testing;
- `CindraSetup-1.1.3-x64-selfsigned.exe` — signed with a self-signed test
  certificate (`CN=Cindra Self-Signed Test`) whose public root is
  `Cindra-Test-Root.cer`. It is not trusted by Windows unless a tester
  manually imports that root on a test machine, and it is **not** a substitute
  for SignPath/CA code signing. The same naming applies to the retained
  1.0.0, 1.1.0, 1.1.1 and 1.1.2 artifacts.

The SignPath submission workflow and artifact configurations are in the
repository so that releases can be automatically signed once the project is
accepted into the SignPath Foundation program and a GitHub-hosted Windows
build runner is available.

**Application status:** SignPath Foundation application submitted on
2026-12-23 (project Cindra, repository `NLEchap0/cindra`, GitHub Actions build
system); awaiting review. Because the Chromium build needs more than 80 GB of
disk, the workflow requires a GitHub-hosted larger Windows runner
(`CINDRA_WINDOWS_RUNNER` repository variable), not the standard free runner.

## Team roles and signing approval

Cindra is maintained by `NLEchap0` (Bryan Luca Ciaponi) under the Cindra
project.

- **Authors / committers:** [NLEchap0](https://github.com/NLEchap0) — owns the
  repository and is responsible for all source changes.
- **Reviewers:** [NLEchap0](https://github.com/NLEchap0) — every change to the
  patch series, build scripts, workflow or release configuration is reviewed
  before it reaches `main`.
- **Approvers:** [NLEchap0](https://github.com/NLEchap0) — every signing
  request must be approved manually in SignPath.io before binaries are signed.

Signing requests are never created from untrusted pull requests; the workflow
uses GitHub Actions environments with required manual approval and the
SignPath API token stored as an encrypted repository secret.

## What gets signed

The release workflow signs, in order:

1. The Windows browser binaries (`chrome.exe`, `chrome.dll`, `chrome_elf.dll`,
   `chrome_renderer.dll`, `chrome_proxy.exe`, `chrome_pwa_launcher.exe`,
   `notification_helper.exe`, `chrome_wer.dll`, `elevation_service.exe`,
   `setup.exe`) via `.signpath/prearchive.xml`.
2. After repacking from the signed binaries, `mini_installer.exe` via
   `.signpath/installer.xml`.

All signed PE files must carry the Cindra product metadata (product name
`Cindra` / `Cindra Installer`, matching product and file version, company
`Cindra`, Cindra copyright). SignPath origins are verified through the GitHub
connector; no locally built artifact is submitted for signing.

## Privacy

See [PRIVACY.md](../PRIVACY.md). Cindra does not transfer information to other
networked systems unless specifically requested by the user or required by the
documented browser services (Safe Browsing, component/extension updates, Web
Store and default search, Secure DNS auto-upgrade probe). There is no
telemetry, analytics, crash upload or account sync.

## Verification

Users can inspect a signed release with:

```powershell
Get-AuthenticodeSignature .\CindraSetup-1.1.3-x64-unsigned.exe |
  Format-List Status, SignerCertificate, TimeStamperCertificate
signtool verify /pa /all .\CindraSetup-1.1.3-x64-unsigned.exe
```

For SignPath-signed builds the signer publisher will be **SignPath
Foundation**. The SHA-256 of every release asset is published next to the
artifact and in `release-metadata.json`.
