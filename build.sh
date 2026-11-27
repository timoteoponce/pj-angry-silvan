#!/usr/bin/env bash
# Angry Silvan - one script to set up, run, test, export and install the game (Linux x86_64).
#   ./build.sh setup && ./build.sh run
set -euo pipefail

cd "$(dirname "$0")"
ROOT="$(pwd)"
GODOT_VERSION="4.7.2"
BUILD_DIR="$ROOT/build"
APP="pj-angry-silvan"

c_bold=$'\e[1m'; c_y=$'\e[33m'; c_g=$'\e[32m'; c_r=$'\e[31m'; c_0=$'\e[0m'
say()  { echo "${c_bold}${c_y}[angry-silvan]${c_0} $*"; }
ok()   { echo "${c_bold}${c_g}[ok]${c_0} $*"; }
die()  { echo "${c_bold}${c_r}[error]${c_0} $*" >&2; exit 1; }

godot() {
  if command -v mise >/dev/null 2>&1; then
    mise exec -- godot "$@"
  elif command -v godot >/dev/null 2>&1; then
    command godot "$@"
  else
    die "Godot not found. Install mise (https://mise.jdx.dev) and run: ./build.sh setup"
  fi
}

cmd_setup() {
  say "Installing tools with mise (Godot $GODOT_VERSION)..."
  command -v mise >/dev/null 2>&1 || die "mise is required: https://mise.jdx.dev"
  mise trust -q "$ROOT/mise.toml" 2>/dev/null || true
  mise install
  cmd_import
  ok "Setup complete. Run: ./build.sh run"
}

cmd_import() {
  say "Importing project..."
  godot --headless --path "$ROOT" --import >/dev/null 2>&1 || godot --headless --path "$ROOT" --editor --quit >/dev/null 2>&1 || true
  ok "Imported"
}

cmd_run() {
  [ -d "$ROOT/.godot" ] || cmd_import
  say "Starting Angry Silvan!  Drag with the mouse, or aim with arrows/WASD/stick + Space/Enter/Cross.  F11 fullscreen"
  godot --path "$ROOT" "$@"
}

cmd_editor() {
  godot --path "$ROOT" --editor "$@"
}

_run_check() {
  local name="$1"; shift
  local expect="$1"; shift
  local out
  out=$(timeout 900 godot --headless --path "$ROOT" --fixed-fps 60 "$@" 2>&1 || true)
  echo "== $name" >> "$CHECK_LOG"; echo "$out" >> "$CHECK_LOG"
  if echo "$out" | grep -q "SCRIPT ERROR\|^ERROR:"; then
    echo "$out" | grep -A4 "SCRIPT ERROR\|^ERROR:" | head -30
    die "$name: errors (full log: $CHECK_LOG)"
  fi
  if [ -n "$expect" ] && ! echo "$out" | grep -q "$expect"; then
    echo "$out" | tail -20
    die "$name: did not complete (full log: $CHECK_LOG)"
  fi
  ok "$name"
}

# Smoke test: loads every screen, drives the menus with a simulated gamepad and plays every
# level on autopilot (aiming + bird powers). Fails on any script/runtime error.
cmd_check() {
  cmd_import
  mkdir -p "$BUILD_DIR"
  CHECK_LOG="$BUILD_DIR/check.log"
  : > "$CHECK_LOG"
  for sc in title levels; do
    _run_check "screen: $sc" "" --quit-after 30 -- --screen "$sc"
  done
  _run_check "audio synthesis" "AUDIO OK" -- --audio-test
  _run_check "gamepad + keyboard input" "INPUT TEST OK" -- --input-test
  _run_check "autopilot plays every level" "AUTOTEST OK" -- --autotest
  grep "^LEVEL" "$CHECK_LOG" || true
  ok "All checks passed"
}

cmd_export() {
  [ -d "$ROOT/.godot" ] || cmd_import
  local tdir="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"
  if [ ! -f "$tdir/linux_release.x86_64" ]; then
    say "Downloading Godot $GODOT_VERSION export templates (~1 GB, one time)..."
    local tmp; tmp="$(mktemp -d)"
    curl -L --fail -o "$tmp/templates.tpz" \
      "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_export_templates.tpz"
    mkdir -p "$tdir"
    unzip -q -o "$tmp/templates.tpz" -d "$tmp"
    cp -r "$tmp/templates/." "$tdir/"
    rm -rf "${tmp:?}"
  fi
  mkdir -p "$BUILD_DIR"
  say "Exporting Linux build..."
  godot --headless --path "$ROOT" --export-release "Linux" "$BUILD_DIR/$APP.x86_64"
  [ -f "$BUILD_DIR/$APP.x86_64" ] || die "Export failed"
  ok "Built $BUILD_DIR/$APP.x86_64"
}

# Installs for the current user only (no sudo): binary, launcher on PATH, app-menu entry, icon.
APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP"
BIN_LINK="$HOME/.local/bin/$APP"
DESKTOP_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/applications/$APP.desktop"
ICON_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/$APP.svg"

cmd_install() {
  cmd_export
  say "Installing for $USER into ~/.local ..."
  mkdir -p "$APP_DIR" "$(dirname "$BIN_LINK")" "$(dirname "$DESKTOP_FILE")" "$(dirname "$ICON_FILE")"
  install -m 755 "$BUILD_DIR/$APP.x86_64" "$APP_DIR/$APP.x86_64"
  install -m 644 "$ROOT/icon.svg" "$ICON_FILE"
  ln -sf "$APP_DIR/$APP.x86_64" "$BIN_LINK"
  cat > "$DESKTOP_FILE" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Angry Silvan
GenericName=Slingshot Physics Game
Comment=Fling Silvan, Ulises and Emilia at the Grumblebugs' wobbly forts
Exec=$APP_DIR/$APP.x86_64
Icon=$APP
Terminal=false
Categories=Game;ArcadeGame;
Keywords=slingshot;birds;physics;kids;
DESKTOP
  command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q "$(dirname "$DESKTOP_FILE")" || true
  command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor" 2>/dev/null || true
  ok "Installed! Start it from your app menu (Angry Silvan) or run: $APP"
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) say "Note: ~/.local/bin is not on your PATH; use the app menu or $APP_DIR/$APP.x86_64" ;; esac
}

cmd_uninstall() {
  rm -f "$BIN_LINK" "$DESKTOP_FILE" "$ICON_FILE" "$APP_DIR/$APP.x86_64"
  rmdir "$APP_DIR" 2>/dev/null || true
  ok "Uninstalled"
}

cmd_clean() {
  rm -rf "$ROOT/.godot" "$BUILD_DIR"
  ok "Cleaned"
}

usage() {
  cat <<USAGE
${c_bold}Angry Silvan build script${c_0}

  ./build.sh run          Play (default). Extra args go to Godot, e.g. ./build.sh run -- --level 3
  ./build.sh setup        Install Godot via mise and import the project
  ./build.sh editor       Open the Godot editor
  ./build.sh check        Headless smoke test: screens, audio, input, every level on autopilot
  ./build.sh export       Build a standalone Linux executable into build/
  ./build.sh install      Export and install for this user (~/.local: app menu + '$APP' command)
  ./build.sh uninstall    Remove the user install
  ./build.sh clean        Remove caches and build output
USAGE
}

case "${1:-run}" in
  setup) cmd_setup ;;
  run) shift || true; cmd_run "$@" ;;
  editor) shift; cmd_editor "$@" ;;
  check) cmd_check ;;
  export) cmd_export ;;
  install) cmd_install ;;
  uninstall) cmd_uninstall ;;
  clean) cmd_clean ;;
  import) cmd_import ;;
  -h|--help|help) usage ;;
  *) usage; exit 1 ;;
esac
