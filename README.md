# CF-SV1-2 platform_profile — evidence

Measurements and the DMI entry for Panasonic **CF-SV1-2** in the
`panasonic-laptop` `platform_profile` series (current v5 thread:
<https://lore.kernel.org/platform-driver-x86/20261203085856.1005881-1-alexyeo362@gmail.com/>).
The driver change lives in that series; this repository holds the measurements,
the v4 standalone DMI entry, the posted v5 2/2 patch and the v5/v4 build/load reports.

## Results

| state (EC) | `platform_profile` | sysbench e/s | pkg W (median) | pkg max °C |
|---|---|---|---|---|
| `SEFM 0 SEPL 1` | `cool` | 8311 | 9.96 | 50 |
| `SEFM 1 SEPL 1` | `quiet` | 8272 | 9.95 | 60 |
| `SEFM 0 SEPL 0` | `performance` | 13070 | 26.32 | 84 |
| `SEFM 1 SEPL 0` | `custom` (not settable through the ABI) | 13153 | 25.63 | 88 |

3 rounds × 4 states, 60 s `sysbench cpu --threads=8`, 1 Hz RAPL, EPP=performance,
turbo on, `thermald` stopped. Method and limits: `docs/METHOD.md`.

* TDP toggle = power lever: ~10 W locked, ~26 W unlocked.
* Fan toggle = temperature lever: `quiet` ~10 °C hotter at equal power.
* On the same unit under Windows 11 the power lever is the OS EPP (~23 W package
  at EPP=0, ~6 W at EPP=100 — the same ballpark as Linux unlocked), with a wall
  peak of 34.7 W. All 15 firmware tables are byte-identical to the Linux dump.

The v5 re-run on Debian 7.3.4 reproduced the lever (10.09/9.92 W locked vs
24.22/25.16 W unlocked); the full table, build/load report and validity checks
are in `REPORT.md`. The table above is the original v3 measurement and is left
unchanged.

## Layout

```
REPORT.md                 current v5 test report (2026-12-04)
cf-sv1-platform_profile-quirk.patch      v4 standalone DMI entry (e929d252→69d255a0)
cf-sv1-platform_profile-v5-2of2.patch    posted v5 2/2 (06b45043→cb0b9bd4)
data/linux/               Linux measurements — the firmware path
data/windows/             Windows 11 measurements on the same unit
data/driver/v5-20261204/  v5 raw logs + 3 × 4 AC campaign
data/driver/v4-20261026/  v4 raw logs
data/superseded/          retracted round-1 data
docs/                     METHOD, COLUMNS, FAQ, TESTING
docs/archive/             v4 and v3 reports
tools/                    the measurement harness and the personal-data gate
```

To reproduce: v5 already carries the entry as patch 2/2 (the posted text is
saved as `cf-sv1-platform_profile-v5-2of2.patch`); for the v4 path,
`patch -p1 < cf-sv1-platform_profile-quirk.patch` on top of v4. Recipe and
build gotchas: `REPORT.md`; other models: `docs/TESTING.md`.

## Status

Upstream is at **v5** (2026-12-03), a proper non-RFC series; patch 2/2 is the
CF-SV1-2 entry and carries our `Signed-off-by:`. Alex confirmed the SV1
mapping (`cool`/`quiet`/`performance`, reusing `quirk_cf_sr4`).

The exact v5 series was built, loaded and round-trip tested on this unit on
2026-12-04: choices, both write frontends, `custom`, ABI rejects, two s2idle
cycles and dmesg (`REPORT.md`). The 3 × 4 AC campaign was re-run on the same
code and is in `data/driver/v5-20261204/ac-4state/`. The v5 `Tested-by:` was
sent on 2026-12-04; a follow-up clarified the test environment and the ABI
wording.

Data states: `v5-test-20261204` (functional v5 evidence),
`v5-ac-4state-20261204` (v5 AC campaign), `v4-test-20261026` (v4 evidence) and
`round-3-20261018` (v3 measurements). The round-1 AC table is retracted
(`data/superseded/`).

## Notes

* Serial numbers, the MSDM table, host names and Wi-Fi MAC addresses were
  removed from the published captures (`tools/check-personal-info.py`).
* The DMI entry is GPL-2.0-only, everything else CC-BY-4.0 (`REUSE.toml`); the
  two `data/windows/tools/*.bin` are third-party PawnIO modules.
