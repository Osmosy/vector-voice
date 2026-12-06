# FINDINGS — govorun-lite 2.2.29 (Ф1)

Разбор официального APK, 06.12.2026. Всё ниже — из файлов, не из README апстрима.
Артефакт: `refs/Govorun-Android-2.2.29.apk`, 362 055 002 Б.
Хеш из официального `SHA256SUMS`: `caa2b1d4…48ed9` — **совпал**.

---

## 1. Идентичность и подпись

| Параметр | Значение |
|---|---|
| package | `com.govorun.lite` |
| versionName / versionCode | 2.2.29 / 471 |
| minSdk / targetSdk | 31 / 35 |
| application class | `com.govorun.lite.keyboard.EmbeddedKeyboardApp` |
| `allowBackup` | **false** (бэкап данных невозможен) |
| `extractNativeLibs` | false |
| подпись | `CN=Dmitrii Kiselev, O=Govorun Lite, C=RU`, cert SHA-256 `190e2938…6d42` |

Вывод: ключ чужой, `applicationId` при смене даёт новое приложение. Подтверждает решение §7.1 плана.

## 2. Компоненты (AndroidManifest)

- services: **15, из них exported 7** — `api.RecognitionService`, `api.smart.SmartService`,
  `service.LiteAccessibilityService`, `service.LiteTileService`, `service.DictionaryTileService`,
  `ru.govorun.keyboard.KeyboardService`, `ru.govorun.keyboard.suggestions.KeyboardSpellChecker`.
  **Клавиатура в том же APK** — подтверждено.
- activities: 23, exported 5 — онбординг, ShareTextEdit, **SubscriptionActivity**,
  **AccountCallbackActivity**, `ru.govorun.keyboard.SetupActivity`.
- receivers: 3 (из них FirebaseInstanceIdReceiver), providers: 3, exported 0.

Разрешения (15): `RECORD_AUDIO`, `MODIFY_AUDIO_SETTINGS`, `FOREGROUND_SERVICE(_MICROPHONE)`,
`INTERNET`, `ACCESS_NETWORK_STATE`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`,
`WAKE_LOCK`, `VIBRATE`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, `HIDE_OVERLAY_WINDOWS`,
`com.google.android.c2dm.permission.RECEIVE`, своё `permission.VOLUME_KEY`,
`DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. Хранилища и `SYSTEM_ALERT_WINDOW` нет.

## 3. Нативный слой

12 библиотек, суммарно 57 351 616 Б (15,8% APK):

| Библиотека | Байт | Роль |
|---|---:|---|
| `libonnxruntime.so` | 22 249 552 | инференс GigaAM |
| `libgovorun_jvm_bridge.so` | 15 536 032 | Rust-мост: аккаунт, стили, документы, словарь |
| `libexecutorch.so` | 6 782 504 | свайп-декодер (клавиатура) |
| `libsherpa-onnx-jni.so` | 5 386 920 | VAD (Silero) |
| `libsherpa-onnx-c-api.so` | 5 055 368 | VAD |
| `libc++_shared.so` | 1 292 904 | STL |
| `libgovorunbeam.so` | 488 624 | beam-декодер |
| остальные 5 | < 300 КБ | androidx path, datastore, fbjni, sherpa-cxx, ort-jni |

JNI-паритет: в исходниках `android/app/src/main/java/com/govorun/lite/shared/` ровно
**10 объявлений `external fun`**, в `.so` — ровно **10 экспортов `Java_com_govorun_lite_shared_*`**,
имена совпадают 1:1 (`evaluateNative`, `applySpokenNative`, `open/load/write/unavailable`,
`create/start/respond/close`). Это самый сильный признак соответствия кода и бинарника.

`libgovorun_jvm_bridge.so` внутри содержит пути исходников (`jvm-bridge/src/session_styles.rs`),
строки `https://accounts.govorun.club`, `https://styles.govorun.club`, TLS (rustls) — сетевой
слой аккаунта/стилей живёт в нативном коде, а не в Kotlin.

## 4. Модель

| Файл | Байт | SHA-256 |
|---|---:|---|
| `assets/models/gigaam-v4/encoder.int8.onnx` | 242 986 632 | `1af20471…57c3` |
| `assets/models/gigaam-v4/decoder.onnx` | 6 417 298 | `db691eda…f26c` |
| `assets/models/gigaam-v4/tokens.txt` | 5 961 (1024 строки) | `612c6364…6f0d9` |

Все три хеша **совпадают с пинами в `android/scripts/download-model.sh`** исходников, хотя
релиз-тег `model-gigaam-v4-rnnt-int8-pc-r3` отдаёт 404. Вывод: APK — рабочая точка добычи
модели, а пины в репозитории ей соответствуют.

Модель = 249 409 891 Б, **68,9% APK**.

Графы (onnx 1.23.2):

| | encoder | decoder |
|---|---|---|
| producer | `onnx.quantize 0.1.0` / `onnxruntime.quant` | `pytorch 2.9.1` |
| opset / IR | 17 / 8 | 17 / 8 |
| узлов | 6349 | 78 |
| инициализаторов | 649 (276 INT8, 371 FLOAT, 2 INT64) | 10 (9 FLOAT, 1 INT64) |
| квантование | динамическое: 138×`MatMulInteger`, 137×`DynamicQuantizeLinear` | нет |
| вход | `pcm` FLOAT[1,1,samples] | `projected` FLOAT[1,batch,time,320], `lengths` INT64[batch] |
| выход | `encoded_len` INT64[1], `head_outputs` FLOAT[1,batch,frames,320] | `tokens` INT64[emissions], `frames` INT64[emissions] |

Контракт совпадает с тем, что ожидает `GigaAmRecognizer.kt`. Экспорт из HF придётся квантовать
именно так (dynamic, веса) и сверять по тексту, а не по хешу.

## 5. Ресурсы, бренд, обфускация

- REA `decode-android-resources`: 1035 файлов, **86 локалей**, 396 строк основной таблицы.
- Бренд в APK: **24** вхождения «Говорун» (18 «Говорун», 4 «Говоруна», 2 «Говоруну»).
  В исходниках `strings.xml` — 51 вхождение тех же форм. Разница объясняется
  `shrinkResources = true` (в release остаются только используемые строки). Для ребрендинга
  правим по исходникам, но фактический UI-набор — 24.
- `isMinifyEnabled = true`, `isShrinkResources = true`, `mapping.txt` в APK **нет**.
  В dex видно лишь **44** необфусцированных имени `com/govorun/lite/**` (то, что держат
  keep-правила манифеста: `RecognitionService`, `LiteAccessibilityService`, `LiteTileService` и др.).

**Следствие:** побайтового паритета «исходники = APK» доказать нельзя — release обфусцирован,
карты соответствия нет. Доказано то, что доказуемо: модель (хеши), JNI-поверхность (10=10),
идентичность (package/version/SDK из gradle), набор нативных библиотек. Это «APK согласован
с исходниками», а не «APK идентичен сборке из этих исходников».

## 6. Сеть и телеметрия

Эндпоинты во всём APK (dex + `.so`): `govorun.club`, `accounts.govorun.club`,
`styles.govorun.club`, `firebaseinstallations.googleapis.com`. Остальные URL — документация
зависимостей (github, android.googlesource, k2-fsa, huggingface, arxiv, gnu.org, modelscope, ieee).

Аналитика: `sentry` 0, `amplitude` 0, `appsflyer` 0, `crashlytics` 0, `appmetrica` 0.
Firebase присутствует (49 строк) — messaging/installations. Никаких сторонних трекеров не найдено.

## 7. Что это значит для плана

1. Модель берём из APK (проверена по пинам исходников) — `download-model.sh` не работает,
   но и не нужен.
2. Паритет подтверждён на уровне, достаточном для доверия коду: 10/10 JNI, 3/3 хеша модели,
   identity совпадает. Классового паритета нет и не будет — это ограничение R8, не признак подмены.
3. Де-облако: сетевые пути — `accounts.*` (вход/синхронизация), `styles.*` (улучшение текста),
   Firebase. Пустые `GOVORUN_*_API_URL` + отсутствие Firebase-конфига отключают их по коду;
   дальше — проверка PCAPdroid и удаление `INTERNET` во v2.
4. Для ребрендинга фактически 24 строки, не 51; иконки — 5 drawable + adaptive.

## 8. Журнал REA

- `rea doctor`: **healthy: false** — нативные провайдеры не настроены (Ghidra/IDA/jadx/kuna),
  Node и CLI работают. Для наших задач хватило штатных `apktool/apksigner/readelf/strings`;
  jadx не нужен, потому что исходники открыты.
- `rea decode-android-resources Govorun-Android-2.2.29.apk --detail summary --evidence_output
  refs/evidence/decode-resources.json`: Evidence-бандл 62 274 Б, sha256 `f636fca4…6067e`,
  `authority: shipped-artifact`, `coverage: complete`.
- Ограничение REA/apktool: системный apktool 2.7.0-dirty старше фикса CVE-2024-21633
  (выход за каталог при декодировании недоверенного APK). Наш APK проверен по SHA-256 из
  официального релиза, риск принят; при работе с чужими APK — ставить apktool ≥ 2.9.2.

## 9. Артефакты разбора (вне git, `refs/`)

```
refs/Govorun-Android-2.2.29.apk   362 055 002 Б
refs/SHA256SUMS                   1 строка
refs/model/…                      encoder/decoder/tokens (249 409 891 Б)
refs/libs/                        lib/arm64-v8a/*
refs/decoded/                     apktool -s, 401 МБ
refs/evidence/decode-resources.json
```
