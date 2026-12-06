#!/usr/bin/env bash
# Тулчейн Vector Voice. Подключать: source scripts/env.sh
export JAVA_HOME="$HOME/.local/jdk17"
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$HOME/.cargo/bin:$PATH"

check() {
  printf '%-14s %s\n' "$1" "$2"
  "$@" >/dev/null 2>&1 || echo "  ^^ ОТСУТСТВУЕТ"
}
