#!/usr/bin/env python3
"""Правки по отзывам с живого OnePlus Ace 2 Pro. Идемпотентны: можно запускать повторно.
Запуск: device-fixes.py <корень исходников>. Вызывается из build-infinity-xigua.sh, шаг 8."""
import re, sys, pathlib
root = pathlib.Path(sys.argv[1]); bad = 0

def fix(path, what, *subs):
    """subs: (что искать, чем заменить, признак готовности)"""
    global bad
    p = root / path
    try: s = o = p.read_text()
    except OSError: print(f"!! {what}: нет файла {path}"); bad = 1; return
    for old, new, done in subs:
        if done in s: continue
        if s.count(old) != 1: print(f"!! {what}: код изменился, правка пропущена ({path})"); bad = 1; return
        s = s.replace(old, new)
    if s != o: p.write_text(s)
    print(f"   {what}")

X = 'device/oneplus/xigua/'
# Чёрный кружок ложился примерно на 4 px ниже камеры. Отверстие в экране настоящее,
# закрашивать его незачем; контур для системы поднят.
fw = X + 'overlay/OPlusFrameworksResTarget/res/values/config.xml'
fix(fw, 'вырез камеры: кружок не рисуется, контур поднят',
    ('''         M 0,79
         M -35,79
         A 35,35 0 1,0 35,79
         A 35,35 0 1,0 -35,79''', '''         M 0,75
         M -35,75
         A 35,35 0 1,0 35,75
         A 35,35 0 1,0 -35,75''', 'M -35,75'),
    ('name="config_fillMainBuiltInDisplayCutout">true<', 'name="config_fillMainBuiltInDisplayCutout">false<',
     'name="config_fillMainBuiltInDisplayCutout">false<'))

# Часы у самого края попадали на скругление экрана; справа значки отступают примерно так же.
fix(X + 'overlay/OPlusSystemUIResTarget/res/values/dimens.xml', 'строка состояния: левый отступ 92 px',
    ('name="status_bar_padding_start">30px<', 'name="status_bar_padding_start">92px<', 'name="status_bar_padding_start">92px<'))

# Рычажок у Ace 2 Pro слева.
fix(X + 'overlay/KeyHandlerResTarget/res/values/config.xml', 'рычажок: окно слева',
    ('</resources>', '''
    <!-- Рычажок на левой грани -->
    <item name="alert_slider_dialog_left" type="bool">true</item>
</resources>''', 'alert_slider_dialog_left'))

# Настройки рычажка были только в Infinity Suite -> Кнопки -> Дополнительные кнопки.
fix('hardware/oplus/packages/KeyHandler/AndroidManifest.xml', 'рычажок: пункт в «Настройки -> Звук»',
    ('''        <service
            android:name=".AlertSliderPlugin"''', '''        <activity-alias
            android:name=".AlertSliderSettings"
            android:targetActivity=".ButtonSettingsActivity"
            android:label="@string/alert_slider_category_title"
            android:exported="true">
            <intent-filter>
                <action android:name="com.android.settings.action.IA_SETTINGS" />
                <category android:name="android.intent.category.DEFAULT" />
            </intent-filter>
            <meta-data
                android:name="com.android.settings.category"
                android:value="com.android.settings.category.ia.sound" />
        </activity-alias>

        <service
            android:name=".AlertSliderPlugin"''', '.AlertSliderSettings'))

# SurfaceFlinger через 250 мс простоя уходил на 60 Гц и возвращался на 120 только по касанию.
# Панель сама снижает частоту в простое (ADFR), второй такой механизм мешает.
fix(X + 'properties/vendor.prop', 'частота: без ухода на 60 Гц между касаниями',
    ('ro.surface_flinger.set_idle_timer_ms=250', 'ro.surface_flinger.set_idle_timer_ms=0', 'set_idle_timer_ms=0'))

# Система считает размытие включённым, а переключатель в настройках показывал «выключено».
B = 'packages/apps/Settings/src/com/android/settings/display/'
fix(B + 'EnableBlursPreferenceController.java', 'блюр: переключатель показывает настоящее состояние',
    ('Settings.Global.DISABLE_WINDOW_BLURS, 1) == 0', 'Settings.Global.DISABLE_WINDOW_BLURS, 0) == 0', 'DISABLE_WINDOW_BLURS, 0) == 0'))
fix(B + 'EnableBlursPreference.kt', 'блюр: то же в поиске настроек',
    ('globalStore.getInt(key) ?: 1', 'globalStore.getInt(key) ?: 0', 'globalStore.getInt(key) ?: 0'),
    ('            false as T', '            true as T', '            true as T'))

# Затемнение под отпечаток включали две независимые подписки, и при появлении экрана
# блокировки слой мог мигнуть. Панель по этому слою включает и выключает HBM.
fix('frameworks/base/packages/SystemUI/src/com/android/systemui/biometrics/UdfpsHelper.kt',
    'отпечаток: слой затемнения не мигает',
    ('import kotlinx.coroutines.Job\nimport kotlinx.coroutines.launch\n',
     'import kotlinx.coroutines.Job\nimport kotlinx.coroutines.flow.combine\nimport kotlinx.coroutines.flow.distinctUntilChanged\n'
     'import kotlinx.coroutines.flow.flowOf\nimport kotlinx.coroutines.launch\n', 'flow.distinctUntilChanged'),
    ('''                listenForBrightnessMirror(this)

                if (isKeyguard) {
                    listenForShadeTouchability(this)
                }
''', '''                listenForVisibility(this)
''', 'listenForVisibility(this)'),
    ('''    private suspend fun listenForBrightnessMirror(scope: CoroutineScope): Job {
        return scope.launch {
            brightnessMirrorShowingInteractor.isShowing.collect {
                view.isVisible = !it
            }
        }
    }

    private suspend fun listenForShadeTouchability(scope: CoroutineScope): Job {
        return scope.launch {
            shadeInteractor.isShadeTouchable.collect {
                view.isVisible = it
                if (view.isVisible) {
                    brightnessToAlpha()
                    alphaAnimator.start()
                }
            }
        }
    }
''', '''    // Одно решение на оба условия: иначе слой мигает, а вместе с ним и HBM панели.
    private suspend fun listenForVisibility(scope: CoroutineScope): Job {
        val shadeTouchable = if (isKeyguard) shadeInteractor.isShadeTouchable else flowOf(true)
        return scope.launch {
            combine(brightnessMirrorShowingInteractor.isShowing, shadeTouchable) { mirror, shade ->
                !mirror && shade
            }.distinctUntilChanged().collect { visible ->
                view.isVisible = visible
                if (visible && isKeyguard) {
                    brightnessToAlpha()
                    alphaAnimator.start()
                }
            }
        }
    }
''', 'fun listenForVisibility'))
# Чип Iris показан ядром как второй встроенный экран. Android зеркалил на него каждый кадр:
# двойная работа на 120 Гц и мигание HBM (первый экран включал, второй тут же выключал).
fix('hardware/qcom-caf/sm8550/display/composer/hwc_session.cpp', 'HWC: второй канал Iris не выдаётся за экран',
    ('''    if (info.is_primary || info.display_type != kBuiltIn) {
      continue;
    }

    for (auto &map_info : map_info_builtin_) {
''', '''    if (info.is_primary || info.display_type != kBuiltIn) {
      continue;
    }

#ifdef SUPPORTS_PXLW_IRIS7
    // The secondary DSI is the second input of the Iris chip, not a real screen.
    DLOGI("Skip Iris secondary channel, sdm id = %d", info.display_id);
    continue;
#endif

    for (auto &map_info : map_info_builtin_) {
''', 'Skip Iris secondary channel'))
fix('kernel/oneplus/sm8550-modules/qcom/opensource/display-drivers/oplus/oplus_onscreenfingerprint.c',
    'ядро: второй канал Iris не управляет HBM',
    ('''	OPLUS_OFP_TRACE_BEGIN("oplus_ofp_hbm_handle");
''', '''#if defined(CONFIG_PXLW_IRIS)
	/* its HBM_ENABLE property is always 0 and would switch hbm off right after the primary panel */
	if (iris_is_chip_supported() && display->display_type && (!strcmp(display->display_type, "secondary"))) {
		OFP_DEBUG("no need to handle hbm for iris chip\\n");
		return 0;
	}
#endif /* CONFIG_PXLW_IRIS */

	OPLUS_OFP_TRACE_BEGIN("oplus_ofp_hbm_handle");
''', 'no need to handle hbm for iris chip'))
# «Показывать названия приложений» в «Обои и стиль» пишет ключ, который учитывает только
# responsive-сетка, а в PIX все сетки телефона обычные. Переключатель ведёт на рабочую настройку.
fix('packages/apps/Launcher3/src/com/android/launcher3/graphics/GridCustomizationsProxy.java',
    'лаунчер: переключатель названий приложений работает',
    ('''                        mPrefs.get(LauncherPrefs.WORKSPACE_ITEMS_LABEL_HIDDEN);
''', '''                        !mPrefs.get(LauncherPrefs.SHOW_DESKTOP_LABELS);
''', '!mPrefs.get(LauncherPrefs.SHOW_DESKTOP_LABELS)'),
    ('''                mPrefs.put(
                        LauncherPrefs.WORKSPACE_ITEMS_LABEL_HIDDEN,
                        values.getAsBoolean(BOOLEAN_VALUE)
                );
''', '''                mPrefs.put(
                        LauncherPrefs.SHOW_DESKTOP_LABELS,
                        !values.getAsBoolean(BOOLEAN_VALUE)
                );
''', '!values.getAsBoolean(BOOLEAN_VALUE)'))
# Разблокировка отпечатком с погашенного экрана есть, но по умолчанию выключена.
fix(fw, 'отпечаток с погашенного экрана включён по умолчанию',
    ('name="config_screen_off_udfps_default_on">false<', 'name="config_screen_off_udfps_default_on">true<',
     'name="config_screen_off_udfps_default_on">true<'))
sys.exit(bad)
