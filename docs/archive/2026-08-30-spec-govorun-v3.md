# Спецификация: govorun-lite → Vector Voice
## Пересборка с обновлённым GigaAM + ребрендинг

Статус: черновик v1 (2026-08-30). До начала работ — согласовать пункты с ⚠.

---

## 0. Результаты исследования (факты)

### 0.1 Исходный проект (amidexe/govorun-lite)
- Kotlin, Android 13+ (minSdk 33, targetSdk 35), package `com.govorun.lite`, v1.0.15 (versionCode 19)
- Стек: GigaAM v3 E2E RNNT (ONNX, int8-энкодер, ~319 MB, вшит в APK) + sherpa-onnx 1.13.0 (AAR) + Silero VAD
- Модель грузится из release-ассетов репо govorun-lite (tag `model-gigaam-v3`, опубликован **2026-04-19**) с SHA-256-пиннингом
- Плавающая кнопка (BubbleView.kt): круглый диск 56dp + иконка птицы `ic_bird_24` (32dp), тинт по состоянию, вращение при обработке; есть `ic_bird_eye_24`, `ic_bird_power_off_24`, `logo_bird.xml`, `bg_mascot_circle.xml`
- Брендинг «Говорун/Говорун lite»: ~52 вхождения в strings.xml, package, doc-страницы (docs/), RuStore-листинг
- Лицензия MIT, THIRD_PARTY_LICENSES.txt — сохранить

### 0.2 GigaAM upstream (salute-developers/GigaAM) — что изменилось с 19.04
| Дата | Изменение | Влияние на ONNX-модель |
|---|---|---|
| 18.06 | PR#75: padding conv при батч-кодировании (batch>1 давал другой результат, чем batch=1) | Веса НЕ менялись; правка кода инференса. Для наших одиночных аудио эффект нейтральный, но ONNX-экспорт после фикса честнее |
| 14.07 | PR#81: **GigaAM Multilingual** (220M/600M, 70+ языков, charwise CTC) | Новая линейка; RNNT-варианта НЕТ — только CTC. Замена v3_e2e_rnnt на multilingual = потеря пунктуации/капитализации и смена декодера (transducer→CTC) в sherpa-onnx |
| 17.08 | PR#88: **фикс dynamic_axes энкодера ONNX**: выход `encoded` ось seq_len **1→2** | Экспорт ONNX после фикса даёт выход [B, dim, T] вместо [B, T, dim]. sherpa-onnx `nemo_transducer` ждёт конкретную раскладку — переэкспортированная модель требует проверки совместимости |

**Ключевой вывод:** веса GigaAM-v3 e2e_rnnt на HuggingFace НЕ обновлялись
(lastModified 2025-11-19). «Обновление ГигаАМ» = обновление кода экспорта.
Переэкспорт ONNX после PR#88 технически меняет модельные файлы; работоспособность
с sherpa-onnx 1.13.0 надо проверять бенчмарком (BenchmarkActivity уже есть).

### 0.3 Решение по модели (предварительное)
Базово: **переэкспортировать gigaam_v3_e2e_rnnt** свежим кодом upstream (с PR#75+88),
прогнать A/B: старая модель vs новая на benchmark.wav — WER и время. Если новая не
проходит или деградирует — оставить текущие веса, зафиксировать причину.
Multilingual НЕ берём (CTC-only, без пунктуации — шаг назад для голосового ввода);
можно добавить отдельным переключаемым профилем в будущем.

---

## 1. Ребрендинг govorun-lite → Vector Voice

### 1.1 Имена и идентификаторы
| Было | Станет |
|---|---|
| Название «Говорун» / «Говорун lite» | **Vector Voice** (в UI — «Vector Voice») |
| Package/namespace/applicationId `com.govorun.lite` | `ru.osmosy.vectorvoice` ⚠ (смена applicationId = новое приложение на устройстве, не апдейт; согласовать) |
| Java-пакет `com.govorun.lite` | `ru.osmosy.vectorvoice` (все .kt, каталоги com/govorun/lite → ru/osmosy/vectorvoice) |
| versionCode | сбросить в 1 (новое приложение) или продолжить нумерацию ⚠ |

Каталоги/файлы, затрагиваемые переименованием package:
- `app/src/main/java/com/govorun/lite/**` (26 .kt файлов) → `app/src/main/java/ru/osmosy/vectorvoice/**`
- `app/build.gradle.kts`: namespace, applicationId
- `AndroidManifest.xml`: не содержит явного package (берётся из gradle), но проверить `android:name=".LiteApp"` и сервисы
- Имена классов с «Lite»: LiteApp, LiteAccessibilityInputMethod, LiteAccessibilityService, LiteSilenceTileService, LiteTileService — переименовать без «Lite» (VectorApp, VectorInputMethod, VectorAccessibilityService, VectorTileService, VectorSilenceTileService) + правки в Manifest

### 1.2 Строки (strings.xml, plurals.xml)
- 52 вхождения «Говорун/говорун» → «Vector Voice» (проверить склонения в RU-строках!)
- `app_name`, `accessibility_service_label`, `tile_label`, `tile_silence_label`
- Тексты онбординга: «птиц…», «Говорун» → заменить на нейтральные формулировки

### 1.3 Графика (птица → Vector Ray)
Замена НЕ только плавающей кнопки — вся птица уходит:
| Файл | Что это | Действие |
|---|---|---|
| `ic_bird_24.xml` | иконка плавающей кнопки (32dp, тинтовая) | заменить на vector-drawable логотипа Vector Ray (упрощённый монохром для тинта) |
| `ic_bird_eye_24.xml` | вариант «глаз» (скрытый режим?) | аналог с лого |
| `ic_bird_power_off_24.xml` | «выключено» | аналог |
| `logo_bird.xml` | лого приложения | векторный Vector Ray |
| `bg_mascot_circle.xml` | фон-круг маскота | оставить/перекрасить под палитру Vector |
| `ic_launcher_foreground.xml` + mipmap-anydpi-v26 | иконка лаунчера | новая иконка Vector Voice на базе Vector Ray (foreground + adaptive bg) |
| `docs/banner.svg`, `icon-512*.png`, `social-preview.*` | сайт/стор | перегенерировать (glm-image/Inkscape) |

**Подготовка логотипа:** из `~/Загрузки/vector ray.png` (1536×1024, есть готовый
прозрачный `vector_ray_t.png` из decks-проекта). Для vector-drawable — трассировка
в путь (упрощённая монохромная версия, тинтовая, как текущая ic_bird_24: single-path,
compat). Дополнительно PNG-набор для лаунчера: mipmap-mdpi…xxxhdpi + 512 store.

### 1.4 Прочее брендинг
- docs/index.html, privacy.html: «Говорун» → Vector Voice, ссылки на репо Osmosy
- README.md: переписать (название, скрины, ссылки на релизы нового репо)
- store-listing.md: новый листинг RuStore ⚠ (публикация под новым пакетом — отдельная история)
- CHANGELOG.md: начать с записи «fork от govorun-lite v1.0.15»

## 2. Обновление GigaAM

### 2.1 Переэкспорт ONNX (свежий upstream-код)
```bash
# venv с torch + gigaam из upstream main (после PR#75, #81, #88)
pip install -e /path/to/GigaAM
python export: model = AutoModel.from_pretrained("ai-sage/GigaAM-v3", revision="e2e_rnnt")
# to_onnx: encoder (int8-квантование как в оригинале — уточнить как был получен int8:
# вероятно, onnxruntime quantization поверх fp32-экспорта), decoder, joint, tokens
```
⚠ Открытый вопрос: как получен int8-энкодер в оригинале (инструмент/параметры).
Воспроизвести тем же способом; SHA-256 зафиксировать новые.

### 2.2 A/B-проверка (до вшивания в APK)
- benchmark.wav + benchmark_long.wav из assets: старая vs новая модель
- Метрики: WER/точность текста (ручная сверка + инструмент), латентность на телефоне
- Проверка формы выхода энкодера: если после PR#88 layout изменился и sherpa-onnx
  1.13.0 падает/молчит — варианты: (а) транспонировать выход при экспорте
  (обёртка-модель), (б) патч sherpa-onnx, (в) остаться на старых весах
- Критерий перехода на новую: качество ≥ старой, латентность ≤ старой +10%

### 2.3 sherpa-onnx
- Проверить свежую версию (>1.13.0): changelog на предмет nemo_transducer-фиксов;
  обновлять только при необходимости (риск регрессий NNAPI-провайдера)

## 3. Инфраструктура нового репо

### 3.1 Репозиторий
- Создать **github.com/Osmosy/vector-voice** (public, Apache/MIT — унаследовать MIT
  govorun-lite и сохранить THIRD_PARTY_LICENSES + атрибуцию автора amidexe в README)
- Первый коммит: код с ребрендингом; в README раздел «Основано на govorun-lite
  (amidexe), спасибо» + ссылка
- Модельные ассеты: свой release-tag `model-gigaam-v3-YYYYMMDD` в новом репо
  (SHA-256 в download-model.sh обновить) — НЕ ссылаться на release чужого репо

### 3.2 Локальная сборка (проверить окружение)
- Android SDK: путь, build-tools 35; JDK 17
- `./scripts/download-sherpa-onnx.sh` (47MB AAR), `./scripts/download-model.sh` (327MB, обновить на новый release)
- `./gradlew assembleDebug` → adb install → smoke: онбординг, тап-диктовка в 2–3 приложениях, удержание, паузы→абзацы, словарь, тумблеры tile

## 4. Порядок работ (чек-лист)

| # | Шаг | Проверка |
|---|-----|----------|
| 1 | Клон govorun-lite → vector-voice; git-history сохранить (fork или import) | сборка без правок проходит |
| 2 | Переэкспорт ONNX свежим upstream + A/B бенчмарк | критерий §2.2 |
| 3 | Пакет: com.govorun.lite → ru.osmosy.vectorvoice (gradle + каталоги + классы Lite*) | assembleDebug OK |
| 4 | Строки: Говорун → Vector Voice (52 вхождения, склонения) | grep -ri govorun = 0 |
| 5 | Графика: птица → Vector Ray (3 ic_bird*, logo_bird, launcher, docs) | визуальный прогон UI |
| 6 | Модельные ассеты: новый release-tag, обновить download-model.sh (SHA-256) | скрипт качает и проходит hash |
| 7 | README/docs/store-listing под Vector Voice + атрибуция amidexe | линк-чек |
| 8 | Создать repo Osmosy/vector-voice, пуш | CI/сборка зелёная |
| 9 | Прогон на устройстве (Vivo X200 Ultra): установка, спецвозможности, диктовка | smoke-лист §3.2 |
| 10 | Release v1.0.0 + APK + SHA-256 | - |

## 5. Открытые вопросы (⚠ — спросить/решить до старта)
1. applicationId: новое `ru.osmosy.vectorvoice` (параллельная установка с Говоруном) или сохранить `com.govorun.lite` (апдейт поверх)? Рекомендую новый — чистый ребрендинг.
2. Опубликовать ли в RuStore под новым именем (нужна публикация листинга) или сначала GitHub Releases?
3. Multilingual-GigaAM: интересен ли как второй профиль (EN+KZ/KY/UZ) в будущем?
4. Тёмная/светлая тема кнопки: тинт логотипа под обе (текущая птица тинтуется по состоянию) — сохранить механику состояний?

## 6. Риски
- PR#88 меняет layout ONNX-выхода → sherpa-onnx может не принять новую модель (план Б в §2.2)
- int8-квантование энкодера: неизвестный пайплайн оригинала → качество int8 может отличаться; fallback — fp32-энкодер (больше размер APK ~+100MB) либо старые веса
- RuStore-листинг под новым пакетом = новая модерация
- 52 вхождения «Говорун» с русскими склонениями — механическая замена сломает тексты; править вручную
