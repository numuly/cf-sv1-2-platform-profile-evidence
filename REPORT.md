# Test report — v5 series built and loaded on CF-SV1-2

Date: 2026-12-04. Build, load and functional test of the **posted v5**
series on this unit. This is the v5 counterpart of the v4 report in
`docs/archive/v4-20261026.md`; the v4 report and its logs are kept as
history.

## Exact series

Patchwork series **1230365**, posted 2026-12-03 16:58 +0800:

| part | Message-ID |
|---|---|
| 0/2 cover | `<20261203085856.1005881-1-alexyeo362@gmail.com>` |
| 1/2 driver | `<20261203085856.1005881-2-alexyeo362@gmail.com>` |
| 2/2 CF-SV1-2 entry | `<20261203085856.1005881-3-alexyeo362@gmail.com>` |

Blob hashes of `drivers/platform/x86/panasonic-laptop.c`:

```
pre-image (v5 base)   ef2ada1ba6273cde4ecba3de1f6dd12448c4bfc2
post 1/2              06b45043d81eb2fdb6470f7b10de808489e96889
post 2/2              cb0b9bd49e3874ded935eb4a7ee0e6d94875b94b
built source          cb0b9bd49e3874ded935eb4a7ee0e6d94875b94b
```

The built `.c` is byte-identical to the posted series. The v5 base carries
the accepted `pr_fmt` commit (plus unrelated `for-next` changes: a comment
typo, the `KEY_FN` keymap entry and the 48/49 key handling), so the file hash
differs from v4 even though the driver change itself is unchanged: the v4 and
v5 patches have the same `+372 / -1` line sets (verified against the v4 text
from `<20261025191300.1259541-1-alexyeo362@gmail.com>`).

## Environment

| | |
|---|---|
| machine | Panasonic CF-SV1-2 (DMI `CFSV1-2`, board `CFSV1-2H`), i5-1145G7 |
| BIOS | V2.00L24 (2026-08-27) |
| kernel | `7.3.4+deb13-amd64` (Debian 13), gcc 14.2.0 |
| headers | `linux-headers-7.3.4+deb13-amd64` |
| config | `CONFIG_PANASONIC_LAPTOP=m`, `CONFIG_ACPI_PLATFORM_PROFILE=y` |
| tools | acpi-call 1.2.2; sysbench 1.0.20 (installed for the follow-up campaign) |
| suspend | `[s2idle]` only (no deep S3) |
| state | AC power, no thermald, no userspace governor (`sv off`), PPD stopped |

`sv` and the power-profiles daemon are both consumers/possible writers of the
same EC state, so the test was run with `sv` stopped (its sentinel was stopped
first) and `power-profiles-daemon` stopped and runtime-masked. The monitor in
`data/driver/v5-20261204/10-no-sv-monitor.log` covers the whole functional pass.

## Build

The series was applied to its exact pre-image and built out-of-tree against
the running headers:

```sh
git am v5.mbox   # v5 thread mbox (Message-IDs above); patches 1/2 and 2/2
cp .../panasonic-laptop.c build/
printf 'obj-m += panasonic-laptop.o\n' > build/Makefile
make -C /lib/modules/$(uname -r)/build M=$PWD/build modules
rmmod panasonic_laptop
insmod build/panasonic-laptop.ko
```

The `.c` must sit next to the module `Makefile`; see
`docs/archive/v4-20261026.md` for the gotchas shared with the v4 build.

## Results

### Choices and round-trip

```
choices(legacy): cool quiet performance
choices(class):  cool quiet performance
```

| set target | legacy | class | `CEFM` | `EPLE` |
|---|---|---|---|---|
| `cool` | cool | cool | 0x0 | 0x1 |
| `quiet` | quiet | quiet | 0x1 | 0x1 |
| `performance` | performance | performance | 0x0 | 0x0 |

Both write paths were exercised for all three choices
(`03-roundtrip-legacy.log`, `04-roundtrip-class.log`), and a repeated write
of `quiet` stayed `quiet` with the same EC values.

### Custom

Writing the unmapped combination straight to the EC (`SEFM 1`, `SEPL 0`)
changes `get()` to `custom` on both frontends without a profile write in
between, i.e. `get()` really queries the firmware:

```
before         quiet     quiet     0x1  0x1
after          custom    custom    0x1  0x0
restore        performance ...
```

### ABI rejects

| value | legacy `platform_profile` | class `platform-profile-0/profile` |
|---|---|---|
| `custom` | `EINVAL` | `EOPNOTSUPP` |
| `max-power` | `EOPNOTSUPP` | `EOPNOTSUPP` |

The class device validates against `choices` and returns `EOPNOTSUPP` for any
value outside it; the legacy frontend maps the unmapped-profile case to
`EINVAL`. Both reject the write and leave the current profile unchanged.

### Suspend/resume

| state before | cycle | after resume | `CEFM`/`EPLE` | write after resume |
|---|---|---|---|---|
| `cool` | s2idle, 12 s RTC wake | cool | 0x0 / 0x1 | `quiet` works |
| `quiet` | s2idle, 12 s RTC wake | quiet | 0x1 / 0x1 | `performance` works |

The profile set before suspend survives the cycle, and a write after resume
still reaches the EC.

### dmesg

No module, ACPI or resume errors; only the expected input-device line and
`PM: suspend entry/exit` (`09-dmesg-filtered.txt`; it covers the whole session,
including both suspend checks in `07`/`08`).

## Quantitative 4-state campaign (AC)

Same method as `data/linux/ac-4state/`: 3 interleaved rounds × 4 states, 30 s
settle, 60 s `sysbench cpu --threads=8`, cooldown, 1 Hz RAPL + thermal
sampling. The v5 module stayed loaded; each run records the
`platform_profile` the driver reports after the EC write.

| state (EC) | `platform_profile` | sysbench e/s (median) | pkg W (median) | pkg max °C |
|---|---|---|---|---|
| `SEFM 0 SEPL 1` | `cool` | 9097.8 | 10.09 | 47 |
| `SEFM 1 SEPL 1` | `quiet` | 9021.4 | 9.92 | 54 |
| `SEFM 0 SEPL 0` | `performance` | 14422.9 | 24.22 | 74 |
| `SEFM 1 SEPL 0` | `custom` (not settable via the ABI) | 14428.6 | 25.16 | 84 |

The v3/v4 table (8311/9.96/50, 8272/9.95/60, 13070/26.32/84,
13153/25.63/88) still describes the same code; absolute scores differ because
this campaign ran on Debian `7.3.4` with sysbench 1.0.20. The conclusion is
unchanged: the TDP toggle is the power lever (~10 W vs ~24–25 W), the fan
toggle a temperature lever at essentially equal power.

Validity: 12/12 runs, post-write `CEFM`/`EPLE` matches every state, `AC=1` in
all pre/post contexts, `MSR 0x610` 28/60 W in every run, and the 2 s monitor
(692 samples) saw no `sv*` unit, no control socket, no PPD, and no AC=0.
`S0IX`/`PWRS` are `AE_NOT_FOUND` in the `.meta` files because the harness
reads them under the EC path; they are platform-level root objects and are
not used by the profile test (the historical metas have the same placeholder).

## Not a userspace-governor artifact

`10-no-sv-monitor.log` samples every 250 ms during the functional pass:

```
samples: 40
non-inactive unit samples: 0
socket present samples:   0
sv process samples > 0:   0
EPP values:               balance_performance
no_turbo values:          0
journal sv lines (window): 0
```

All `sv*` units stayed inactive, `/run/sv/control.sock` never existed, no
`sv`/`sv-hw` process ran, and EPP/`no_turbo` did not move. `sv` itself never
writes the EC; the only EC writer is `sv-hw`, which was not running.

## Caveats

- The build runs the exact v5 source on Debian's `7.3.4` kernel, not on the
  `platform-drivers-x86/for-next` tree v5 was posted against. The v4 test used
  the same approach (v7.3 source on 7.2.9) and was accepted.
- Only s2idle is available on this unit; "resume" above is s2idle, not S3.
- The v5 campaign ran on `7.3.4` with sysbench 1.0.20; the historical v3
  campaign ran on Ubuntu `7.0.0`. Absolute throughput and wattage differ,
  which is why the historical table in `data/linux/README.md` is not replaced.
- The class-device `custom` errno (`EOPNOTSUPP`) differs from the legacy one
  (`EINVAL`); this is the kernel class wrapper's validation, not a driver
  difference, and is noted so a Tested-by reply does not quote the wrong value.

## Evidence

| file | contents |
|---|---|
| `data/driver/v5-20261204/00-environment.txt` | machine, BIOS, kernel, tool versions, suspend mode |
| `data/driver/v5-20261204/01-verification.txt` | Message-IDs and blob hashes |
| `data/driver/v5-20261204/02-choices.log` | both frontends' choice lists |
| `data/driver/v5-20261204/03-roundtrip-legacy.log` | legacy writes, read-back and EC cross-check |
| `data/driver/v5-20261204/04-roundtrip-class.log` | class writes, idempotent quiet |
| `data/driver/v5-20261204/05-custom.log` | direct-EC custom state and restore |
| `data/driver/v5-20261204/06-abi-reject.log` | rejected values on both frontends |
| `data/driver/v5-20261204/07-suspend-cool.log` | cool s2idle cycle and post-resume write |
| `data/driver/v5-20261204/08-suspend-quiet.log` | quiet s2idle cycle and post-resume write |
| `data/driver/v5-20261204/09-dmesg-filtered.txt` | filtered dmesg for the session |
| `data/driver/v5-20261204/10-no-sv-monitor.log` | 250 ms governor monitor |
| `data/driver/v5-20261204/10-no-sv-monitor.summary` | monitor aggregate |
| `data/driver/v5-20261204/11-restore.txt` | machine returned to the stock module |
| `data/driver/v5-20261204/scripts/functional.sh` | the harness that produced the functional logs |
| `data/driver/v5-20261204/ac-4state/` | 3 × 4 AC campaign: per-run CSV/meta/windows, `summary.csv`, `run.log`, `monitor.log` |
| `data/driver/v5-20261204/ac-4state/README.md` | campaign-specific notes and validity checks |
