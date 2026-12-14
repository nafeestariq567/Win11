# Module Quick Start: NVMe SSD Health Check & Telemetry (`ssd-health-check/`)

This module contains the NVMe SSD diagnostic script, CrystalDiskInfo SMART baseline snapshots, and storage event-log audit for both physical SSDs in this PC.

> [!TIP]
> Global host architecture and verified system specs are maintained in the root file: [`../SYSTEM_SPECS.md`](../SYSTEM_SPECS.md).
> AI Agent operating protocols are in: [`../START_HERE.md`](../START_HERE.md).

---

## 1. Quick Launch (One-Liner)

```powershell
irm https://raw.githubusercontent.com/nafeestariq567/Win11/main/ssd-health-check/Check-SSDHealth.ps1 | iex
```

Or run [`Run_SSD_Health_Check_Admin.cmd`](Run_SSD_Health_Check_Admin.cmd) as Administrator to include live CIM reliability counters and an online `chkdsk /scan` across `C:`, `D:`, and `E:`.

---

## 2. File Index

- [`README.md`](README.md) — Verified SSD audit report (`2026-12-15`), SMART breakdown vs. `2026-06-23` baseline, event log findings, and usage guide.
- [`Check-SSDHealth.ps1`](Check-SSDHealth.ps1) — PowerShell diagnostic script checking physical disks, partitions, volumes, `Get-StorageReliabilityCounter`, storage event logs, CrystalDiskInfo snapshots, and optional `chkdsk /scan`.
- [`Run_SSD_Health_Check_Admin.cmd`](Run_SSD_Health_Check_Admin.cmd) — Self-elevating 1-click wrapper that runs `Check-SSDHealth.ps1 -RunChkdsk`.
- [`reports/CrystalDiskInfo_20261215040320.txt`](reports/CrystalDiskInfo_20261215040320.txt) — Full CrystalDiskInfo 9.9.3 SMART & `IDENTIFY_DEVICE` export from `2026-12-15`.
