#!/usr/bin/env bash
# Checks boot_param_state and unraid_saved_boot_params from source/scripts/autotweak
# against example boot files: which Unraid boot options count as on, on after the
# next reboot, or on until the next reboot.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
script="$root/source/scripts/autotweak"
tmp=$(mktemp -d) || exit 2
trap 'rm -rf "${tmp:?}"' EXIT

# Load the two functions with their file paths pointed at the example files.
extract() {
  sed -n "/^$1() {/,/^}/p" "$script"
}
funcs=$(extract unraid_saved_boot_params; extract boot_param_state)
[[ "$funcs" == *"unraid_saved_boot_params() {"* && "$funcs" == *"boot_param_state() {"* ]]
funcs=${funcs//\/boot\/grub\/grub.cfg/$tmp/grub.cfg}
funcs=${funcs//\/boot\/syslinux\/syslinux.cfg/$tmp/syslinux.cfg}
funcs=${funcs//\/proc\/cmdline/$tmp/cmdline}
eval "$funcs"

fails=0
check() {
  local param=$1 want=$2 got
  got=$(boot_param_state "$param") || true
  if [[ "$got" == "$want" ]]; then
    echo "ok   $param -> '${got}'"
  else
    echo "FAIL $param -> '${got}', expected '${want}'"
    fails=$((fails + 1))
  fi
}

# syslinux.cfg as Unraid writes it, with CRLF line ends. Only the "Unraid OS"
# entry counts: the GUI Mode entry carries a parameter of its own.
printf '%s\r\n' \
  'default menu.c32' \
  'label Unraid OS' \
  '  menu default' \
  '  kernel /bzimage' \
  '  append initrd=/bzroot pcie_aspm=off' \
  'label Unraid OS GUI Mode' \
  '  kernel /bzimage' \
  '  append initrd=/bzroot,/bzroot-gui nvme_core.default_ps_max_latency_us=0' > "$tmp/syslinux.cfg"

echo 'BOOT_IMAGE=/bzimage initrd=/bzroot pcie_aspm=off' > "$tmp/cmdline"
check pcie_aspm=off on
check nvme_core.default_ps_max_latency_us=0 ''

echo 'BOOT_IMAGE=/bzimage initrd=/bzroot' > "$tmp/cmdline"
check pcie_aspm=off on-after-reboot

echo 'BOOT_IMAGE=/bzimage initrd=/bzroot nvme_core.default_ps_max_latency_us=0' > "$tmp/cmdline"
check nvme_core.default_ps_max_latency_us=0 on-until-reboot

# Whole tokens only
echo 'BOOT_IMAGE=/bzimage pcie_aspm=offx xnvme_core.default_ps_max_latency_us=0 nvme_core.default_ps_max_latency_us=00' > "$tmp/cmdline"
check nvme_core.default_ps_max_latency_us=0 ''

# With grub.cfg present, Unraid boots with GRUB: syslinux.cfg no longer counts.
printf '%s\n' \
  "menuentry 'Unraid OS' {" \
  '  linux /bzimage nvme_core.default_ps_max_latency_us=0' \
  '  initrd /bzroot' \
  '}' \
  "menuentry 'Unraid OS GUI Mode' {" \
  '  linux /bzimage pcie_aspm=off' \
  '  initrd /bzroot,/bzroot-gui' \
  '}' > "$tmp/grub.cfg"
echo 'BOOT_IMAGE=/bzimage' > "$tmp/cmdline"
check nvme_core.default_ps_max_latency_us=0 on-after-reboot
check pcie_aspm=off ''

if (( fails > 0 )); then
  echo "FAIL: $fails case(s)"
  exit 1
fi
echo "PASS: Unraid boot options are read from the Unraid OS entry only, as whole tokens."
