# Cindra privacy statement

Cindra is a local-first desktop browser. It has no Cindra account system, no
sync service, no analytics/telemetry SDK and no crash-upload pipeline.

## What Cindra does not do

- No sign-in, account creation or profile sync.
- No Google AI features, Lens, Translate, Compose or Optimization Guide.
- No metrics, UKM, field-trial uploads or automatic crash uploads.
- No prewarming, search preloading or background mode.
- No remote ad-blocker or filter-list fetching: the optional bundled blocker
  contains a local, self-authored domain list.
- The optional Chrome importer copies Chrome's databases to a temporary folder
  and never writes to Chrome's profile files.

## Network endpoints kept by design

Cindra keeps the Chromium services needed for a safe, compatible browser:

- **Safe Browsing** (`*.googleapis.com` / `safebrowsing.googleapis.com`) for
  malware/phishing protection.
- **Component updates** (`update.googleapis.com` and Chromium component update
  hosts) for security components such as CRLSet, Widevine and certificate data.
- **Chrome Web Store** (`chromewebstore.googleapis.com`,
  `clients2.google.com`, `clients2.googleusercontent.com`, `*.gvt1.com` and
  related update hosts) so extensions can be installed and kept up to date.
- **Google search** when you search, because Google is the default search
  engine (you can change it in Settings).
- **Secure DNS (DoH) auto-upgrade probe** (`chrome.cloudflare-dns.com`) when
  Chromium's Secure DNS auto-upgrade is active for the current network.
- Static Google fonts used by the new tab page (`fonts.gstatic.com`,
  `www.gstatic.com`) where applicable.

`node scripts/privacy-audit.mjs` captures a fresh-profile Chromium NetLog and
checks that only these expected host families are contacted. The 0.1.0
completion audit found 8 hosts, all in this list and 0 unexpected hosts.

## Local data

Your profile data is stored locally in your Windows/Linux user profile
(`User Data` directory). Deleting the profile or uninstalling with
`--delete-profile` removes it. Uninstalling the application does not delete
your user data by default.

## Extensions and components

Third-party extensions you install, and proprietary components such as
Widevine, have their own privacy practices. Cindra does not add tracking to
them; an extension can still make network requests according to the
permissions you grant.

## Changes

This statement is versioned with the repository. Material changes to network
behaviour or data handling must be documented in `docs/releases/` and
validated with `scripts/privacy-audit.mjs` before a release.
