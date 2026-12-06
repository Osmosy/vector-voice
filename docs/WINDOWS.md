# Windows-версия

Первая техническая сборка: движок и модель те же, что на Android, интерфейс — Tauri-приложение
апстрима. Собрана кросс-компиляцией из Linux (Windows-машины под рукой не было).

## Что в архиве

```text
Vector Voice.exe                                  приложение (46 МБ)
native/onnxruntime.dll                            ONNX Runtime 1.24.4, CPU EP
native/onnxruntime_providers_shared.dll
native/runtimes/win-x64/native/                   VAD: sherpa-onnx 1.13.1 + его собственный ORT
  sherpa-onnx-c-api.dll
  onnxruntime.dll
native/Models/                                    модель, 249,4 МБ
  encoder.int8.onnx  242 986 632 Б
  decoder.onnx         6 417 298 Б
  tokens.txt               5 961 Б
  silero_vad.onnx      1 250 932 Б
THIRD_PARTY_LICENSES.txt
```

Две копии ONNX Runtime — не ошибка: движок распознавания грузит свою из `native/`, а sherpa
(VAD) — свою из `runtimes/win-x64/native/`, загрузчик ищет её рядом с собой
(`LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR`), поэтому версии не конфликтуют.

## Требования

- Windows 10 1803+ или Windows 11, **x64** (сборка только x86_64);
- **WebView2 Runtime** — в Windows 11 уже есть, в Windows 10 обычно тоже; если окно не открывается,
  поставить «WebView2 Runtime» от Microsoft;
- ~600 МБ на диске: 320 МБ распакованных файлов + копия модели в профиле пользователя.

## Установка

1. Распаковать архив в любую папку, например `C:\Users\<вы>\VectorVoice`.
2. Запустить `Vector Voice.exe`. SmartScreen покажет «Windows protected your PC» — «More info» →
   «Run anyway»: exe не подписан сертификатом.
3. Разрешить доступ к микрофону (Параметры → Конфиденциальность → Микрофон) при первом запросе.
4. При первом старте приложение проверит хеши модели в `native/Models` и скопирует её в
   `%LOCALAPPDATA%\ru.osmosy.vectorvoice.desktop.models\<ревизия>` — дальше работает оттуда.

## Как пользоваться

Приложение живёт в трее. Горячая клавиша и способ ввода настраиваются в его окне (вкладка диктовки).
Распознавание идёт на CPU: те же 249 МБ int8-модели, что в APK, без сети.

## Что ещё не сделано в этой сборке

- **Ребрендинг интерфейса**: окно и трей местами показывают «Говорун» — фронтенд и строки ещё
  не переписаны (на Android это сделано).
- **Сервисная часть на месте**: аккаунт, подписка, облачное улучшение текста не вырезаны, как в APK.
  Они не заработают без адресов сервиса, но пункты в интерфейсе пока видны.
- **Обновления отключены**: канал апстрима убран, приложение не проверяет и не ставит обновления.
- **Установщика нет**: только portable-архив. NSIS-инсталлятор требует сборки на Windows
  (`desktop/scripts/build-windows.ps1`) — сделаем, когда сборка пройдёт приёмку.
- **Подписи нет**: SmartScreen предупреждает при каждом запуске нового файла.

## Как собрано

Кросс-сборка из Linux, `scripts/build-windows-cross.sh`:

| Шаг | Инструмент |
|---|---|
| Windows-рантайм Rust | `rustup target add x86_64-pc-windows-msvc` + `cargo-xwin` 0.24.2 (тянет MSVC CRT/SDK) |
| С-компилятор | `clang-cl` из Android NDK 28.2.13676358 (системного clang в системе нет), `llvm-rc`/`llvm-lib` оттуда же |
| Фронтенд | `npm run build` (Vite, Svelte) |
| Сборка | `cargo xwin build --release --target x86_64-pc-windows-msvc --no-default-features --features gigaam-v4,custom-protocol` |

Особенности, без которых сборка падает:

- `ring`/`cc` требуют `clang-cl` в PATH — системного нет, используется обёртка над NDK-clang
  с `--driver-mode=cl`;
- `tauri-build` требует `llvm-rc` для ресурсов;
- build-скрипт апстрима отказывается собирать release без URL канала обновлений — в форке это
  условие снято (`src-tauri/build_update_feed.rs`), офлайн-сборка выходит без апдейтера.
