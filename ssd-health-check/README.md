# NVMe SSD Health Check & Forensic Audit (`ssd-health-check/`)

Automated storage health audit toolkit and baseline SMART documentation for both NVMe SSDs installed in **DESKTOP-7LV0LO3** (Acer Predator PH317-53, running behind the `Intel(R) Chipset SATA/PCIe RST Premium Controller` / `iaStorAC` driver).

---

## ⚡ Quick Run

### Non-destructive check (PowerShell):
```powershell
irm https://raw.githubusercontent.com/nafeestariq567/Win11/main/ssd-health-check/Check-SSDHealth.ps1 | iex
```

### Full elevated audit + online NTFS scan (`chkdsk /scan`):
Double-click [`Run_SSD_Health_Check_Admin.cmd`](Run_SSD_Health_Check_Admin.cmd), or run in an **Administrator PowerShell**:
```powershell
.\Check-SSDHealth.ps1 -RunChkdsk
```

> [!NOTE]
> Because both NVMe SSDs sit behind Intel RST (`BusType = RAID`, driver `iaStorAC`), Windows' built-in `Get-StorageReliabilityCounter` requires elevation and may not expose all vendor SMART attributes. Use **CrystalDiskInfo** (`C:\Program Files\CrystalDiskInfo\DiskInfo64.exe`) for full NVMe SMART telemetry.

---

## 📊 Verified Health Baseline (`2026-12-15`)

Source export: [`reports/CrystalDiskInfo_20261215040320.txt`](reports/CrystalDiskInfo_20261215040320.txt) (CrystalDiskInfo `9.9.3`, captured `2026-12-15 04:03:24`).

### Summary Table

| Disk | Model | Firmware | Volumes | Health | Available Spare | Media Errors | Temp | Power-On Hours | Host Writes |
|---|---|---|---|---|---|---|---|---|---|
| **Disk 0** | `CT1000P3SSD8` (Crucial P3 1 TB) | `P9CR30A` | `C:`, `D:` | **Good (90%)** | `100%` (Thresh `5%`) | `0` | `36 °C` | `5,091 h` | `28,254 GB` |
| **Disk 1** | `WDC PC SN720 SDAPNTW-512G-1014` (512 GB) | `10121000` | `E:` | **Good (97%)** | `100%` (Thresh `10%`) | `0` | `39 °C` | `495 h` | `10,356 GB` |

### 6-Month Wear Progression (`2026-06-23` → `2026-12-15`)

| Metric | Crucial P3 (`CT1000P3SSD8`) | WD PC SN720 (`512 GB`) |
|---|---|---|
| **Remaining Health** | `93%` → **`90%`** | `97%` → **`97%`** |
| **Power-On Hours** | `3,633 h` → **`5,091 h`** (`+1,458 h`) | `462 h` → **`495 h`** (`+33 h`) |
| **Power-On Count** | `3,030` → **`3,808`** | `3,483` → **`4,254`** |
| **Host Writes** | `21,032 GB` → **`28,254 GB`** (`+7,222 GB`) | `8,958 GB` → **`10,356 GB`** (`+1,398 GB`) |
| **Host Reads** | `30,664 GB` → **`37,138 GB`** (`+6,474 GB`) | `9,231 GB` → **`12,277 GB`** (`+3,046 GB`) |
| **Unsafe Shutdowns** | `280` | `543` |
| **Critical Warnings / Media Errors** | `0` / `0` | `0` / `0` |

### Volume Capacity Snapshot (`2026-12-15`)

| Volume | Disk | Label | File System | Total Size | Free Space | Windows Health |
|---|---|---|---|---|---|---|
| `C:` | Disk 0 | — | NTFS | `485.28 GB` | `172.54 GB` | `Healthy` / `OK` |
| `D:` | Disk 0 | `New Volume` | NTFS | `443.12 GB` | `98.93 GB` | `Healthy` / `OK` |
| `E:` | Disk 1 | `New Volume` | NTFS | `476.20 GB` | `177.31 GB` | `Healthy` / `OK` |

---

## 🔍 Diagnostic Observations

1. **Both SSDs are physically healthy:** Zero `Critical Warning` flags, zero `Media and Data Integrity Errors`, and `100%` `Available Spare` on both drives.
2. **Crucial `Error Information Log Entries` (`10,619` / `0x297B`):** On NVMe drives behind Intel RST (`iaStorAC`), this counter frequently logs benign unsupported admin/SMART queries rather than flash defects. With `Media and Data Integrity Errors = 0` and `Critical Warning = 0`, it does not indicate drive failure.
3. **System Event Log (`iaStorAC` Event ID `129`):**
   - Zero `disk`, `stornvme`, or `Ntfs` errors/warnings.
   - Five `iaStorAC` Event ID `129` warnings (`Reset to device, \Device\RaidPort0, was issued.`) between `2026-07-27` and `2026-11-25` (none since `2026-11-25`).
   - Combined with the high power-cycle count on the secondary WD SN720 (`4,254` cycles in `495` power-on hours), this points to aggressive PCIe power-saving / sleep-wake transitions rather than failing NAND.
