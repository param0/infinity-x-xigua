<div align="center">

<img src="assets/infinity-x-logo.png" width="96" height="96" alt="Project Infinity X Logo"/>

# Project Infinity X 17 · OnePlus Ace 2 Pro

**Неофициальная сборка Project Infinity X v4.3 (Android 17) для OnePlus Ace 2 Pro (`PJA110` / `xigua`).**

Скрипт воспроизводимой сборки, патчи, ядро с BakaSU и SUSFS и готовые OTA-релизы.

![Infinity X](https://img.shields.io/badge/Infinity%20X-v4.3-0EA5E9?style=flat-square)
![Android](https://img.shields.io/badge/Android-17%20(SDK%2037)-283852?style=flat-square)
![Security Patch](https://img.shields.io/badge/Security%20Patch-2026--12--01-191D24?style=flat-square)
![Device](https://img.shields.io/badge/Device-OnePlus%20Ace%202%20Pro%20(xigua)-283852?style=flat-square)
![Root](https://img.shields.io/badge/Root-BakaSU%20+%20SUSFS-191D24?style=flat-square)
![Variant](https://img.shields.io/badge/Variant-GAPPS%20%C2%B7%20UNOFFICIAL-191D24?style=flat-square)

**Русский** · [English](README.en.md)

[Скачать релиз](../../releases/latest) · [Установка](#установка) · [Root и SUSFS](#root-и-susfs) · [Что изменено](#что-изменено) · [Сборка](#сборка-из-исходников)

</div>

---

> [!WARNING]
> Сборка **неофициальная**, команда Project Infinity X её не поддерживает. **На телефоне она ещё не проверялась**: подтверждено только то, что она собирается и что BakaSU и SUSFS есть в ядре. Сделайте резервную копию; ответственность за прошивку лежит на вас.

> [!CAUTION]
> **Сначала проверьте защиту от отката (ARB).** Вместе с системой OTA записывает низкоуровневую прошивку — `xbl`, `abl`, `tz`, модем и другие разделы — из **ColorOS 16.0.5.702 (CN)**. По метаданным подписи её индекс ARB — **0**.
>
> На некоторых телефонах OnePlus новые версии ColorOS повышают этот индекс необратимо, пережигая перемычки в процессоре. Если на вашем телефоне индекс уже **1 или больше**, установка этой сборки может **навсегда превратить его в кирпич**. Подтверждённого списка версий ColorOS именно для PJA110 у меня нет. **Не знаете свой индекс — не прошивайте.**

### Сводка актуального релиза

| Параметр | Значение |
| :--- | :--- |
| **Версия** | `Project_Infinity-X-4.3-xigua-26.12.2026` |
| **Android** | 17 (`CP2A.260605.016`), SDK 37 |
| **Патч безопасности** | `2026-12-01` |
| **Вариант** | `GAPPS` · `UNOFFICIAL` · `userdebug` |
| **Ядро** | `%s` |
| **Root** | BakaSU v1.0.0 (35341) + SUSFS v2.4.0 |
| **Прошивка в OTA** | ColorOS 16.0.5.702 (CN), ARB 0 |
| **Деревья устройства** | `crdroidandroid` (ветка `17.0`) |
| **Мейнтейнер** | `sasha_paramonov` |

---

## Установка

Понадобятся:

- разблокированный загрузчик и `adb` с `fastboot` на ПК;
- индекс ARB 0 (см. предупреждение выше);
- recovery с поддержкой `adb sideload` — подойдёт `recovery.img` из этого же релиза.

При переходе с ColorOS или другой прошивки нужен вайп: в recovery выберите **Factory reset → Format data**. Это сотрёт всё, включая внутреннюю память.

Recovery ставится так:

```bash
adb reboot bootloader
fastboot flash recovery recovery.img
fastboot reboot recovery
```

Пакет разрезан на части: GitHub ограничивает размер файла 2 ГиБ. Скачайте **все** части и `SHA256SUMS` из [релиза](../../releases/latest) в одну папку.

**Быстро (Linux / macOS):**

```bash
bash flash-ota.sh
```

**Вручную (Linux / macOS):**

```bash
cat Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip.part-* \
  > Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip
sha256sum --ignore-missing -c SHA256SUMS
adb reboot sideload-auto-reboot
adb sideload Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip
```

**Windows (PowerShell)**, склейка и сумма:

```powershell
cmd /c copy /b Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip.part-00 ^
  + Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip.part-01 ^
  Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip
Get-FileHash Project_Infinity-X-4.3-xigua-26.12.2026-GAPPS-UNOFFICIAL.zip -Algorithm SHA256
```

Ожидаемый SHA-256 склеенного архива: `4ba5819cfb5c500ead92cd32ab328e3990d2c11a7de775578e24260d2b624b7a`.

Если телефон вышел в меню recovery, выберите **Apply update → Apply from ADB** и повторите `adb sideload`. Пауза на 47 % в консоли `adb` — это нормально.

Устройство A/B, поэтому предыдущая система остаётся в соседнем слоте. Если телефон ещё заходит в fastboot, вернуться можно командой `fastboot --set-active=other`.

---

## Root и SUSFS

[BakaSU](https://github.com/Baka-SU/BakaSU) (форк KernelSU) встроен прямо в ядро: патчить `init_boot` не нужно, и root не слетает при обновлении на следующую такую же сборку.

- Приложение-менеджер в прошивку не входит. Берите `BakaSU_v1.0.0_35341-arm64-v8a-release.apk` из [релизов BakaSU](https://github.com/Baka-SU/BakaSU/releases): код версии должен совпадать с ядром.
- SUSFS настраивается на отдельной странице менеджера. Автор считает его экспериментальным, и полного скрытия root он не гарантирует.
- В версии ядра есть пометка `-dirty`: исходники изменены патчами.
- Нужна сборка без root — соберите с `BAKASU=0`.

---

## Что изменено

| # | Проблема | Решение |
| :---: | :--- | :--- |
| 1 | Нет продукта `infinity_xigua` | генерируется из `lineage_xigua` |
| 2 | LunarisDolby требует `com.crdroid.apps.resources`, которого нет в PIX | добавлен проект `packages/resources/apps` |
| 3 | Поля «О телефоне» пустые | свойства добавлены в `product.prop` |
| 4 | Часы статусбара не центрируются | вынесены в собственный контейнер |
| 5 | SystemUI может падать в цикле при создании навигационной панели | ограниченный повтор вместо исключения |
| 6 | sepolicy `hardware/oplus` ссылается на типы crDroid, которых нет в PIX | `surfaceflinger_idle_timer_prop` объявлен, правила ненужной здесь службы accessories убраны |
| 7 | Root в ядре | BakaSU v1.0.0, перехват SUSFS inline |
| 8 | Патч SUSFS не ложится на `fs/stat.c` crDroid | слит вручную, проверка `if (error) goto out_path;` сохранена |

Правки 4 и 5 пришли из [сборки для nubia Z60 Ultra](https://github.com/param0/infinity-x-cerro), там же разобраны их причины.

---

## Деревья и ревизии

| Проект | Путь | Ветка | Коммит |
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

## Патчи

| Файл | Что внутри |
| :--- | :--- |
| `0001-device_oneplus_xigua.patch` | продукт `infinity_xigua`, свойства «О телефоне» |
| `0002-device_oneplus_sm8550-common.patch` | подключение `bakasu.config` к ядру |
| `0003-frameworks_base_SystemUI.patch` | часы по центру, навигационная панель |
| `0004-kernel_susfs-v2.4.0.patch` | SUSFS v2.4.0, слитый с ядром crDroid 5.15.227 |
| `0005-hardware_oplus.patch` | типы sepolicy, которых нет в PIX |

Код BakaSU скрипт клонирует сам на теге `v1.0.0`.

---

## Сборка из исходников

```bash
git clone https://github.com/param0/infinity-x-xigua && cd infinity-x-xigua
bash build-infinity-xigua.sh
```

```bash
NO_SYNC=1           bash build-infinity-xigua.sh   # пересборка без синка
BUILD_TARGET=kernel bash build-infinity-xigua.sh   # только ядро
SUSFS=0             bash build-infinity-xigua.sh   # BakaSU без SUSFS
BAKASU=0            bash build-infinity-xigua.sh   # без root
WITH_GAPPS=false    bash build-infinity-xigua.sh   # без GApps
```

Нужны distrobox-контейнер `rom` с пакетами для сборки Android, отдельный диск, смонтированный в `~/romdisk` (другой путь — через `ROM_DISK`), и около 280 ГБ на нём. Компоновка ядра с полным LTO занимает до 30 ГБ памяти вместе с подкачкой.

---

## Лицензии

Скрипты — [Apache-2.0](LICENSE). Патч ядра и SUSFS ([simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu)) — GPL-2.0, как и само ядро. Деревья, блобы и BakaSU принадлежат их авторам; точные ревизии указаны выше.
