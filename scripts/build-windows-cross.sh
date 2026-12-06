#!/usr/bin/env bash
# Кросс-сборка Windows-версии Vector Voice из Linux.
# Проверено: Ubuntu, kernel 7.0, rustc 1.100.1, cargo-xwin 0.24.2, NDK 28.2.13676358.
#
# Зачем: Tauri официально собирает Windows только на Windows. cargo-xwin даёт MSVC-рантайм,
# но требует clang-cl и llvm-rc — в системе их нет, поэтому берём их из Android NDK.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
DESKTOP="$ROOT/desktop"
DEPS="$DESKTOP/release/windows-deps"
OUT="$DESKTOP/release/windows"
NDK="${NDK:-$HOME/Android/Sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin}"
SHIM="$HOME/.local/bin/msvc-shim"
TARGET=x86_64-pc-windows-msvc

# --- 1. clang-cl / llvm-rc / llvm-lib из NDK ---------------------------------
mkdir -p "$SHIM"
cat > "$SHIM/clang-cl" <<EOF
#!/bin/sh
exec "$NDK/clang" --driver-mode=cl "\$@"
EOF
chmod +x "$SHIM/clang-cl"
for tool in llvm-rc llvm-lib llvm-dlltool lld-link llvm-ar; do
  ln -sf "$NDK/$tool" "$SHIM/$tool"
done
export PATH="$SHIM:$HOME/.cargo/bin:$PATH"
export CC_$TARGET=clang-cl CXX_$TARGET=clang-cl AR_$TARGET=llvm-lib

# --- 2. тулчейн --------------------------------------------------------------
rustup target add "$TARGET"
command -v cargo-xwin >/dev/null || cargo install cargo-xwin --locked

# --- 3. фронтенд -------------------------------------------------------------
( cd "$DESKTOP" && npm install --no-audit --no-fund && npm run build )

# --- 4. нативные библиотеки и модель ----------------------------------------
mkdir -p "$DEPS"
if [[ ! -f "$DEPS/ort/runtimes/win-x64/native/onnxruntime.dll" ]]; then
  curl -sL -o "$DEPS/ort.nupkg" \
    'https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime.directml/1.24.4/microsoft.ml.onnxruntime.directml.1.24.4.nupkg'
  unzip -o -q "$DEPS/ort.nupkg" 'runtimes/win-x64/native/*.dll' -d "$DEPS/ort"
fi
SHERPA="$DEPS/sherpa-shared/sherpa-onnx-v1.13.1-win-x64-shared-MD-Release-no-tts/lib"
if [[ ! -f "$SHERPA/sherpa-onnx-c-api.dll" ]]; then
  mkdir -p "$DEPS/sherpa-shared"
  curl -sL -o "$DEPS/sherpa-shared.tar.bz2" \
    'https://github.com/k2-fsa/sherpa-onnx/releases/download/v1.13.1/sherpa-onnx-v1.13.1-win-x64-shared-MD-Release-no-tts.tar.bz2'
  tar xjf "$DEPS/sherpa-shared.tar.bz2" -C "$DEPS/sherpa-shared"
fi
MODELS_SRC="${MODELS_SRC:-$ROOT/refs/model/assets/models/gigaam-v4}"
VAD_SRC="${VAD_SRC:-$ROOT/android/app/src/main/assets/silero_vad.onnx}"

# --- 5. сборка ---------------------------------------------------------------
( cd "$DESKTOP/src-tauri" && cargo xwin build --release --target "$TARGET" \
    --no-default-features --features gigaam-v4,custom-protocol )

# --- 6. раскладка портативного пакета ---------------------------------------
rm -rf "$OUT"
mkdir -p "$OUT/native/runtimes/win-x64/native" "$OUT/native/Models"
cp "$DESKTOP/target/$TARGET/release/govorun-desktop-host.exe" "$OUT/Vector Voice.exe"
cp "$DEPS/ort/runtimes/win-x64/native/onnxruntime.dll" \
   "$DEPS/ort/runtimes/win-x64/native/onnxruntime_providers_shared.dll" "$OUT/native/"
cp "$SHERPA/sherpa-onnx-c-api.dll" "$SHERPA/onnxruntime.dll" "$OUT/native/runtimes/win-x64/native/"
cp "$MODELS_SRC/encoder.int8.onnx" "$MODELS_SRC/decoder.onnx" "$MODELS_SRC/tokens.txt" "$OUT/native/Models/"
cp "$VAD_SRC" "$OUT/native/Models/silero_vad.onnx"
cp "$DESKTOP/THIRD_PARTY_LICENSES.txt" "$OUT/" 2>/dev/null || true

# --- 7. архив ----------------------------------------------------------------
( cd "$OUT/.." && rm -f vector-voice-win-x64.zip && zip -qr vector-voice-win-x64.zip windows )
sha256sum "$OUT/../vector-voice-win-x64.zip"
echo "готово: $OUT"
