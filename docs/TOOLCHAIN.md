# Тулчейн (проверено 06.12.2026)

Установлено локально, без sudo (системный sudo требует пароль):

| Компонент | Версия | Путь |
|---|---|---|
| JDK | **17.0.21.1** (Temurin) | `~/.local/jdk17` |
| Android platform | **android-37.1** | `~/Android/Sdk/platforms/android-37.1` |
| Build Tools | **37.0.0** | `~/Android/Sdk/build-tools/37.0.0` |
| NDK | **28.2.13676358** (ровно как в апстриме) | `~/Android/Sdk/ndk/28.2.13676358` |
| cmdline-tools | latest (19.0) | `~/Android/Sdk/cmdline-tools/latest` |
| Platform tools | latest | `~/Android/Sdk/platform-tools` |
| Rust | **1.100.1** + target `aarch64-linux-android` | `~/.cargo` |
| Python | 3.14 системный; 3.11 через `uv` (`~/.venvs/vecvoice`) | — |

Подключение: `source scripts/env.sh`.

Системный JDK 21/25 и Debian-SDK (`/usr/lib/android-sdk`) **не используются**: AGP требует 17,
а в системном SDK нет platform 37 / build-tools 37.

## Почему именно эти версии

- `android/app/build.gradle.kts` → `compileSdk { version = release(37) { minorApiLevel = 1 } }`,
  `ndkVersion = "28.2.13676358"` — версии взяты из исходников, не «последние».
- Rust нужен только модулю `:swipe-core-android` (клавиатура/свайп), который собирается
  python-билдером через NDK.

## Диск

`~/Android/Sdk` ≈ 2,7 ГБ, `~/.local/jdk17` ≈ 300 МБ, `~/.cargo` ≈ 700 МБ.
