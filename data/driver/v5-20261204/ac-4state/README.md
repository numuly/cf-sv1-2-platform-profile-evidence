# ac-4state — v5 AC power/temperature matrix

3 interleaved rounds × 4 states on AC, same method as
`../../../linux/ac-4state/` and `../../../../docs/METHOD.md`: write
`SEFM`/`SEPL` through `acpi_call`, 30 s settle, 60 s
`sysbench cpu --threads=8`, cooldown, 1 Hz RAPL + thermal sampling.

The v5 module was loaded for the whole run, so each `.meta` also records the
`platform_profile` the driver reports after the EC write; all 12 match the
expected cool/quiet/performance/custom mapping. `sv` was off and
`power-profiles-daemon` was stopped/masked for the entire campaign.

Snapshot tag: `v5-ac-4state-20261204` (AC campaign).

| state (EC) | `platform_profile` | sysbench e/s (median) | pkg W (median) | pkg max °C |
|---|---|---|---|---|
| `SEFM 0 SEPL 1` | `cool` | 9097.8 | 10.09 | 47 |
| `SEFM 1 SEPL 1` | `quiet` | 9021.4 | 9.92 | 54 |
| `SEFM 0 SEPL 0` | `performance` | 14422.9 | 24.22 | 74 |
| `SEFM 1 SEPL 0` | `custom` | 14428.6 | 25.16 | 84 |

Same conclusion as the v3/v4 campaign: the TDP toggle is the power lever
(~10 W locked vs ~24–25 W unlocked) and the fan toggle is a temperature lever
at essentially equal package power. Absolute numbers differ from
`../../../linux/ac-4state/` because this run used Debian `7.3.4` and sysbench 1.0.20;
the historical table is left unchanged.

## Validity checks

- 12/12 runs; each run's post-write `CEFM`/`EPLE` matches the state written.
- Every `.meta` has `AC=1` in both the pre and post context.
- `MSR 0x610` reads 28/60 W in every run.
- `monitor.log` (692 samples, 2 s): 0 samples with AC=0, 0 with PPD active,
  0 with an `sv*` unit active, 0 with the control socket, 0 `sv` processes.
- `platform_profile` recorded after each write is cool/quiet/performance/
  custom as expected.

The `ppd: active` line at the top of `campaign.log` is the preflight snapshot
taken before the runner stopped and runtime-masked PPD; `monitor.log` shows
`ppd=inactive` in all 692 samples.

`S0IX`/`PWRS` show `AE_NOT_FOUND` in the `.meta` files because the harness
reads them under the EC path; both are platform-level root objects
(`\S0IX`/`\PWRS`). The historical `../../../linux/ac-4state/` metas have the same
placeholder. Neither value is used by the profile test.

## Files

| file | contents |
|---|---|
| `summary.csv` | per-run score, package watts, max package temperature |
| `r<round>_<state>.csv` | 1 Hz `epoch,energy_uj,pkg,TCPU,SEN1` samples |
| `r<round>_<state>.csv.windows` | load-window start/end epochs |
| `r<round>_<state>.csv.meta` | pre/post context, score, state, `platform_profile`, MSR |
| `run.log` | per-run progress and per-state medians |
| `monitor.log` | 2 s sv/PPD/EPP/AC monitor for the whole campaign |
| `campaign.log` | wrapper output for the whole campaign |
