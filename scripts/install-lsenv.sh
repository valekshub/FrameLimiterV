#!/bin/bash
# install-lsenv.sh — Universal (arm64 + x86_64) FrameLimiterV installer/uninstaller for macOS .app bundles.
#
#   scripts/install-lsenv.sh install   "/path/Game.app" [FPS]
#   scripts/install-lsenv.sh uninstall "/path/Game.app"
#   scripts/install-lsenv.sh status    "/path/Game.app"
#   scripts/install-lsenv.sh clean
set -euo pipefail

MODE="${1:-}"

SELF="$(cd "$(dirname "$0")" && pwd)"
if [ -f "$SELF/fl_wrapper" ]; then
  WRAPPER_BIN="$SELF/fl_wrapper"
  DYLIB="$SELF/frame_limiter.dylib"
else
  WRAPPER_BIN="$SELF/../build/fl_wrapper"
  DYLIB="$SELF/../build/frame_limiter.dylib"
fi

STABLE_HOME="$HOME/.framelimiter"
STABLE_DYLIB="$STABLE_HOME/frame_limiter.dylib"
CTRL="$HOME/.framelimiter.fps"
BGCTRL="$HOME/.framelimiter.bgfps"
PB=/usr/libexec/PlistBuddy
LSREG=/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister

is_wrapper() { grep -aiq 'framelimiter' "$1" 2>/dev/null; }

DYLD_ENV_ENT="com.apple.security.cs.allow-dyld-environment-variables"
LIBVAL_ENT="com.apple.security.cs.disable-library-validation"

has_hardened_runtime() {
  codesign -d --verbose=2 "$1" 2>&1 | grep -E 'flags=[^ ]*runtime' >/dev/null
}

is_restricted_binary() {
  otool -l "$1" 2>/dev/null | grep '__RESTRICT' >/dev/null
}

has_supported_slice() {
  file "$1" 2>/dev/null | grep -Eq 'arm64|x86_64'
}

dump_entitlements() {
  codesign -d --entitlements - --xml "$1" > "$2" 2>/dev/null || true
  [ -s "$2" ] || plutil -create xml1 "$2"
}

ent_enabled() {
  [ "$("$PB" -c "Print :$2" "$1" 2>/dev/null)" = "true" ]
}

sanitize_entitlements() {
  local plist="$1" key
  for key in $(grep -o '<key>[^<]*</key>' "$plist" 2>/dev/null | sed 's/<[^>]*>//g'); do
    case "$key" in
      keychain-access-groups|application-identifier|com.apple.application-identifier|com.apple.developer.*|com.apple.private.*|com.apple.security.app-sandbox|com.apple.security.application-groups|com.apple.security.temporary-exception.*|aps-environment|beta-reports-active)
        "$PB" -c "Delete :$key" "$plist" >/dev/null 2>&1 || true
        ;;
    esac
  done
}

injection_allowed() {
  has_hardened_runtime "$1" || return 0
  local ent
  ent="$(mktemp -t framelimiter.probe)"
  dump_entitlements "$1" "$ent"
  local ok=1
  ent_enabled "$ent" "$DYLD_ENV_ENT" && ent_enabled "$ent" "$LIBVAL_ENT" && ok=0
  rm -f "$ent"
  return "$ok"
}

if [ "$MODE" = "clean" ]; then
  rm -f "$CTRL" "$BGCTRL" \
        "$HOME/.framelimiter.hud" \
        "$HOME/.framelimiter.status" "$HOME/.framelimiter.log"
  rm -f "$HOME"/.framelimiter.status.tmp.* 2>/dev/null || true
  rm -f "$STABLE_DYLIB"
  echo "cleaned shared dylib and runtime control files"
  exit 0
fi

APP="${2:-}"
FPS="${3:-60}"
[ -n "$MODE" ] && [ -n "$APP" ] || {
  echo "usage: $0 install|uninstall|status \"/path/Game.app\" [fps] | clean"
  exit 2
}
[ -d "$APP" ] || { echo "no such app bundle: $APP"; exit 1; }

PLIST="$APP/Contents/Info.plist"
EXE_NAME=$("$PB" -c "Print :CFBundleExecutable" "$PLIST")
EXE_PATH="$APP/Contents/MacOS/$EXE_NAME"
REAL_PATH="${EXE_PATH}.real"

resign_bundle() {
  if [ -f "$EXE_PATH" ]; then
    codesign --force --sign - --preserve-metadata=entitlements,flags "$EXE_PATH" 2>/dev/null || true
  fi
}

case "$MODE" in
  install)
    [ -f "$DYLIB" ] || { echo "dylib missing — run 'make build' first: $DYLIB"; exit 1; }
    [ -f "$WRAPPER_BIN" ] || { echo "wrapper missing — run 'make build' first: $WRAPPER_BIN"; exit 1; }

    # Auto-recuperación segura de .real si el ejecutable principal falta, está vacío o no es Mach-O
    if [ ! -s "$EXE_PATH" ] || ! file "$EXE_PATH" 2>/dev/null | grep -q 'Mach-O'; then
      if [ -s "$REAL_PATH" ] && file "$REAL_PATH" 2>/dev/null | grep -q 'Mach-O'; then
        rm -f "$EXE_PATH"
        mv -f "$REAL_PATH" "$EXE_PATH"
        echo "recovered original executable from ${EXE_NAME}.real"
      fi
    fi

    if ! is_wrapper "$EXE_PATH" && ! file "$EXE_PATH" 2>/dev/null | grep -q 'Mach-O'; then
      echo "refuse: $EXE_NAME is not a Mach-O binary"
      exit 1
    fi

    if is_wrapper "$EXE_PATH" && [ -f "$REAL_PATH" ]; then
      INJECT_TARGET="$REAL_PATH"
    else
      INJECT_TARGET="$EXE_PATH"
    fi

    if ! has_supported_slice "$INJECT_TARGET"; then
      echo "refuse: $EXE_NAME does not contain a supported macOS binary (arm64 or x86_64)"
      exit 1
    fi

    if is_restricted_binary "$INJECT_TARGET"; then
      echo "refuse: $EXE_NAME is a restricted binary (__RESTRICT)"
      exit 1
    fi

    NEEDS_RESIGN=0
    injection_allowed "$INJECT_TARGET" || NEEDS_RESIGN=1
    if [ "$NEEDS_RESIGN" -eq 1 ] && [ "${FRAMELIMITER_RESIGN:-0}" != "1" ]; then
      echo "refuse: $EXE_NAME requires re-signing (hardened runtime without DYLD entitlements)"
      exit 3
    fi

    MOVED_REAL=0
    WROTE_WRAPPER=0
    rollback() {
      rc=$?
      [ "$rc" -eq 0 ] && return
      if [ "$MOVED_REAL" -eq 1 ] && [ -f "$REAL_PATH" ]; then
        rm -f "$EXE_PATH"
        mv -f "$REAL_PATH" "$EXE_PATH"
        resign_bundle
        echo "install failed (rc=$rc) — restored original executable" >&2
      elif [ "$WROTE_WRAPPER" -eq 1 ] && [ -f "$REAL_PATH" ]; then
        rm -f "$EXE_PATH"
        cp -p "$REAL_PATH" "$EXE_PATH"
        resign_bundle
        echo "install failed (rc=$rc) — restored original executable" >&2
      fi
    }
    trap rollback EXIT

    mkdir -p "$STABLE_HOME"
    cp -f "$DYLIB" "$STABLE_DYLIB"
    codesign --force --sign - "$STABLE_DYLIB"

    if is_wrapper "$EXE_PATH"; then
      [ -f "$REAL_PATH" ] || { echo "ERROR: wrapper present but $REAL_PATH missing"; exit 1; }
    else
      mv -f "$EXE_PATH" "$REAL_PATH"
      MOVED_REAL=1
    fi

    if [ "$NEEDS_RESIGN" -eq 1 ]; then
      ENT_REAL="$(mktemp -t framelimiter.real.entitlements)"
      dump_entitlements "$REAL_PATH" "$ENT_REAL"
      sanitize_entitlements "$ENT_REAL"
      for key in "$DYLD_ENV_ENT" "$LIBVAL_ENT"; do
        "$PB" -c "Add :$key bool true" "$ENT_REAL" 2>/dev/null \
          || "$PB" -c "Set :$key true" "$ENT_REAL"
      done
      codesign --force --sign - --options runtime --entitlements "$ENT_REAL" "$REAL_PATH"
      rm -f "$ENT_REAL"
      injection_allowed "$REAL_PATH" || { echo "ERROR: re-signing failed to enable DYLD injection"; exit 1; }
    fi

    rm -f "$EXE_PATH"
    cp "$WRAPPER_BIN" "$EXE_PATH"
    chmod 755 "$EXE_PATH"
    WROTE_WRAPPER=1

    ENT="$(mktemp -t framelimiter.entitlements)"
    if codesign -d --entitlements - --xml "$REAL_PATH" > "$ENT" 2>/dev/null && [ -s "$ENT" ]; then
      sanitize_entitlements "$ENT"
      codesign --force --sign - --entitlements "$ENT" "$EXE_PATH"
    else
      codesign --force --sign - "$EXE_PATH"
    fi
    rm -f "$ENT"

    codesign -d "$EXE_PATH" >/dev/null 2>&1 \
      || { echo "WARNING: wrapper signature missing"; exit 1; }

    [ -f "$CTRL" ] || echo "$FPS" > "$CTRL"
    [ -f "$BGCTRL" ] || echo "10" > "$BGCTRL"

    trap - EXIT
    echo "installed: universal wrapper ready (target ${FPS} fps)"
    ;;

  uninstall)
    if is_wrapper "$EXE_PATH" && [ -f "$REAL_PATH" ]; then
      rm -f "$EXE_PATH"
      mv -f "$REAL_PATH" "$EXE_PATH"
      echo "restored original executable"
    elif [ -f "$REAL_PATH" ]; then
      rm -f "$REAL_PATH"
      echo "removed stale ${EXE_NAME}.real"
    else
      echo "not installed"
    fi
    ;;

  status)
    if is_wrapper "$EXE_PATH"; then
      echo "installed"
    else
      echo "not installed"
    fi
    ;;

  *)
    echo "unknown mode: $MODE"
    exit 2
    ;;
esac
