#!/usr/bin/env bash
# Диагностика «пропала кнопка»: печатает, что именно чинить.
PKG="ru.osmosy.vectorvoice"
say() { printf '%-28s %s\n' "$1" "$2"; }

SERVICES=$(adb shell settings get secure enabled_accessibility_services 2>/dev/null | tr -d '\r')
if echo "$SERVICES" | tr ':' '\n' | grep -qi "$PKG"; then
  say "сервис включён" "да"
else
  say "сервис включён" "НЕТ → Настройки → Специальные возможности → Vector Voice"
fi

OP=$(adb shell appops get "$PKG" ACCESS_RESTRICTED_SETTINGS 2>/dev/null | tr -d '\r')
case "$OP" in
  *allow*) say "ограниченные настройки" "разрешены" ;;
  *)       say "ограниченные настройки" "НЕТ → adb shell appops set $PKG ACCESS_RESTRICTED_SETTINGS allow" ;;
esac

if adb shell dumpsys deviceidle whitelist 2>/dev/null | grep -q "$PKG"; then
  say "батарея" "в белом списке"
else
  say "батарея" "НЕТ → Настройки → Батарея → Без ограничений"
fi

SHORTCUT=$(adb shell settings get secure accessibility_shortcut_target_service 2>/dev/null | tr -d '\r')
case "$SHORTCUT" in
  *"$PKG"*) say "быстрый запуск" "ВКЛЮЧЁН — выключить (он отключает сервис)" ;;
  *)        say "быстрый запуск" "не назначен — верно" ;;
esac

echo
echo "Vivo/Xiaomi: автозапуск + «Без ограничений» + закрепить в «Недавних»."
