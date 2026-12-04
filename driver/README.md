# Driver test reports — CF-SV1-2

The shared DMI entry is `cf-sv1-platform_profile-quirk.patch` (patch 2/2 of
the current v5 series). Each test date has its own directory so the report
and its raw logs stay together.

| version | test date | report | logs | status |
|---|---|---|---|---|
| **v5** | 2026-12-04 | `v5-20261204/README.md` | `v5-20261204/logs/` | current |
| v4 | 2026-10-26 | `archive/v4-20261026/README.md` | `archive/v4-20261026/logs/` | superseded |
| v3 | 2026-10-16 | `archive/v3-20261016/README.md` | — (report only) | historical |

The v5 directory contains the functional report and the 3 × 4 AC campaign
(`v5-20261204/logs/ac-4state/`). Build/load recipes and gotchas are in each
report; the shared testing method is in `../docs/TESTING.md`.

## Convention

Reports are named `v<series>-<YYYYMMDD>` (version first, date second) and are
self-contained directories holding the report and its raw logs. This matches
the tags: `v5-20261204/` is the tree behind `v5-test-20261204` and
`v5-ac-4state-20261204`. Superseded versions keep the same scheme under
`archive/`; they are directories rather than tarballs so links, diffs and
review keep working.
