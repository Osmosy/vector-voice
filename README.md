# Vector Voice

Голосовой ввод на русском для Android: распознавание на устройстве, без облака и аккаунта.
Форк [govorun-lite 2.2.29](https://github.com/amidexe/govorun-lite) (MIT) с движком
**GigaAM v4 RNNT int8** на ONNX Runtime и своей клавиатурой.

Личная сборка: не публикуется в магазинах, APK — в [Releases](../../releases).

## Что внутри

| | |
|---|---|
| Платформа | Android 12+ (minSdk 31, targetSdk 35), **arm64-v8a** |
| Распознавание | GigaAM v4 RNNT (encoder int8 243 МБ + decoder + tokens 1024), офлайн, ONNX Runtime 1.28.2 |
| VAD | Silero через sherpa-onnx 2.0.3 |
| Ввод | **своя клавиатура (IME)** — спец. возможности не нужны; плавающая кнопка (accessibility) — второй путь |
| Словарь, статистика | локально |
| Вырезано | вход, синхронизация, промо/биллинг, улучшение текста через сервис, Firebase-конфиг |

Отличия от апстрима в этой сборке: `applicationId` — `ru.osmosy.vectorvoice`, название и
иконка — Vector Voice, свой ключ подписи. Код — MIT, имя и графика «Говорун» по
`BRAND_NOTICE.txt` не наследуются.

## Скачать и установить

APK и `SHA256SUMS` — в разделе Releases. Проверка:

```bash
sha256sum -c SHA256SUMS
adb install -r vector-voice-*.apk
adb shell appops set ru.osmosy.vectorvoice ACCESS_RESTRICTED_SETTINGS allow
adb shell cmd deviceidle whitelist +ru.osmosy.vectorvoice
```

Дальше вручную: Спец. возможности → Vector Voice → включить; **«Быстрый запуск» не включать**
(иначе Android сам выключает сервис). Подробно — [docs/INSTALL-PERSONAL.md](docs/INSTALL-PERSONAL.md).

## Сборка из исходников

Нужны JDK 17, Android SDK 37.1, build-tools 37.0.0, NDK 28.2.13676358, Rust с target
`aarch64-linux-android`, Python 3.11+.

```bash
source scripts/env.sh
bash android/scripts/download-sherpa-onnx.sh
bash android/scripts/download-runtime-assets.sh
# модель (249 МБ) — из релиза model-gigaam-v4 или из официального APK (см. docs/MODEL.md)
cd android && ./gradlew :app:assembleRelease
```

## Документы

- [PLAN.md](PLAN.md) — фазы и гейты
- [docs/FINDINGS.md](docs/FINDINGS.md) — разбор официального APK: модель, JNI-паритет, сеть
- [docs/TOOLCHAIN.md](docs/TOOLCHAIN.md) — версии тулчейна
- [docs/INSTALL-PERSONAL.md](docs/INSTALL-PERSONAL.md) — установка и живучесть сервиса

## Лицензии

Код — MIT (upstream © Dmitrii Kiselev / amidexe). GigaAM — MIT (SberDevices). См. `LICENSE`,
`BRAND_NOTICE.txt`.
