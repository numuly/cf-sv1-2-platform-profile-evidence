#!/bin/bash
set -u
START_S=$(date '+%Y-%m-%d %H:%M:%S')
LEG=/sys/firmware/acpi/platform_profile
CLS=/sys/class/platform-profile/platform-profile-0
EC='\_SB_.PC00.LPCB.EC0_'
KO=/tmp/opencode/kmod-build/panasonic-laptop.ko
log() { printf '%s\n' "$*"; }
ecr() { echo "$1" > /proc/acpi/call; tr -d '\0' < /proc/acpi/call; }
ecw() { echo "$1" > /proc/acpi/call; }
row() { printf '%-14s %-12s %-12s %-6s %-6s\n' "$1" "$(cat $LEG)" "$(cat $CLS/profile)" "$(ecr "${EC}.CEFM")" "$(ecr "${EC}.EPLE")"; }

{
  echo "date: $(date -Is)"
  echo "kernel: $(uname -a)"
  echo "gcc: $(gcc --version | head -1)"
  echo "sysbench: $(sysbench --version)"
  echo "acpi-call: $(dkms status acpi-call 2>/dev/null | tr '\n' ';')"
  echo "module vermagic: $(modinfo -F vermagic "$KO")"
  echo "mem_sleep: $(cat /sys/power/mem_sleep)"
  for f in sys_vendor product_name product_version board_name bios_version bios_date; do
    printf '%s: %s\n' "$f" "$(cat /sys/class/dmi/id/$f)"
  done
} > 00-environment.txt

{
  echo "v5 series: 1230365"
  echo "cover:      <20261203085856.1005881-1-alexyeo362@gmail.com>"
  echo "patch 1/2:  <20261203085856.1005881-2-alexyeo362@gmail.com>"
  echo "patch 2/2:  <20261203085856.1005881-3-alexyeo362@gmail.com>"
  echo
  echo "preimage (v5 base)  $(git -C /tmp/opencode/kbuild-base rev-parse HEAD~2:drivers/platform/x86/panasonic-laptop.c)"
  echo "post 1/2            $(git -C /tmp/opencode/kbuild-base rev-parse HEAD~1:drivers/platform/x86/panasonic-laptop.c)"
  echo "post 2/2            $(git -C /tmp/opencode/kbuild-base rev-parse HEAD:drivers/platform/x86/panasonic-laptop.c)"
  echo "built source        $(git hash-object /tmp/opencode/kmod-build/panasonic-laptop.c)"
  echo
  echo "build: make -C /lib/modules/$(uname -r)/build M=/tmp/opencode/kmod-build modules"
  echo "result: $(modinfo -F vermagic "$KO")"
} > 01-verification.txt

systemctl stop power-profiles-daemon 2>/dev/null
systemctl mask --runtime power-profiles-daemon >/dev/null 2>&1
rmmod panasonic_laptop 2>/dev/null
insmod "$KO"
sleep 1

{
  echo "choices(legacy): $(cat ${LEG}_choices)"
  echo "choices(class):  $(cat $CLS/choices)"
  echo "initial:         $(cat $LEG) / $(cat $CLS/profile)"
} > 02-choices.log

{
  echo "target                   legacy       class        CEFM     EPLE"
  for p in $(cat ${LEG}_choices); do
    echo "$p" > $LEG; sleep 0.4; row "$p"
  done
} > 03-roundtrip-legacy.log

{
  echo "target                   legacy       class        CEFM     EPLE"
  for p in $(cat $CLS/choices); do
    echo "$p" > $CLS/profile; sleep 0.4; row "$p"
  done
  echo
  echo "idempotent: quiet written twice via class"
  echo quiet > $CLS/profile; sleep 0.3; echo quiet > $CLS/profile; sleep 0.3; row "quiet twice"
} > 04-roundtrip-class.log

{
  echo "custom = passive + unlocked, written straight to the EC"
  row before
  ecw "${EC}.SEFM 1"; ecw "${EC}.SEPL 0"; sleep 0.4
  row after
  echo "restore via ABI (legacy): performance"
  echo performance > $LEG; sleep 0.4; row performance
} > 05-custom.log

{
  echo "=== legacy /sys/firmware/acpi/platform_profile ==="
  for v in custom max-power; do
    err=$( { echo "$v" > $LEG; } 2>&1 ); rc=$?
    printf '  %-10s exit=%d  %s\n' "$v" "$rc" "$err"
  done
  echo "=== class /sys/class/platform-profile/platform-profile-0/profile ==="
  for v in custom max-power; do
    err=$( { echo "$v" > $CLS/profile; } 2>&1 ); rc=$?
    printf '  %-10s exit=%d  %s\n' "$v" "$rc" "$err"
  done
  echo "state after rejects: $(cat $LEG)"
} > 06-abi-reject.log

{
  echo "profile before: $(cat $LEG)"
  echo cool > $LEG; sleep 0.4
  echo "set cool; CEFM=$(ecr "${EC}.CEFM") EPLE=$(ecr "${EC}.EPLE")"
  rtcwake -m mem -s 12
  sleep 2
  echo "after resume: profile=$(cat $LEG) CEFM=$(ecr "${EC}.CEFM") EPLE=$(ecr "${EC}.EPLE")"
  echo quiet > $LEG; sleep 0.4
  echo "write after resume: profile=$(cat $LEG) CEFM=$(ecr "${EC}.CEFM") EPLE=$(ecr "${EC}.EPLE")"
} > 07-suspend-cool.log 2>&1

{
  echo "profile before: $(cat $LEG)"
  echo quiet > $LEG; sleep 0.4
  echo "set quiet; CEFM=$(ecr "${EC}.CEFM") EPLE=$(ecr "${EC}.EPLE")"
  rtcwake -m mem -s 12
  sleep 2
  echo "after resume: profile=$(cat $LEG) CEFM=$(ecr "${EC}.CEFM") EPLE=$(ecr "${EC}.EPLE")"
  echo performance > $LEG; sleep 0.4
  echo "write after resume: profile=$(cat $LEG) CEFM=$(ecr "${EC}.CEFM") EPLE=$(ecr "${EC}.EPLE")"
} > 08-suspend-quiet.log 2>&1

{
  for i in $(seq 1 40); do
    printf '%s units=[%s] sock=%s svproc=%s epp=%s no_turbo=%s ac=%s\n' \
      "$(date +%H:%M:%S.%3N)" \
      "$(systemctl is-active sv.service sv-hw.service sv-sentinel.service sv-epp.service sv-soak.service 2>/dev/null | paste -sd,)" \
      "$([ -S /run/sv/control.sock ] && echo YES || echo no)" \
      "$(ps -eo cmd | grep -cE '^(/usr/bin/sv|/usr/bin/sv-hw|/usr/libexec/sv/)')" \
      "$(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null)" \
      "$(cat /sys/devices/system/cpu/intel_pstate/no_turbo 2>/dev/null)" \
      "$(cat /sys/class/power_supply/AC*/online 2>/dev/null | paste -sd,)"
    sleep 0.25
  done
} > 10-no-sv-monitor.log

dmesg --since "$START_S" | grep -iE 'panasonic|platform_profile|PM: suspend|PM: resume|Call Trace|BUG:' | tail -20 > 09-dmesg-filtered.txt

{
  echo "samples: $(wc -l < 10-no-sv-monitor.log)"
  echo "non-inactive unit samples: $(grep -cv 'units=\[inactive,inactive,inactive,inactive,inactive\]' 10-no-sv-monitor.log)"
  echo "socket present samples:   $(grep -c 'sock=YES' 10-no-sv-monitor.log)"
  echo "sv process samples > 0:   $(awk -F'svproc=' '{split($2,a," "); if (a[1]+0>0) c++} END{print c+0}' 10-no-sv-monitor.log)"
  echo "EPP values:               $(sed -n 's/.*epp=\([^ ]*\).*/\1/p' 10-no-sv-monitor.log | sort -u | paste -sd,)"
  echo "no_turbo values:          $(sed -n 's/.*no_turbo=\([^ ]*\).*/\1/p' 10-no-sv-monitor.log | sort -u | paste -sd,)"
  echo "journal sv lines (window): $(journalctl --since '-3 min' --no-pager 2>/dev/null | grep -icE 'sv-hw|sv\.service|sv-epp|sv-sentinel|sv-soak')"
} > 10-no-sv-monitor.summary

echo cool > $LEG; sleep 0.3
rmmod panasonic_laptop
modprobe panasonic_laptop
systemctl unmask --runtime power-profiles-daemon >/dev/null 2>&1
systemctl start power-profiles-daemon
sleep 1
{
  echo "stock module: $(lsmod | awk '/^panasonic_laptop/{print $1" refcount="$3}')"
  echo "platform_profile present: $(ls /sys/firmware/acpi/platform_profile 2>&1)"
  echo "ppd: $(systemctl is-active power-profiles-daemon) / $(powerprofilesctl get 2>/dev/null)"
  echo "sv units: $(systemctl is-active sv.service sv-hw.service sv-sentinel.timer 2>/dev/null | paste -sd,)"
} > 11-restore.txt
