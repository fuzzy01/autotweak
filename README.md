# Autotweak

Unraid plugin that adjusts the system's power profile for performance or energy efficiency, and fine-tunes TCP stack settings and NIC interrupt/queue affinities for network performance.

Settings live under **Utilities → AutoTweak**. Apply writes `/boot/config/plugins/autotweak/autotweak.cfg` and runs the `autotweak` script; the same apply runs again on array start (`event/started`).

Please note: This plugin is not compatible with other plugins that alter the same settings (for example tips-and-tweaks and similar power/network tweak peers). Do not run them together.

## Requirements

- Unraid **6.12.0** or newer (`min` in `autotweak.plg`)
- Flash-writable `/boot/syslinux/syslinux.cfg` for kernel command-line options

## Install

**Community Applications:** search for Autotweak and install.

**Manual `.plg`:** Apps → Install Plugin, or from the CLI:

```text
https://github.com/fuzzy01/autotweak/releases/latest/download/autotweak.plg
```

Uninstall from the Plugins page. Unapply runs automatically; reboot afterward so remaining boot-time and runtime defaults fully settle.

## Features

Matches the current Utilities page / `source/scripts/autotweak` apply path:

| Area | What it does |
|------|----------------|
| **Power Profile** | CPU scaling governor and energy/performance preference (Performance, Balanced, Power Save, Power Super Save); on Unraid 7.0 and later the governor is set by Unraid's Power Mode instead |
| **PCI ASPM Policy** | BIOS default, or force ASPM off / L0s+L1 / L0s+L1+L1+ |
| **PCI Power Management Control** | OS default, enable (`auto`), or disable (`on`); respects the PCI PM ban list |
| **SATA PM / Link PM** | Port runtime PM and link power policy (Performance / Balanced / Powersave) |
| **NIC IRQ affinities** | Place NIC IRQs/queues (prefer efficient CPUs on hybrid), enable XPS; optional ban list |
| **TCP tweak** | Buffer / related sysctls from max physical NIC speed; disable leaves system values alone and restores only what Autotweak changed |
| **Housekeeping** | Optional RCU offload / IRQ affinity toward E-cores (reboot) |
| **Advanced** | Turbo, Dynamic Boost (Intel HWP / AMD CPPC when available), NVMe APST idle policy, NMI watchdog, Realtek RTL8125/RTL8126 and RTL8168/RTL8111 ASPM when those drivers are loaded, Alder Lake preferred C-states, security mitigations, PC10 LTR hack |
| **Status** | Live ASPM / PCIe PM scrape on the page |

Several options need a **reboot** before they are active or before “default” is restored (ASPM/PCI/SATA default, housekeeping, NMI watchdog, Realtek ASPM, preferred C-states, mitigations). Help text on each field calls that out.

## Ban lists

Editable on the settings page (comma-separated; spaces around commas are fine). Invalid tokens are ignored and do not block Apply.

- **PCI PM Ban List** (`PCI_PM_BANNED`): Linux driver names whose PCI devices are skipped by PCI Power Management Control. Matched against `/sys/bus/pci/devices/*/driver`. Default: `mei_me,nouveau,radeon,xhci_hcd`.
- **NIC IRQ Ban List** (`NIC_IRQ_BANNED`): device or driver names whose IRQ CPUs are avoided when placing NIC affinities. Matched against `/proc/interrupts`. Default: `xhci_hcd`. **CPU0 is always banned** for NIC IRQ placement. Ban-list CPUs are only applied when at least four efficient CPUs are available.

## Diagnostics

**Utilities → AutoTweak → Download diagnostics** (`diagnostics.php` → `autotweak dump_diagnostics`).

The text dump is meant for forum or GitHub support. It includes Autotweak config, the last apply summary from syslog (if present), a scoped ASPM/PCIe PM slice, a NIC IRQ/XPS sample, and Autotweak-related kernel cmdline parameters only. Hostname and the full kernel cmdline are omitted; review the file before posting.

## Important caveats

- **Primary Unraid OS cmdline only.** Kernel parameters Autotweak owns are written only under the `label Unraid OS` block in `/boot/syslinux/syslinux.cfg`. GUI Mode and Safe Mode entries are left alone on purpose.
- **Unraid's own settings come first.** Where Unraid has its own setting for a knob, Autotweak leaves that knob alone and the page greys the control out with a link to Unraid's setting: Settings → Power Options → Power Mode (CPU governor, Unraid 7.0 and later), and the Boot Parameters options Disable PCIe ASPM (`pcie_aspm=off`) and Disable NVMe Deep Power States (`nvme_core.default_ps_max_latency_us=0`), also when they are saved for the next boot only.
- **Not a peer with other tweak plugins.** Anything else that also sets governors, ASPM, PCI/SATA PM, NIC IRQ affinity, TCP sysctls, or the same boot parameters will fight Autotweak.
- **Stability tradeoffs.** Aggressive ASPM, PCI/SATA power management, mitigations-off, and the PC10 hack can hurt stability or security; monitor after changes and revert if needed.
- **Partial restore on uninstall.** Unapply resets many settings; a reboot is still required for a full return to defaults. Some runtime knobs (for example NIC affinities) may not be fully reversed until reboot.

## Support

- Issues: https://github.com/fuzzy01/autotweak/issues
- Releases / `.plg` + package: https://github.com/fuzzy01/autotweak/releases
- Attach an Autotweak diagnostics dump when reporting problems.

## Build / contribute

Plugin sources live under `source/`. Packaging:

```bash
./build.sh              # version = today's YYYY.MM.DD
./build.sh 2026.12.14   # explicit version
```

Writes `build/autotweak-<version>.tgz` (contents of `source/`) and a `build/autotweak.plg` with matching `version` and `md5`. Works on macOS and Linux.

Small offline checks live in `tests/` (diagnostics dump filtering, PHP cfg guards, NIC IRQ name matching). CI (`.github/workflows/build.yml`) runs shellcheck on `*.sh` and `php -l` on `*.page` files.

License: GPL-3.0 (see `LICENSE`).
