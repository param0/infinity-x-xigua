#!/bin/bash
# Project Infinity X 17 (Android 17) для OnePlus Ace 2 Pro (PJA110 / xigua)
#
# Запуск с хоста:  bash ~/build-infinity-xigua.sh
# Скрипт сам зайдёт в distrobox-контейнер "rom" и продолжит уже внутри него.
# Структура — как у ~/build-infinity-cerro.sh.
#
# ВСЁ лежит на втором диске (Kingston 960 ГБ, метка romdisk, ~/romdisk):
# исходники, out/ и ccache. Дерево nubia (~/infinity) НЕ меняется и не
# удаляется: из него один раз копируется .repo, чтобы не качать PIX заново.
#
# Что и откуда берётся:
#   * PIX: манифест ProjectInfinity-X/manifest ветка 17, база lineage-24.0.
#     Вся платформа sm8550/kalama (hardware/qcom-caf/sm8550 и т.д.) в нём есть.
#   * Деревья устройства и ядро: crdroidandroid, ветка 17.0 — единственное
#     живое дерево xigua под Android 17.
#   * Блобы: xigua, ir и dolby — GitLab crdroidandroid; общие sm8550 —
#     TheMuppets lineage-24.0 (так прописано в crdroid.dependencies).
#
# Полезные переопределения:
#   NO_SYNC=1    bash ~/build-infinity-xigua.sh   # пропустить синк, сразу собирать
#   SYNC_ONLY=1  bash ~/build-infinity-xigua.sh   # только исходники и правки
#   WIPE_OUT=1   ...                              # снести out/ целиком
#   INSTALLCLEAN=1 ...                            # почистить только staging-образы
#   SYNC_THREADS=1 ...                            # если плохой канал
#   BUILD_THREADS=8 ...                           # если мало памяти
#   WITH_GAPPS=false ...                          # собрать без GApps
#   VARIANT=user ...                              # по умолчанию userdebug
#   SEED=0 ...                                    # не копировать .repo из ~/infinity
#   BAKASU=0 ...                                  # ядро без root (BakaSU)
#   SUSFS=0 ...                                   # BakaSU без SUSFS (скрытия root)
#   BUILD_TARGET=kernel ...                       # собрать только ядро (быстрая проверка)

ROM_DISK="${ROM_DISK:-$HOME/romdisk}"

if [ -z "$CONTAINER_ID" ]; then
    if ! mountpoint -q "$ROM_DISK"; then
        echo "== Монтирую второй диск в $ROM_DISK =="
        mkdir -p "$ROM_DISK"
        sudo mount "$ROM_DISK" || {
            echo "!! Диск с меткой romdisk не смонтирован. Проверь, что он подключён:"
            echo "   lsblk -o NAME,SIZE,LABEL,SERIAL"
            exit 1
        }
    fi
    SELF="$(readlink -f "$0")"
    # пробный вызов: без терминала polkit может отказать, это не повод падать
    if [ "${KEEP_AWAKE:-1}" = "1" ] && \
       systemd-inhibit --what=idle:sleep:handle-lid-switch --mode=block true 2>/dev/null; then
        echo "== Сон и автоблокировка заблокированы на время сборки =="
        exec systemd-inhibit \
            --what=idle:sleep:handle-lid-switch \
            --who="Infinity X build" \
            --why="Идёт сборка Project Infinity X для xigua" \
            --mode=block \
            distrobox enter rom -- bash "$SELF" "$@"
    fi
    exec distrobox enter rom -- bash "$SELF" "$@"
fi

set -e

# ==========================================
WORK_DIR="${WORK_DIR:-$ROM_DISK/infinity-xigua}"
SEED_DIR="${SEED_DIR:-$HOME/infinity}"   # дерево nubia, только чтение
SEED="${SEED:-1}"

MANIFEST_URL="https://github.com/ProjectInfinity-X/manifest"
MANIFEST_BRANCH="17"
MANIFEST_GROUPS="default,-mips,-darwin,-notdefault"

DEVICE="xigua"                       # OnePlus Ace 2 Pro, PJA110
PRODUCT="infinity_$DEVICE"
VARIANT="${VARIANT:-userdebug}"
TREE_BRANCH="17.0"                   # Android 17 у crDroid

MAINTAINER="sasha_paramonov"
WITH_GAPPS="${WITH_GAPPS:-true}"

# Root в ядре: BakaSU (форк KernelSU), https://github.com/Baka-SU/BakaSU
# Тег, а не main: код версии ядра (35341) совпадает с менеджером
# BakaSU_v1.0.0_35341-arm64-v8a-release.apk. Обновлять вместе с приложением.
BAKASU="${BAKASU:-1}"
BAKASU_REF="${BAKASU_REF:-v1.0.0}"
BUILD_TARGET="${BUILD_TARGET:-bacon}"
# SUSFS v2.4.0: патчи ядра для скрытия root, работают только вместе с BakaSU.
# Патч уже слит с этим деревом ядра, откуда он — написано в его заголовке.
SUSFS="${SUSFS:-1}"
[ "$BAKASU" = "1" ] || SUSFS=0
SUSFS_PATCH="${SUSFS_PATCH:-$HOME/infinity-xigua-patches/susfs-v2.4.0-sm8550-5.15.patch}"

# About phone в интерфейсе PIX
MARKETNAME="OnePlus Ace 2 Pro"
SOC="Snapdragon 8 Gen 2"
CAMERA="50MP + 8MP + 2MP"

SYNC_THREADS="${SYNC_THREADS:-3}"
BUILD_THREADS="${BUILD_THREADS:-16}"
SYNC_RETRIES="${SYNC_RETRIES:-8}"

NO_SYNC="${NO_SYNC:-0}"
SYNC_ONLY="${SYNC_ONLY:-0}"
WIPE_OUT="${WIPE_OUT:-auto}"
INSTALLCLEAN="${INSTALLCLEAN:-auto}"
USE_CCACHE_BUILD="true"
CCACHE_SIZE="${CCACHE_SIZE:-100G}"
export CCACHE_DIR="${CCACHE_DIR:-$ROM_DISK/ccache}"

# 31 ГБ RAM на 16 потоков — впритык, ограничиваем тяжёлые по памяти шаги
HIGHMEM_JOBS="${HIGHMEM_JOBS:-4}"

# Порог свободного места — та же логика, что в скрипте cerro
if [ "$NO_SYNC" = "1" ] || { [ -d "$WORK_DIR/.repo" ] && [ -d "$WORK_DIR/out" ] && [ "$WIPE_OUT" != "1" ]; }; then
    NEED_FREE_GB="${NEED_FREE_GB:-60}"
elif [ -d "$WORK_DIR/.repo" ]; then
    NEED_FREE_GB="${NEED_FREE_GB:-170}"
else
    NEED_FREE_GB="${NEED_FREE_GB:-280}"
fi
# ==========================================

export PATH="$HOME/.local/bin:$PATH"
LOG_DIR="$WORK_DIR/logs"
DT="device/oneplus/$DEVICE"
CDT="device/oneplus/sm8550-common"

echo "=============================================="
echo " Project Infinity X $MANIFEST_BRANCH (Android 17) -> $DEVICE"
echo " продукт: $PRODUCT-$VARIANT   деревья: crDroid $TREE_BRANCH"
echo " каталог: $WORK_DIR"
echo " sync: -j$SYNC_THREADS   build: -j$BUILD_THREADS"
echo "=============================================="

command -v repo >/dev/null || { echo "!! repo не найден в PATH ($PATH)"; exit 1; }

# Если диск не смонтирован, ~/romdisk — просто папка на системном диске, и
# сборка забила бы его. Поэтому требуем, чтобы это была другая ФС.
if [ "$(stat -c %d "$ROM_DISK")" = "$(stat -c %d "$HOME")" ]; then
    echo "!! $ROM_DISK лежит на системном диске: второй диск не смонтирован."
    echo "   Если контейнер запущен раньше монтирования: distrobox stop rom"
    exit 1
fi

mkdir -p "$WORK_DIR" "$LOG_DIR" "$CCACHE_DIR" && cd "$WORK_DIR"

free_gb=$(df -BG --output=avail . | tail -1 | tr -dc '0-9')
echo "== Свободно: ${free_gb} ГБ (нужно >= ${NEED_FREE_GB}) =="
if [ "$free_gb" -lt "$NEED_FREE_GB" ]; then
    echo "!! Места не хватит. Если уверен — запусти с NEED_FREE_GB=$free_gb."
    exit 1
fi

if [ "$NO_SYNC" != "1" ]; then

# ------------------------------------------------------------------
# Затравка: копия .repo из дерева nubia (~37 ГБ с диска на диск вместо
# скачивания). Источник только читается. Не берём:
#   - деревья и блобы nubia, local_manifests, project.list;
#   - git-индексы: без них repo гарантированно выложит все файлы заново.
# Симлинки внутри .repo относительные, поэтому копия самостоятельна.
# ------------------------------------------------------------------
SEED_STAMP="$WORK_DIR/.repo/.seed_ok"
if [ "$SEED" = "1" ] && [ -d "$SEED_DIR/.repo/project-objects" ] && \
   { [ ! -d "$WORK_DIR/.repo" ] || [ -f "$WORK_DIR/.repo/.seed_partial" ]; }; then
    echo "== Копирую .repo из $SEED_DIR (только чтение) =="
    mkdir -p "$WORK_DIR/.repo"
    touch "$WORK_DIR/.repo/.seed_partial"
    rsync -a --info=stats1 \
        --exclude='/local_manifests' --exclude='/project.list' \
        --exclude='/copy-link-files.json' --exclude='/TRACE_FILE' \
        --exclude='/projects/**/index' \
        --exclude='/projects/**/*.lock' --exclude='/project-objects/**/*.lock' \
        --exclude='*nubia*' --exclude='*Nubia*' \
        --exclude='/projects/hardware/dolby.git' \
        --exclude='/project-objects/hardware_dolby.git' \
        "$SEED_DIR/.repo/" "$WORK_DIR/.repo/"
    rm -f "$WORK_DIR/.repo/.seed_partial"
    touch "$SEED_STAMP"
fi

echo "== repo init -b $MANIFEST_BRANCH =="
repo init --depth=1 --no-repo-verify --git-lfs \
    -u "$MANIFEST_URL" -b "$MANIFEST_BRANCH" -g "$MANIFEST_GROUPS"

# ------------------------------------------------------------------
# Деревья устройства: в манифест PIX они не входят. Список — это
# crdroid.dependencies из xigua и sm8550-common, развёрнутые вручную.
# ------------------------------------------------------------------
mkdir -p .repo/local_manifests
cat > .repo/local_manifests/xigua.xml <<MANIFEST
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <remote name="crd"      fetch="https://github.com/crdroidandroid" />
  <remote name="crdgl"    fetch="https://gitlab.com/crdroidandroid" />
  <remote name="muppets"  fetch="https://github.com/TheMuppets" />

  <project path="$DT"  name="android_device_oneplus_$DEVICE"          remote="crd" revision="$TREE_BRANCH" />
  <project path="$CDT" name="android_device_oneplus_sm8550-common"    remote="crd" revision="$TREE_BRANCH" />
  <project path="hardware/oplus" name="android_hardware_oplus"        remote="crd" revision="$TREE_BRANCH" />
  <project path="hardware/pixelworks/interfaces" name="LineageOS/android_hardware_pixelworks_interfaces" remote="github" revision="lineage-24.0" />

  <project path="kernel/oneplus/sm8550"             name="android_kernel_oneplus_sm8550"             remote="crd" revision="$TREE_BRANCH" />
  <project path="kernel/oneplus/sm8550-devicetrees" name="android_kernel_oneplus_sm8550-devicetrees" remote="crd" revision="$TREE_BRANCH" />
  <project path="kernel/oneplus/sm8550-modules"     name="android_kernel_oneplus_sm8550-modules"     remote="crd" revision="$TREE_BRANCH" />

  <project path="vendor/oneplus/$DEVICE"       name="proprietary_vendor_oneplus_$DEVICE"       remote="crdgl"   revision="$TREE_BRANCH" />
  <project path="vendor/oneplus/ir"            name="proprietary_vendor_oneplus_ir"            remote="crdgl"   revision="$TREE_BRANCH" />
  <project path="vendor/oneplus/dolby"         name="proprietary_vendor_oneplus_dolby"         remote="crdgl"   revision="$TREE_BRANCH" />
  <project path="vendor/oneplus/sm8550-common" name="proprietary_vendor_oneplus_sm8550-common" remote="muppets" revision="lineage-24.0" />

  <!-- Dolby: vendor/oneplus/dolby/config.mk ставит приложение LunarisDolby, а
       оно (и его оверлей) линкуется с com.crdroid.apps.resources — строками
       crDroid, которых в PIX нет. -->
  <project path="packages/apps/LunarisDolby" name="android_packages_apps_LunarisDolby" remote="crd" revision="$TREE_BRANCH" />
  <project path="packages/resources/apps"    name="android_packages_resources_apps"    remote="crd" revision="$TREE_BRANCH" />
</manifest>
MANIFEST

echo "== Сбрасываю локальные правки скрипта перед repo sync =="
for r in "$DT" "$CDT" hardware/oplus frameworks/base kernel/oneplus/sm8550; do
    if [ -e "$WORK_DIR/$r/.git" ]; then
        git -C "$WORK_DIR/$r" checkout -- .
    fi
done

echo "== repo sync -j$SYNC_THREADS (до $SYNC_RETRIES попыток) =="
SYNC_CMD="repo sync -c -j$SYNC_THREADS --no-clone-bundle --no-tags --optimized-fetch --prune --force-sync"
run_sync() {
    # через script(1): repo рисует прогресс только когда видит tty
    if [ -t 1 ] && command -v script >/dev/null; then
        script -q -e -a "$LOG_DIR/sync.log" -c "$SYNC_CMD"
    else
        $SYNC_CMD 2>&1 | tee -a "$LOG_DIR/sync.log"
        return "${PIPESTATUS[0]}"
    fi
}
sync_ok=0
for attempt in $(seq 1 "$SYNC_RETRIES"); do
    echo "---- sync: попытка $attempt/$SYNC_RETRIES ----"
    # именно в if: иначе set -e оборвёт скрипт на первом же сбое
    if run_sync; then sync_ok=1; break; fi
    echo "---- обрыв, пауза 20с перед повтором ----"
    sleep 20
done

if [ "$sync_ok" != "1" ]; then
    echo
    echo "!! repo sync не завершился за $SYNC_RETRIES попыток (лог: $LOG_DIR/sync.log)."
    echo "   Включи VPN и перезапусти — докачает только недостающее."
    exit 1
fi
echo "== repo sync завершён =="

fi # NO_SYNC

[ -d "$WORK_DIR/$DT" ] || { echo "!! нет $DT — деревья не синкнулись"; exit 1; }

# ------------------------------------------------------------------
# Правки дерева под PIX. Идемпотентны: применяются при каждом запуске.
# ------------------------------------------------------------------
echo "== Готовлю дерево под Project Infinity X =="

# 1) продукт infinity_xigua: копия lineage_xigua с подменой vendor-конфига
sed -e 's|vendor/lineage/config/|vendor/infinity/config/|g' \
    -e "s|^PRODUCT_NAME := lineage_$DEVICE$|PRODUCT_NAME := $PRODUCT|" \
    "$DT/lineage_$DEVICE.mk" > "$DT/$PRODUCT.mk"

cat >> "$DT/$PRODUCT.mk" <<PIXFLAGS

# --- флаги Project Infinity X (добавлено build-infinity-xigua.sh)
INFINITY_MAINTAINER := "$MAINTAINER"
WITH_GAPPS := $WITH_GAPPS
PIXFLAGS

grep -q "^PRODUCT_NAME := $PRODUCT$" "$DT/$PRODUCT.mk" || {
    echo "!! в $DT/lineage_$DEVICE.mk не нашлось PRODUCT_NAME := lineage_$DEVICE"
    exit 1; }

# 2) продукт в AndroidProducts.mk + выбор в lunch. lineage_xigua убираем:
#    он ссылается на vendor/lineage, которого в PIX нет.
cat > "$DT/AndroidProducts.mk" <<PRODUCTS
# Переписано build-infinity-xigua.sh
PRODUCT_MAKEFILES := \$(LOCAL_DIR)/$PRODUCT.mk
COMMON_LUNCH_CHOICES := $PRODUCT-$VARIANT
PRODUCTS

# 3) About phone: PIX читает эти свойства из product/etc/build.prop
#    (почему именно product.prop — см. шаг 3 в build-infinity-cerro.sh).
#    У xigua properties/product.prop уже подключён в BoardConfig.mk.
PROP="$DT/properties/product.prop"
grep -q 'TARGET_PRODUCT_PROP += $(DEVICE_PATH)/properties/product.prop' "$DT/BoardConfig.mk" || {
    echo "!! $PROP больше не подключён в BoardConfig.mk"; exit 1; }
touch "$PROP"
sed -i -E '/^# About phone \(PIX\)/d; /^(ro\.product\.marketname|ro\.infinity\.soc|ro\.infinity\.camera)=/d' "$PROP"
[ -z "$(tail -c1 "$PROP")" ] || echo >> "$PROP"
cat >> "$PROP" <<PRODUCTPROP
# About phone (PIX), добавлено build-infinity-xigua.sh
ro.product.marketname=$MARKETNAME
ro.infinity.soc=$SOC
ro.infinity.camera=$CAMERA
PRODUCTPROP

# 4) hardware/oplus/aidl/accessories ссылается на defaults
#    vendor.lineage.accessories-support-ndk-defaults, которых в
#    hardware/lineage у PIX нет. Soong разбирает все Android.bp независимо от
#    продукта, поэтому это жёсткая ошибка, хотя сервис (стилус/чехол) в прошивку
#    xigua не входит. Отключаем модуль, только пока defaults действительно нет.
ACC_BP="hardware/oplus/aidl/accessories/Android.bp"
if [ -f "$ACC_BP" ] && grep -q 'accessories-support-ndk-defaults' "$ACC_BP" && \
   ! grep -rqs --include=Android.bp 'name: "vendor.lineage.accessories-support-ndk-defaults"' hardware/lineage; then
    echo "// Отключено build-infinity-xigua.sh: в PIX нет accessories-support" > "$ACC_BP"
    echo "   hardware/oplus: сервис accessories отключён"
fi

# 5) общие исправления SystemUI из сборки cerro: часы по центру (шаг 9) и
#    панель навигации (шаг 12). Берутся прямо из её скрипта, чтобы не держать
#    две копии. Если PIX поменял эти файлы, правка пропускается, а сборка идёт.
CERRO_SCRIPT="${CERRO_SCRIPT:-$HOME/build-infinity-cerro.sh}"
SUI="packages/SystemUI"
apply_cerro_fix() {   # метка heredoc, описание, затрагиваемые файлы
    local tag="$1" what="$2"; shift 2
    local code
    code="$(sed -n "/<<'$tag'\$/,/^$tag\$/p" "$CERRO_SCRIPT" 2>/dev/null | sed '1d;$d')"
    if [ -z "$code" ]; then echo "   SystemUI: $what — правка не найдена, пропускаю"; return 0; fi
    if ! python3 -c "$code" "$WORK_DIR"; then
        echo "!! SystemUI: $what — код PIX изменился, правка пропущена"
        git -C frameworks/base checkout -- "$@"
    fi
}
apply_cerro_fix CLOCKPY "часы по центру" \
    "$SUI/res/layout/status_bar.xml" \
    "$SUI/src/com/android/systemui/statusbar/phone/PhoneStatusBarView.java"
apply_cerro_fix NAVPY "панель навигации" \
    "$SUI/src/com/android/systemui/navigationbar/NavigationBarControllerImpl.java"

# 6) BakaSU в ядре. То же, что делает kernel/setup.sh из BakaSU, но с
#    фиксированной версией. Клон полный, не --depth=1: Kbuild считает номер
#    версии по числу коммитов, а на неполном клоне лезет в сеть, которой в
#    песочнице сборки нет. С SUSFS перехват встроен в его патч, без SUSFS —
#    штатный Tracepoint Syscall Redirect (ядро GKI 2.0, 5.15).
KSRC="kernel/oneplus/sm8550"
KSU_DIR="$KSRC/KernelSU"
KSU_CFG="$KSRC/arch/arm64/configs/vendor/bakasu.config"
if [ "$BAKASU" = "1" ]; then
    [ -d "$KSU_DIR/.git" ] || git clone https://github.com/Baka-SU/BakaSU "$KSU_DIR"
    git -C "$KSU_DIR" rev-parse -q --verify "$BAKASU_REF^{commit}" >/dev/null || \
        git -C "$KSU_DIR" fetch --tags origin
    if [ "$(git -C "$KSU_DIR" rev-parse HEAD)" != "$(git -C "$KSU_DIR" rev-parse "$BAKASU_REF^{commit}")" ]; then
        git -C "$KSU_DIR" checkout -q "$BAKASU_REF"
    fi
    # SUSFS: ставим, если ещё не стоит. repo sync откатывает отслеживаемые
    # файлы, но оставляет новые (fs/susfs.c и заголовки) — их убираем сами.
    if [ "$SUSFS" = "1" ] && ! grep -q CONFIG_KSU_SUSFS "$KSRC/fs/stat.c"; then
        [ -f "$SUSFS_PATCH" ] || { echo "!! нет патча $SUSFS_PATCH"; exit 1; }
        rm -f "$KSRC/fs/susfs.c" "$KSRC/include/linux/susfs.h" "$KSRC/include/linux/susfs_def.h"
        git -C "$KSRC" apply "$SUSFS_PATCH" || {
            echo "!! SUSFS не лёг: ядро crDroid изменилось, патч надо слить заново."
            echo "   Собрать без него: SUSFS=0"; exit 1; }
    elif [ "$SUSFS" != "1" ] && grep -q CONFIG_KSU_SUSFS "$KSRC/fs/stat.c"; then
        git -C "$KSRC" apply -R "$SUSFS_PATCH"
    fi
    ln -sfn ../KernelSU/kernel "$KSRC/drivers/kernelsu"
    grep -q 'kernelsu/' "$KSRC/drivers/Makefile" || \
        printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> "$KSRC/drivers/Makefile"
    grep -q 'drivers/kernelsu/Kconfig' "$KSRC/drivers/Kconfig" || \
        sed -i '/^endmenu/i source "drivers/kernelsu/Kconfig"\n' "$KSRC/drivers/Kconfig"
    # способы перехвата взаимоисключающие: у SUSFS свой, встроенный патчем
    KSU_HOOK=CONFIG_KSU_TRACEPOINT_HOOK
    [ "$SUSFS" = "1" ] && KSU_HOOK=CONFIG_KSU_SUSFS
    KSU_NAME=-BakaSU; [ "$SUSFS" = "1" ] && KSU_NAME=-BakaSU-SUSFS
    # имя ядра без хэша и -dirty; BBR по умолчанию. BIC, Westwood и H-TCP при
    # TCP_CONG_ADVANCED включаются модулями сами, они не нужны
    KSU_WANT="CONFIG_KSU=y
$KSU_HOOK=y
CONFIG_LOCALVERSION=\"$KSU_NAME\"
# CONFIG_LOCALVERSION_AUTO is not set
CONFIG_TCP_CONG_ADVANCED=y
CONFIG_TCP_CONG_BBR=y
CONFIG_NET_SCH_FQ=y
CONFIG_DEFAULT_BBR=y
CONFIG_DEFAULT_TCP_CONG=\"bbr\"
# CONFIG_TCP_CONG_BIC is not set
# CONFIG_TCP_CONG_WESTWOOD is not set
# CONFIG_TCP_CONG_HTCP is not set"
    # не трогаем mtime без нужды: от него зависит пересборка ядра
    [ "$(cat "$KSU_CFG" 2>/dev/null)" = "$KSU_WANT" ] || echo "$KSU_WANT" > "$KSU_CFG"
    grep -q 'vendor/bakasu.config' "$CDT/BoardConfigCommon.mk" || \
        sed -i 's|^    vendor/debugfs.config$|    vendor/debugfs.config \\\n    vendor/bakasu.config|' "$CDT/BoardConfigCommon.mk"
    grep -q 'vendor/bakasu.config' "$CDT/BoardConfigCommon.mk" && \
        grep -q 'drivers/kernelsu/Kconfig' "$KSRC/drivers/Kconfig" || {
        echo "!! не удалось подключить BakaSU к конфигу ядра"; exit 1; }
    echo "   ядро:       BakaSU $BAKASU_REF (код $((30700 + $(git -C "$KSU_DIR" rev-list --count HEAD))), SUSFS: $SUSFS"
else
    git -C "$KSRC" checkout -- .
    rm -f "$KSRC/drivers/kernelsu" "$KSU_CFG" "$KSRC/fs/susfs.c" \
        "$KSRC/include/linux/susfs.h" "$KSRC/include/linux/susfs_def.h"
    sed -i '/vendor\/bakasu.config/d; s|^    vendor/debugfs.config \\$|    vendor/debugfs.config|' "$CDT/BoardConfigCommon.mk"
    echo "   ядро:       без BakaSU"
fi

# 7) sepolicy: hardware/oplus ссылается на surfaceflinger_idle_timer_prop, а
#    crDroid объявляет его в device/crdroid/sepolicy, которого в PIX нет.
#    Без объявления падает system_ext_sepolicy («unknown type»).
OSEP="hardware/oplus/sepolicy/qti/private"
if grep -rqs surfaceflinger_idle_timer_prop "$OSEP/system_app.te" && \
   ! grep -rqs 'prop(surfaceflinger_idle_timer_prop)' system/sepolicy/private device/lineage/sepolicy device/infinity/sepolicy "$OSEP/property.te"; then
    printf '%s\n' '# Добавлено build-infinity-xigua.sh: в PIX нет device/crdroid/sepolicy' \
        'system_internal_prop(surfaceflinger_idle_timer_prop)' >> "$OSEP/property.te"
fi
if grep -qs 'prop(surfaceflinger_idle_timer_prop)' "$OSEP/property.te"; then
    grep -q idle_timer_disabled "$OSEP/property_contexts" || \
        printf '\n# LTPO, добавлено build-infinity-xigua.sh\nsys.surface_flinger.idle_timer_disabled    u:object_r:surfaceflinger_idle_timer_prop:s0 exact bool\n' >> "$OSEP/property_contexts"
    grep -q idle_timer "$OSEP/surfaceflinger.te" || \
        printf '\nget_prop(surfaceflinger, surfaceflinger_idle_timer_prop)\n' >> "$OSEP/surfaceflinger.te"
fi

#    Правила службы accessories (стилус, чехол) ссылаются на домен, которого в
#    PIX нет. В прошивку xigua служба не входит, поэтому правила убираем.
ACC_TE="hardware/oplus/sepolicy/qti/vendor/hal_lineage_accessories_default.te"
if [ -s "$ACC_TE" ] && ! grep -rqs 'type hal_lineage_accessories_default,' device/lineage/sepolicy device/infinity vendor/infinity; then
    echo '# Отключено build-infinity-xigua.sh: в PIX нет домена hal_lineage_accessories_default' > "$ACC_TE"
    sed -i '/hal_lineage_accessories_default_exec/d' "${ACC_TE%/*}/file_contexts"
fi

# 8) правки по отзывам с телефона: вырез, часы, рычажок, частота, блюр, отпечаток
DEVICE_FIXES="${DEVICE_FIXES:-$HOME/infinity-xigua-patches/device-fixes.py}"
python3 "$DEVICE_FIXES" "$WORK_DIR" || echo "!! часть правок по отзывам не легла, см. выше"

echo "   продукт:    $DT/$PRODUCT.mk"
echo "   мейнтейнер: $MAINTAINER, GApps: $WITH_GAPPS"

if [ "$SYNC_ONLY" = "1" ]; then
    echo "== SYNC_ONLY=1: исходники и дерево готовы, сборку не запускаю =="
    exit 0
fi

# ------------------------------------------------------------------
# out/ от другой ветки несовместим
# ------------------------------------------------------------------
OUT_STAMP="$WORK_DIR/out/.infinity_branch"
if [ "$WIPE_OUT" = "1" ] || \
   { [ "$WIPE_OUT" = "auto" ] && [ -d "$WORK_DIR/out" ] && \
     [ "$(cat "$OUT_STAMP" 2>/dev/null)" != "$MANIFEST_BRANCH-$TREE_BRANCH" ]; }; then
    echo "== out/ остался от другой сборки — удаляю =="
    rm -rf "$WORK_DIR/out"
fi
mkdir -p "$WORK_DIR/out"
echo "$MANIFEST_BRANCH-$TREE_BRANCH" > "$OUT_STAMP"

if [ "$USE_CCACHE_BUILD" = "true" ] && command -v ccache >/dev/null; then
    export USE_CCACHE=1
    export CCACHE_EXEC=$(command -v ccache)
    ccache -M "$CCACHE_SIZE" >/dev/null
    echo "== ccache включён: $CCACHE_DIR, лимит $CCACHE_SIZE =="
fi

export NINJA_HIGHMEM_NUM_JOBS="$HIGHMEM_JOBS"
export WITH_GAPPS

set +e
source build/envsetup.sh

lunch "$PRODUCT-$VARIANT" > "$LOG_DIR/lunch.log" 2>&1
rc=$?
cat "$LOG_DIR/lunch.log"
if [ $rc -ne 0 ] || [ "$TARGET_PRODUCT" != "$PRODUCT" ]; then
    echo
    echo "!! lunch $PRODUCT-$VARIANT не прошёл (лог: $LOG_DIR/lunch.log)."
    exit 1
fi

# installclean после синка или смены версии: чистятся только staging-образы
VER_STAMP="$WORK_DIR/out/.infinity_version"
CUR_VER="$(grep -m1 '^INFINITYVERSION' "$WORK_DIR/vendor/infinity/config/version.mk" 2>/dev/null | awk '{print $NF}')"
PREV_VER="$(cat "$VER_STAMP" 2>/dev/null || true)"
if [ "$INSTALLCLEAN" = "1" ] || \
   { [ "$INSTALLCLEAN" = "auto" ] && [ -d "$WORK_DIR/out/target/product/$DEVICE" ] && \
     { [ "$NO_SYNC" != "1" ] || { [ -n "$CUR_VER" ] && [ "$CUR_VER" != "$PREV_VER" ]; }; }; }; then
    echo "== m installclean (обновление ${PREV_VER:-?} -> ${CUR_VER:-?}, кэш сборки сохраняется) =="
    m installclean
fi
[ -n "$CUR_VER" ] && echo "$CUR_VER" > "$VER_STAMP"

BUILD_LOG="$LOG_DIR/build-$(date +%Y%m%d-%H%M%S).log"
echo "== Сборка: m $BUILD_TARGET -j$BUILD_THREADS =="
echo "   лог: $BUILD_LOG"
m "$BUILD_TARGET" -j"$BUILD_THREADS" 2>&1 | tee "$BUILD_LOG"
rc=${PIPESTATUS[0]}

OUT_PRODUCT="$WORK_DIR/out/target/product/$DEVICE"
if [ $rc -eq 0 ]; then
    echo
    echo "== Готово =="
    ls -lh "$OUT_PRODUCT"/*.zip 2>/dev/null
    echo
    echo "   Прошивка из recovery:  adb sideload <zip>"
else
    echo
    echo "!! Сборка упала (код $rc). Первые ошибки:"
    grep -nE "error:|FAILED|ninja: build stopped" "$BUILD_LOG" | head -20
    echo "   полный лог: $BUILD_LOG"
    echo "   повтор без синка:  NO_SYNC=1 bash $0"
fi
exit $rc
