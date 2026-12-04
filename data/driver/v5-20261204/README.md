# v5-20261204 — functional test

Raw logs for `../../../REPORT.md`. The run was made on the CF-SV1-2 with the
exact posted v5 series, on `7.3.4+deb13-amd64`, AC power, `sv` stopped and
`power-profiles-daemon` stopped/masked.

Snapshot tag: `v5-test-20261204` (functional evidence).

| file | what it shows |
|---|---|
| `00-environment.txt` | kernel, BIOS, gcc, acpi-call, sysbench, suspend mode |
| `01-verification.txt` | v5 Message-IDs and the four blob hashes |
| `02-choices.log` | `cool quiet performance` on both frontends |
| `03-roundtrip-legacy.log` | legacy write → both reads → `CEFM`/`EPLE` |
| `04-roundtrip-class.log` | class write → both reads; quiet written twice |
| `05-custom.log` | `SEFM 1 SEPL 0` → `custom`; restore via the ABI |
| `06-abi-reject.log` | `custom`/`max-power` rejected (legacy and class) |
| `07-suspend-cool.log` | cool survives s2idle; post-resume write works |
| `08-suspend-quiet.log` | quiet survives s2idle; post-resume write works |
| `09-dmesg-filtered.txt` | module/ACPI/PM lines for the session |
| `10-no-sv-monitor.log` | 40 × 250 ms samples: units, socket, process, EPP |
| `10-no-sv-monitor.summary` | aggregate of the monitor |
| `11-restore.txt` | stock module and PPD restored after the test |
| `scripts/functional.sh` | harness; run as root with the test module built |
| `ac-4state/` | the 3 × 4 AC power/temperature campaign (own README) |

The harness expects the module at `/tmp/opencode/kmod-build/panasonic-laptop.ko`;
adjust `KO` at the top if it lives elsewhere. It restores the stock module and
PPD at the end, and leaves `sv` off (the `sv off` state used for the test).
