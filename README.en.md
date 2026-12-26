<div align="center">

<img src="assets/infinity-x-logo.png" width="96" height="96" alt="Project Infinity X Logo"/>

# Project Infinity X 17 · OnePlus Ace 2 Pro

**Unofficial Project Infinity X v4.3 (Android 17) build for the OnePlus Ace 2 Pro (`PJA110` / `xigua`).**

Reproducible build script, patches, a kernel with BakaSU and SUSFS, and full OTA releases.

![Infinity X](https://img.shields.io/badge/Infinity%20X-v4.3-0EA5E9?style=flat-square)
![Android](https://img.shields.io/badge/Android-17%20(SDK%2037)-283852?style=flat-square)
![Security Patch](https://img.shields.io/badge/Security%20Patch-2026--12--01-191D24?style=flat-square)
![Device](https://img.shields.io/badge/Device-OnePlus%20Ace%202%20Pro%20(xigua)-283852?style=flat-square)
![Root](https://img.shields.io/badge/Root-BakaSU%20+%20SUSFS-191D24?style=flat-square)
![Variant](https://img.shields.io/badge/Variant-GAPPS%20%C2%B7%20UNOFFICIAL-191D24?style=flat-square)

[Русский](README.md) · **English**

[Download Release](../../releases/latest) · [Installation](#installation) · [Root and SUSFS](#root-and-susfs) · [What Was Changed](#what-was-changed) · [Building](#building-from-source)

</div>

---

> [!WARNING]
> This build is **unofficial** and not supported by the Project Infinity X team. **It has not been tested on a phone yet**: all that is confirmed is that it builds and that BakaSU and SUSFS are present in the kernel. Back up your data; whoever flashes it owns the consequences.

> [!CAUTION]
> **Check anti-rollback (ARB) first.** Along with the system, the OTA writes low-level firmware — `xbl`, `abl`, `tz`, modem and other partitions — taken from **ColorOS 16.0.5.702 (CN)**. According to its signature metadata, its ARB index is **0**.
>
> On some OnePlus phones, newer ColorOS versions raise this index irreversibly by blowing fuses in the SoC. If your phone is already at **1 or higher**, installing this build may **permanently brick it**. I have no confirmed list of affected ColorOS versions for the PJA110. **If you do not know your index, do not flash.**

### Current Release Summary

| Field | Value |
| :--- | :--- |
| **Version** | `Project_Infinity-X-4.3-xigua-26.12.2026` |
| **Android** | 17 (`CP2A.260605.016`), SDK 37 |
| **Security Patch** | `2026-12-01` |
| **Variant** | `GAPPS` · `UNOFFICIAL` · `userdebug` |
| **Kernel** | `%s` |
| **Root** | BakaSU v1.0.0 (35341) + SUSFS v2.4.0 |
| **Firmware in the OTA** | ColorOS 16.0.5.702 (CN), ARB 0 |
| **Device Trees** | `crdroidandroid` (branch `17.0`) |
| **Maintainer** | `sasha_paramonov` |

---

## Installation

You will need:

- an unlocked bootloader, plus `adb` and `fastboot` on a PC;
- ARB index 0 (see the warning above);
- a recovery that supports `adb sideload` — `recovery.img` from this release will do.

Coming from ColorOS or another ROM requires a wipe: in recovery choose **Factory reset → Format data**. This erases everything, internal storage included.

To install the recovery:

```bash
adb reboot bootloader
fastboot flash recovery recovery.img
fastboot reboot recovery
```

The package is split because GitHub limits files to 2 GiB. Download **all** parts and `SHA256SUMS` from the [release](../../releases/latest) into one folder.

**Quick (Linux / macOS):**

```bash
bash flash-ota.sh
```

**Manual (Linux / macOS):**

```bash
cat Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip.part-* \
  > Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip
sha256sum --ignore-missing -c SHA256SUMS
adb reboot sideload-auto-reboot
adb sideload Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip
```

**Windows (PowerShell)**, rejoin and checksum:

```powershell
cmd /c copy /b Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip.part-00 ^
  + Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip.part-01 ^
  Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip
Get-FileHash Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip -Algorithm SHA256
```

Expected SHA-256 of the rejoined archive: `4ba5819cfb5c500ead92cd32ab328e3990d2c11a7de775578e24260d2b624b7a`.

If the phone lands in the recovery menu, choose **Apply update → Apply from ADB** and repeat `adb sideload`. A pause at 47% in the `adb` console is normal.

This is an A/B device, so the previous system stays in the other slot. If the phone still reaches fastboot, you can go back with `fastboot --set-active=other`.

---

## Root and SUSFS

[BakaSU](https://github.com/Baka-SU/BakaSU) (a KernelSU fork) is built into the kernel: there is no need to patch `init_boot`, and root survives updating to the next build of this kind.

- The manager app is not included. Get `BakaSU_v1.0.0_35341-arm64-v8a-release.apk` from the [BakaSU releases](https://github.com/Baka-SU/BakaSU/releases): its version code must match the kernel.
- SUSFS is configured on its own page in the manager. Its author calls it experimental, and it does not guarantee that root stays hidden.
- The kernel version carries a `-dirty` mark because the sources are patched.
- For a build without root, use `BAKASU=0`.

---

## What Was Changed

| # | Problem | Fix |
| :---: | :--- | :--- |
| 1 | No `infinity_xigua` product | generated from `lineage_xigua` |
| 2 | LunarisDolby needs `com.crdroid.apps.resources`, missing from PIX | added the `packages/resources/apps` project |
| 3 | Empty “About phone” fields | properties added to `product.prop` |
| 4 | Status bar clock is not centred | moved to its own container |
| 5 | SystemUI can crash in a loop creating the navigation bar | bounded retry instead of an exception |
| 6 | `hardware/oplus` sepolicy refers to crDroid types missing from PIX | `surfaceflinger_idle_timer_prop` declared, rules of the unused accessories service removed |
| 7 | Root in the kernel | BakaSU v1.0.0 with the SUSFS inline hook |
| 8 | The SUSFS patch does not apply to crDroid's `fs/stat.c` | merged by hand, keeping the `if (error) goto out_path;` check |

Fixes 4 and 5 come from the [nubia Z60 Ultra build](https://github.com/param0/infinity-x-cerro/blob/main/README.en.md), which explains their causes.

---

## Trees and Revisions

| Project | Path | Branch | Commit |
| :--- | :--- | :---: | :---: |
| [`manifest`](https://github.com/ProjectInfinity-X/manifest) | `.repo/manifests` | `17` | [`c42471d`](https://github.com/ProjectInfinity-X/manifest/commit/c42471d) |
| [`android_device_oneplus_xigua`](https://github.com/crdroidandroid/android_device_oneplus_xigua) | `device/oneplus/xigua` | `17.0` | [`ec98cfb`](https://github.com/crdroidandroid/android_device_oneplus_xigua/commit/ec98cfb) |
| [`android_device_oneplus_sm8550-common`](https://github.com/crdroidandroid/android_device_oneplus_sm8550-common) | `device/oneplus/sm8550-common` | `17.0` | [`5d7894d`](https://github.com/crdroidandroid/android_device_oneplus_sm8550-common/commit/5d7894d) |
| [`android_hardware_oplus`](https://github.com/crdroidandroid/android_hardware_oplus) | `hardware/oplus` | `17.0` | [`0ef79cf`](https://github.com/crdroidandroid/android_hardware_oplus/commit/0ef79cf) |
| [`android_kernel_oneplus_sm8550`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8550) | `kernel/oneplus/sm8550` | `17.0` | [`f16ccb9`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8550/commit/f16ccb9) |
| [`android_kernel_oneplus_sm8550-devicetrees`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8550-devicetrees) | `kernel/oneplus/sm8550-devicetrees` | `17.0` | [`3ff1891`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8550-devicetrees/commit/3ff1891) |
| [`android_kernel_oneplus_sm8550-modules`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8550-modules) | `kernel/oneplus/sm8550-modules` | `17.0` | [`619aa2a`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8550-modules/commit/619aa2a) |
| [`proprietary_vendor_oneplus_xigua`](https://gitlab.com/crdroidandroid/proprietary_vendor_oneplus_xigua) | `vendor/oneplus/xigua` | `17.0` | [`94c9174`](https://gitlab.com/crdroidandroid/proprietary_vendor_oneplus_xigua/-/commit/94c9174) |
| [`proprietary_vendor_oneplus_ir`](https://gitlab.com/crdroidandroid/proprietary_vendor_oneplus_ir) | `vendor/oneplus/ir` | `17.0` | [`c398de3`](https://gitlab.com/crdroidandroid/proprietary_vendor_oneplus_ir/-/commit/c398de3) |
| [`proprietary_vendor_oneplus_dolby`](https://gitlab.com/crdroidandroid/proprietary_vendor_oneplus_dolby) | `vendor/oneplus/dolby` | `17.0` | [`7571c2f`](https://gitlab.com/crdroidandroid/proprietary_vendor_oneplus_dolby/-/commit/7571c2f) |
| [`android_packages_apps_LunarisDolby`](https://github.com/crdroidandroid/android_packages_apps_LunarisDolby) | `packages/apps/LunarisDolby` | `17.0` | [`38c9e07`](https://github.com/crdroidandroid/android_packages_apps_LunarisDolby/commit/38c9e07) |
| [`android_packages_resources_apps`](https://github.com/crdroidandroid/android_packages_resources_apps) | `packages/resources/apps` | `17.0` | [`15d852a`](https://github.com/crdroidandroid/android_packages_resources_apps/commit/15d852a) |
| [`proprietary_vendor_oneplus_sm8550-common`](https://github.com/TheMuppets/proprietary_vendor_oneplus_sm8550-common) | `vendor/oneplus/sm8550-common` | `lineage-24.0` | [`1451247`](https://github.com/TheMuppets/proprietary_vendor_oneplus_sm8550-common/commit/1451247) |
| [`android_hardware_pixelworks_interfaces`](https://github.com/LineageOS/android_hardware_pixelworks_interfaces) | `hardware/pixelworks/interfaces` | `lineage-24.0` | [`80fa86e`](https://github.com/LineageOS/android_hardware_pixelworks_interfaces/commit/80fa86e) |

---

## Patches

| File | Contents |
| :--- | :--- |
| `0001-device_oneplus_xigua.patch` | `infinity_xigua` product, “About phone” properties |
| `0002-device_oneplus_sm8550-common.patch` | adds `bakasu.config` to the kernel config |
| `0003-frameworks_base_SystemUI.patch` | centred clock, navigation bar |
| `0004-kernel_susfs-v2.4.0.patch` | SUSFS v2.4.0 merged with the crDroid 5.15.227 kernel |
| `0005-hardware_oplus.patch` | sepolicy types missing from PIX |

The script clones BakaSU itself at tag `v1.0.0`.

---

## Building from Source

```bash
git clone https://github.com/param0/infinity-x-xigua && cd infinity-x-xigua
bash build-infinity-xigua.sh
```

```bash
NO_SYNC=1           bash build-infinity-xigua.sh   # rebuild without syncing
BUILD_TARGET=kernel bash build-infinity-xigua.sh   # kernel only
SUSFS=0             bash build-infinity-xigua.sh   # BakaSU without SUSFS
BAKASU=0            bash build-infinity-xigua.sh   # no root
WITH_GAPPS=false    bash build-infinity-xigua.sh   # no GApps
```

You need a distrobox container named `rom` with the Android build packages, a separate disk mounted at `~/romdisk` (change it with `ROM_DISK`) and about 280 GB free on it. Linking the kernel with full LTO takes up to 30 GB of RAM and swap.

---

## Licences

The scripts are [Apache-2.0](LICENSE). The kernel patch and SUSFS ([simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu)) are GPL-2.0, like the kernel itself. Trees, blobs and BakaSU belong to their authors; exact revisions are listed above.
