#!/usr/bin/env bash
set -euo pipefail

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

cat > "$tmp" <<'EOF'
           CPU0       CPU1
 25:          0          0   PCI-MSI 1572864-edge      eth1
 26:          0          0   PCI-MSI 1572865-edge      eth1-TxRx-0
 40:          0          0   PCI-MSI 2097152-edge      eth10
 41:          0          0   PCI-MSI 2097153-edge      eth10-TxRx-0
 42:          0          0   PCI-MSI 2097154-edge      xhci_hcd:usb1
 43:          0          0   PCI-MSI 2097155-edge      xhci_hcd:usb10
EOF

old_eth1=$(grep -i "eth1" "$tmp" | awk '{print $1}' | tr -d ':' | xargs)
new_eth1=$(grep -iw "eth1" "$tmp" | awk '{print $1}' | tr -d ':' | xargs)

old_xhci=$(grep "xhci_hcd" "$tmp" | awk '{print $1}' | tr -d ':' | xargs)
new_xhci=$(grep -iw "xhci_hcd" "$tmp" | awk '{print $1}' | tr -d ':' | xargs)

echo "old_eth1=$old_eth1"
echo "new_eth1=$new_eth1"
echo "old_xhci=$old_xhci"
echo "new_xhci=$new_xhci"

# Before fix, eth1 also matched eth10 lines.
[[ "$old_eth1" == "25 26 40 41" ]]
# After fix, eth1 only matches eth1 and eth1-TxRx-* lines.
[[ "$new_eth1" == "25 26" ]]

# Device-name matching keeps both xhci_hcd lines, including :usb suffixes.
[[ "$old_xhci" == "42 43" ]]
[[ "$new_xhci" == "42 43" ]]

echo "PASS: IRQ name matching is delimiter-safe for eth1 vs eth10."
