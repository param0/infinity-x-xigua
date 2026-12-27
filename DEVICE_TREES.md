# Деревья OnePlus Ace 2 Pro (xigua) для других прошивок

База — crDroid 17.0, поверх неё наши исправления одним коммитом в ветке `17.0-xigua`.

1. Скопируйте [`local_manifests/xigua.xml`](local_manifests/xigua.xml) в `.repo/local_manifests/` и выполните `repo sync`.
2. В `device/oneplus/xigua` сделайте копию `lineage_xigua.mk` под свою прошивку, поменяйте `vendor/lineage/config/...` и `PRODUCT_NAME`, добавьте файл в `AndroidProducts.mk`. Готовый пример — `infinity_xigua.mk`.
3. `lunch <прошивка>_xigua-userdebug` и сборка.

| Репозиторий | Что исправлено |
|---|---|
| [device xigua](https://github.com/param0/android_device_oneplus_xigua) | вырез камеры, отступ часов, рычажок слева, без ухода на 60 Гц, отпечаток с погашенного экрана включён |
| [device sm8550-common](https://github.com/param0/android_device_oneplus_sm8550-common) | в сборку ядра добавлен `bakasu.config` |
| [kernel sm8550](https://github.com/param0/android_kernel_oneplus_sm8550) | SUSFS v2.4.0 и хуки BakaSU |
| [kernel modules](https://github.com/param0/android_kernel_oneplus_sm8550-modules) | второй канал Iris не гасит подсветку отпечатка |
| [hardware/oplus](https://github.com/param0/android_hardware_oplus) | настройки рычажка в «Настройки → Звук», sepolicy |
| [display HAL](https://github.com/param0/android_hardware_qcom_display) | второй канал Iris не выдаётся за экран |

Полный конфиг ядра: [`kernel/xigua-5.15.config`](kernel/xigua-5.15.config).

**Важно**
- `hardware/oplus` подготовлен для прошивок **без** `device/crdroid/sepolicy`. Для crDroid берите оригинал: иначе тип `surfaceflinger_idle_timer_prop` объявится дважды.
- Без root: уберите `vendor/bakasu.config` из `BoardConfigCommon.mk`, а ядро возьмите у crDroid.
- Правки самой Infinity X (SystemUI, Settings, Launcher3) лежат отдельно в [`patches/device-fixes.py`](patches/device-fixes.py).
- Этими деревьями собрана Infinity X. Через этот манифест другие прошивки ещё никто не собирал.
- Разблокировка отпечатком с погашенного экрана включена по умолчанию (`config_screen_off_udfps_default_on` в оверлее xigua).
