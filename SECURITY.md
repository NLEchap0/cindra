# Security policy

Cindra is a Chromium downstream. Security fixes in Chromium are inherited when
Cindra is rebuilt on a newer Chromium base; Cindra-specific code is small and
lives in the versioned patch series in `src/patches/` plus `src/overrides/`.

## Reporting a vulnerability

Please **do not open a public issue** for a suspected vulnerability.

Use GitHub's private vulnerability reporting for this repository
(**Security → Report a vulnerability**, or the repository's Security advisory
form). Include:

- affected Cindra version (from `chrome://version`) and Windows/Linux version;
- Chromium base version (`version.json` / `chrome://version`);
- clear reproduction steps or proof of concept;
- impact assessment and any suggested fix;
- whether the issue is Cindra-specific or inherited from upstream Chromium.

We aim to acknowledge reports within 7 days and provide a status update within
14 days. Fixes are handled in a private branch until a signed release is ready;
upstream Chromium issues should also be reported to the Chromium project.

## Supported versions

- Only the latest signed release is supported for security updates.
- The 0.1.0 unsigned preview installer is provided for testing only and must
  not be used for sensitive browsing.
- Source builds are supported on a best-effort basis; always build from the
  latest release tag and apply the patch series.

## Release and update security

- Windows release artifacts must be Authenticode-signed (SHA-256 + timestamp)
  before publication; signing and feed scripts fail closed without a valid
  certificate.
- The updater requires HTTPS allowlisted hosts, SHA-256 payload verification,
  Authenticode status `Valid` with a pinned SHA-256 publisher thumbprint,
  monotonic Cindra/Chromium versions and rollback protection.
- Linux packages are published with SHA-256 checksums; install from the
  release page or the project repository.

## Scope and known boundaries

- Cindra keeps Chromium's sandbox, Safe Browsing and component updater.
- Cloud sync, sign-in, telemetry and AI services are intentionally absent.
- Third-party extensions and DRM components are governed by their own security
  models and licences.
- Social engineering, denial of service against third-party sites and issues
  in unsupported preview builds may be out of scope.
