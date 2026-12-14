<#
.SYNOPSIS
    Runs a comprehensive Windows 11 NVMe/SSD health check and diagnostic audit.

.DESCRIPTION
    Inspects physical disks, partition/volume health, free space, storage controller
    status, Windows Storage Reliability Counters (when elevated & supported by the
    storage driver), System event logs for disk/NVMe/Intel RST/NTFS warnings, and
    CrystalDiskInfo saved/live telemetry. Optionally runs non-destructive online
    chkdsk /scan when -RunChkdsk is specified in an elevated PowerShell session.

.PARAMETER RunChkdsk
    Runs non-destructive `chkdsk <Drive>: /scan` on all fixed NTFS volumes with drive
    letters (requires Administrator privileges).

.PARAMETER LaunchCrystalDiskInfo
    If CrystalDiskInfo is installed and the script is running elevated, exports a fresh
    text report via `DiskInfo64.exe /CopyExit` (if supported) or opens the GUI.

.EXAMPLE
    .\Check-SSDHealth.ps1

.EXAMPLE
    .\Check-SSDHealth.ps1 -RunChkdsk
#>

[CmdletBinding()]
param(
    [switch]$RunChkdsk,
    [switch]$LaunchCrystalDiskInfo
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

function Write-Section {
    param([string]$Title)
    Write-Host ""
    Write-Host ("=" * 68) -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host ("=" * 68) -ForegroundColor Cyan
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)

Write-Host "SSD Health Check - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor White
Write-Host "Elevated Session: $isAdmin" -ForegroundColor $(if ($isAdmin) { 'Green' } else { 'Yellow' })

Write-Section "1. Physical Disks & Storage Controllers"
Get-CimInstance -ClassName Win32_SCSIController |
    Select-Object Name, Status, DriverName |
    Format-Table -AutoSize

Get-PhysicalDisk |
    Sort-Object DeviceId |
    Select-Object DeviceId, FriendlyName, MediaType, BusType, HealthStatus, OperationalStatus, FirmwareVersion, @{
        Name       = 'SizeGB'
        Expression = { [math]::Round($_.Size / 1GB, 2) }
    } |
    Format-Table -AutoSize

Write-Section "2. Partitions & Fixed Volume Health"
$partMap = @{}
Get-Partition | Where-Object { $_.DriveLetter } | ForEach-Object {
    $partMap["$($_.DriveLetter)"] = $_.DiskNumber
}

Get-Volume |
    Where-Object { $_.DriveType -eq 'Fixed' -and $_.DriveLetter } |
    Sort-Object DriveLetter |
    Select-Object @{
        Name       = 'Disk'
        Expression = { $partMap["$($_.DriveLetter)"] }
    }, DriveLetter, FileSystemLabel, FileSystem, HealthStatus, OperationalStatus, @{
        Name       = 'SizeGB'
        Expression = { [math]::Round($_.Size / 1GB, 2) }
    }, @{
        Name       = 'FreeGB'
        Expression = { [math]::Round($_.SizeRemaining / 1GB, 2) }
    }, @{
        Name       = 'FreePct'
        Expression = {
            if ($_.Size -gt 0) { [math]::Round(($_.SizeRemaining / $_.Size) * 100, 1) } else { 0 }
        }
    } |
    Format-Table -AutoSize

Write-Section "3. Windows Storage Reliability Counters (SMART via CIM)"
if (-not $isAdmin) {
    Write-Warning "Skipping Get-StorageReliabilityCounter: Administrator privileges are required."
} else {
    foreach ($disk in (Get-PhysicalDisk | Sort-Object DeviceId)) {
        Write-Host "--- Disk $($disk.DeviceId): $($disk.FriendlyName) ($($disk.BusType)) ---" -ForegroundColor Yellow
        try {
            $counters = $disk | Get-StorageReliabilityCounter -ErrorAction Stop
            $counters | Select-Object Temperature, TemperatureMax, Wear, ReadErrorsTotal, WriteErrorsTotal, PowerOnHours, StartStopCycleCount, FlushLatencyMax, ReadLatencyMax, WriteLatencyMax |
                Format-List
        } catch {
            Write-Warning "Could not read StorageReliabilityCounter for $($disk.FriendlyName): $($_.Exception.Message)"
        }
    }
}

Write-Section "4. Recent Storage Event Log Warnings & Errors (System Log)"
$providers = @('disk', 'stornvme', 'iaStor*', 'Ntfs', 'Microsoft-Windows-Ntfs', 'Microsoft-Windows-WHEA-Logger')
$events = Get-WinEvent -FilterHashtable @{
    LogName      = 'System'
    ProviderName = $providers
    Level        = 1, 2, 3
} -MaxEvents 25 -ErrorAction SilentlyContinue

if ($null -eq $events -or @($events).Count -eq 0) {
    Write-Host "[OK] No Critical, Error, or Warning storage events found." -ForegroundColor Green
} else {
    $events |
        Group-Object ProviderName, Id, LevelDisplayName |
        Select-Object Count, Name |
        Format-Table -AutoSize
    $events |
        Select-Object -First 10 TimeCreated, ProviderName, Id, LevelDisplayName, Message |
        Format-Table -Wrap
}

Write-Section "5. CrystalDiskInfo Status"
$cdiExe = "C:\Program Files\CrystalDiskInfo\DiskInfo64.exe"
if (Test-Path $cdiExe) {
    Write-Host "Installed: $cdiExe" -ForegroundColor Green
    $smartInis = Get-ChildItem "C:\Program Files\CrystalDiskInfo\Smart" -Filter "Smart.ini" -Recurse -ErrorAction SilentlyContinue
    foreach ($ini in $smartInis) {
        $driveFolder = Split-Path $ini.DirectoryName -Leaf
        $lines = Get-Content $ini.FullName -ErrorAction SilentlyContinue |
            Where-Object { $_ -match '^(Date|HealthStatus|Temperature|PowerOnHours|PowerOnCount|Life|HostWrites|HostReads)=' } |
            Select-Object -Last 8
        Write-Host "Last CDI Smart.ini snapshot ($driveFolder):" -ForegroundColor DarkCyan
        $lines | ForEach-Object { Write-Host "  $_" }
    }
    if ($LaunchCrystalDiskInfo) {
        if ($isAdmin) {
            Write-Host "Launching CrystalDiskInfo..." -ForegroundColor Yellow
            Start-Process -FilePath $cdiExe
        } else {
            Write-Warning "CrystalDiskInfo requires UAC elevation to read live SMART counters."
        }
    }
} else {
    Write-Host "CrystalDiskInfo not found at $cdiExe" -ForegroundColor Yellow
}

if ($RunChkdsk) {
    Write-Section "6. Online Filesystem Scan (chkdsk /scan)"
    if (-not $isAdmin) {
        Write-Warning "Skipping chkdsk /scan: Administrator privileges are required."
    } else {
        $fixedLetters = Get-Volume |
            Where-Object { $_.DriveType -eq 'Fixed' -and $_.DriveLetter -and $_.FileSystem -eq 'NTFS' } |
            Sort-Object DriveLetter |
            Select-Object -ExpandProperty DriveLetter

        foreach ($letter in $fixedLetters) {
            Write-Host "--- Scanning ${letter}: ---" -ForegroundColor Yellow
            & chkdsk.exe "${letter}:" /scan
        }
    }
}

Write-Host ""
Write-Host "SSD health check complete." -ForegroundColor Green
