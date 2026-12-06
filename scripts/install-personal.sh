#!/usr/bin/env bash
# Личная установка Vector Voice: adb install + все разрешения одним прогоном.
set -euo pipefail
PKG="ru.osmosy.vectorvoice"
APK="${1:?usage: install-personal.sh <apk>}"

adb install -r -d "$APK"
adb shell appops set "$PKG" ACCESS_RESTRICTED_SETTINGS allow
adb shell cmd deviceidle whitelist "+$PKG" || true

echo
echo "Сервис в списке специальных возможностей:"
adb shell settings get secure enabled_accessibility_services | tr ':' '\n' | grep -i "$PKG" || \
  echo "  НЕТ — включите вручную: Настройки → Специальные возможности → Vector Voice"
echo
echo "Дальше: не включать «Быстрый запуск», батарея → «Без ограничений», автозапуск (Vivo/Xiaomi)."
