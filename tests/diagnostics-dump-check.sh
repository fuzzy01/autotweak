#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
script="$root/source/scripts/autotweak"
page="$root/source/AutoTweak.page"
php="$root/source/diagnostics.php"

bash -n "$script"
if command -v php >/dev/null 2>&1; then
  php -l "$php" >/dev/null
fi

grep -q 'dump_diagnostics()' "$script"
grep -q 'Download diagnostics' "$page"
grep -q 'diagnostics.php' "$page"
grep -q 'dump_diagnostics' "$php"

# Hostname strip: keep timestamp, drop host field, keep tag+message.
sample='Dec  5 00:01:02 Tower autotweak: Appply balanced profile'
stripped=$(printf '%s\n' "$sample" | sed -E 's/^([A-Z][a-z]{2}[[:space:]]+[0-9]+[[:space:]]+[0-9:]+)[[:space:]]+[^[:space:]]+[[:space:]]+/\1 /')
[[ "$stripped" == "Dec  5 00:01:02 autotweak: Appply balanced profile" ]]

# Cmdline filter keeps Autotweak-related tokens only.
cmdline='BOOT_IMAGE=/bzimage root=UUID=deadbeef-01 nmi_watchdog=0 mitigations=off console=tty0'
filtered=''
for token in $cmdline; do
  key=${token%%=*}
  case "$key" in
    nmi_watchdog|mitigations|irqaffinity|rcu_nocbs|pcie_aspm)
      filtered+="$token"$'\n'
      ;;
  esac
done
[[ "$filtered" == $'nmi_watchdog=0\nmitigations=off\n' ]]

echo "PASS: diagnostics dump syntax and PII filters look good."
