<div align="center">

<img src="assets/vector-logo.png" alt="Vector Voice" width="200"/>

# Vector Voice

[![Hermes Agent](https://img.shields.io/badge/Hermes-Agent-blue.svg)](https://github.com/NousResearch/hermes-agent)
[![Ecosystem: Vector](https://img.shields.io/badge/Ecosystem-Vector-blue.svg)](https://osmosy.github.io/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: Android 12+](https://img.shields.io/badge/Android-12%2B%20arm64-3ddc84.svg)](#требования)
[![Offline: 100%25](https://img.shields.io/badge/Offline-100%25-success.svg)](#что-вырезано-и-почему)
[![Version: 0.1.5](https://img.shields.io/badge/Version-0.1.5-blueviolet.svg)](https://github.com/Osmosy/vector-voice/releases/latest)

**Голосовой ввод на русском для Android: распознавание на устройстве, без облака, аккаунта и подписки.**

**Документы:** [Установка (Android)](docs/INSTALL-PERSONAL.md) · [Windows](docs/WINDOWS.md) · [Модель](docs/MODEL.md) · [Тулчейн](docs/TOOLCHAIN.md) · [Портация на ПК](docs/PLATFORMS.md) · [План](docs/PLAN.md) · [Изменения](CHANGELOG.md)

</div>

---

Приложение закрывает одну задачу: надиктовать текст в любое поле на телефоне и получить его на месте,
не отправляя голос в сеть. Распознавание целиком локальное, поэтому задержка не зависит от связи,
а расшифровка не покидает устройство. Сборка личная — не для магазинов; APK раздаётся через Releases.

**Принцип: «ноль облака, ноль аккаунта».**

Форк [govorun-lite 2.2.29](https://github.com/amidexe/govorun-lite) (MIT) с другим движком и без
сервисной части вендора: вход, синхронизация, биллинг, облачное «улучшение текста» и Firebase-конфиг
убраны из интерфейса и из навигации, а разрешение `INTERNET` удалено из манифеста.

## Что внутри

| | |
|---|---|
| Платформа | Android 12+ (minSdk 31, targetSdk 35), **arm64-v8a** |
| Распознавание | GigaAM v4 RNNT int8 — encoder 243 МБ + decoder + словарь на 1024 токена, ONNX Runtime 1.28.2 |
| VAD | Silero через sherpa-onnx 2.0.3 |
| Ввод | **своя клавиатура (IME)** — спец. возможности не нужны; плавающая кнопка (accessibility) — второй путь |
| Хранение | словарь, история и настройки — локально, `allowBackup=false` |
| Размер APK | 345 МиБ (362 062 518 Б), модель занимает 69 % |
| Подпись | свой ключ, схемы v1 + v2 + v3 (Vivo/OriginOS не принимает v2-only) |
| Отличия от апстрима | `applicationId` `ru.osmosy.vectorvoice`, название и иконка Vector Voice, собственный ключ |

```text
android/   приложение, IME, сервис распознавания, ресурсы
shared/    JNI-мост и движок (Rust/Kotlin), 10 нативных функций
docs/      установка, модель, тулчейн, разбор апстрима, план
scripts/   окружение сборки и восстановление спец. возможностей
desktop/ macos/ windows/  деревья апстрима; в этой сборке не используются
```

## Скачать и установить

APK и `SHA256SUMS` — в [Releases](https://github.com/Osmosy/vector-voice/releases), текущая версия 0.1.5:

```bash
sha256sum -c SHA256SUMS                       # f25f987f…d102f5  vector-voice-0.1.5.apk
adb install -r vector-voice-0.1.5.apk
adb shell appops set ru.osmosy.vectorvoice ACCESS_RESTRICTED_SETTINGS allow
adb shell cmd deviceidle whitelist +ru.osmosy.vectorvoice
```

Дальше вручную: Настройки → Специальные возможности → Vector Voice → включить.
**«Быстрый запуск» не включать** — с ним Android сам выключает службу.
Клавиатуре спец. возможности не нужны: Настройки → Языки → Клавиатура → Vector Voice.

OEM-установщик Vivo может отказать («в APK отсутствует сертификат разработчика») — это ограничение
оболочки; ставить через `adb install`. Подробно — [docs/INSTALL-PERSONAL.md](docs/INSTALL-PERSONAL.md).

## Windows-версия (в работе)

Первая техническая сборка: то же распознавание и та же модель, что в APK, интерфейс — Tauri-приложение
апстрима. Собрана кросс-компиляцией из Linux, portable-архивом.

- Архив: `vector-voice-0.1.0-win-x64.zip`, 252 МБ (модель 249,4 МБ внутри).
- Требуется Windows 10 1803+/11 x64 и WebView2 Runtime (в Windows 11 есть по умолчанию).
- Что уже работает: модель, диктовка, трей. Что ещё нет: ребрендинг интерфейса, вырезание
  аккаунта/подписки, установщик, подпись.

Подробности и раскладка файлов — [docs/WINDOWS.md](docs/WINDOWS.md), сборка —
`scripts/build-windows-cross.sh` (cargo-xwin + clang-cl из Android NDK).

## Требования

JDK 17, Android SDK 37.1, build-tools 37.0.0, NDK 28.2.13676358, Rust с target
`aarch64-linux-android`, Python 3.11+. Версии и пути — [docs/TOOLCHAIN.md](docs/TOOLCHAIN.md).

## Сборка из исходников

```bash
source scripts/env.sh
bash android/scripts/download-sherpa-onnx.sh
bash android/scripts/download-runtime-assets.sh
# модель (249,4 МБ) — из релиза model-gigaam-v4 или из официального APK, см. docs/MODEL.md
cd android && ./gradlew :app:assembleRelease
```

Gradle+R8 требует памяти: на UMA-машинах с лимитом cgroup собирать в отдельном scope, иначе
процесс убивается OOM (`exit -9`):

```bash
systemd-run --user --scope -p MemoryMax=10G -- bash -lc 'cd android && ./gradlew :app:assembleRelease'
```

## Что вырезано и почему

| Убрано | Причина |
|---|---|
| Вход, аккаунт, подписка, биллинг | существуют только вместе с сервисом вендора |
| «Улучшение текста» | облачная стилизация; в офлайне мертва, экраны закрыты и в интерфейсе, и в навигации |
| Разрешение `INTERNET` | удалено из манифеста через `tools:node="remove"`, сеть недоступна физически |
| Firebase-инициализация | провайдер и авто-старт отключены; разрешение `c2dm` осталось только от библиотеки |
| Строки вендора | «Говорун» и «птичка» заменены на Vector Voice и «кнопка Vector» во всех вкладках |

## Ограничения

- Только arm64-v8a: эмулятор x86_64 APK не установит.
- Автоматических тестов нет — приёмка ручная на живых устройствах.
- Обновления вручную из Releases: автообновления и магазина нет, приложение не публикуется.
- `desktop/`, `macos/`, `windows/` — код апстрима; эта сборка его не собирает и не поддерживает.

## Связанные проекты

| Проект | Что это | Лицензия |
|---|---|---|
| [amidexe/govorun-lite](https://github.com/amidexe/govorun-lite) | апстрим, основа форка | MIT |
| [salute-developers/GigaAM](https://github.com/salute-developers/GigaAM) | модель распознавания v4 | MIT |
| [k2-fsa/sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) | инференс и VAD | Apache-2.0 |
| **Vector Voice** (этот репозиторий) | собранная офлайн-версия | MIT |

## Лицензия

Код — [MIT](LICENSE), © Dmitrii Kiselev (amidexe) и участники апстрима; GigaAM — MIT (SberDevices).
Имя, логотип и графика «Говорун» не наследуются — условия в [BRAND_NOTICE.txt](BRAND_NOTICE.txt).
Логотип Vector — знак экосистемы.
