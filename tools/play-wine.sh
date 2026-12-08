#!/bin/bash
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
server=$root/deps/wineserver/server/wineserver
wine_cmd="${WINE_BIN:-wine}"
wineserver_cmd="${WINESERVER_BIN:-wineserver}"
if [ -z "${PROTON_DIR:-}" ] && [ "${VICTORY_WINE_VIEW_TREE:-1}" != 0 ] && [ -x "$server" ]; then
  if [ "$("$wine_cmd" --version)" = "$(cat "$root/deps/wineserver/version" 2>/dev/null)" ]; then
    mount --bind "$server" "$(command -v wineserver)" || exit 1
  else
    echo "the system wine changed: run $root/setup.sh wine to get the patched wineserver back" >&2
  fi
fi
export WINESERVER="$wineserver_cmd"
trap 'timeout -k 1s 4s "$wineserver_cmd" -k >/dev/null 2>&1 || true' EXIT

if [ -n "${PROTON_DIR:-}" ] && [ -d "${WINEPREFIX:-}" ]; then
  if [ "${PROTON_ENABLE_WAYLAND:-1}" != 0 ] && [ -n "${WAYLAND_DISPLAY:-}" ]; then
    if ! grep -q '"Graphics"="wayland,x11"' "$WINEPREFIX/user.reg" 2>/dev/null; then
      "$wine_cmd" reg add 'HKCU\Software\Wine\Drivers' /v Graphics /d wayland,x11 /f >/dev/null 2>&1 || true
    fi
  elif [ "${PROTON_ENABLE_WAYLAND:-1}" = 0 ]; then
    if grep -q '"Graphics"="wayland,x11"' "$WINEPREFIX/user.reg" 2>/dev/null; then
      "$wine_cmd" reg delete 'HKCU\Software\Wine\Drivers' /v Graphics /f >/dev/null 2>&1 || true
    fi
  fi
fi

"$wine_cmd" "$@"