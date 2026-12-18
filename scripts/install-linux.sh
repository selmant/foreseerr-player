#!/usr/bin/env bash
# Adds a built app to the desktop's menu.
#
#   scripts/install-linux.sh [bundle-dir]   install (default: the app next to
#                                           this script, else dist/bundle)
#   scripts/install-linux.sh --uninstall    remove the entry
#
#   --profile <name> [--name <title>]   a second entry that runs the app as
#       profile <name> (FORESEERR_PLAYER_PROFILE): its own window, sign-ins
#       and settings, for another Foreseerr. Give it before the other
#       arguments; --uninstall then removes that entry.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
app_id=org.foreseerr.player
name=Foreseerr
run=
while [ $# -gt 0 ]; do
  case $1 in
    --profile)
      case ${2:-} in
        "" | *[!A-Za-z0-9_-]*) echo "--profile takes letters, digits, - and _" >&2; exit 2 ;;
      esac
      app_id=$app_id.$2
      name="Foreseerr ($2)"
      run="env FORESEERR_PLAYER_PROFILE=$2 "
      shift 2
      ;;
    --name)
      [ -n "${2:-}" ] || { echo "--name takes a title" >&2; exit 2; }
      name=$2
      shift 2
      ;;
    *) break ;;
  esac
done
apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
entry="$apps/$app_id.desktop"

if [ "${1:-}" = "--uninstall" ]; then
  rm -f "$entry"
  update-desktop-database "$apps" 2>/dev/null || true
  echo "removed $entry"
  exit 0
fi

here=$(cd "$(dirname "$0")" && pwd)
default="$root/dist/bundle"
[ -x "$here/foreseerr-player" ] && default=$here
bundle=$(cd "${1:-$default}" && pwd)
binary="$bundle/foreseerr-player"
[ -x "$binary" ] || { echo "no player at $binary; build it first" >&2; exit 1; }
# Exec takes the path as is: no quotes, so no spaces either.
case "$binary" in *[[:space:]]*)
  echo "the app's path has a space: $binary" >&2; exit 1;;
esac

mkdir -p "$apps"
cat > "$entry" <<EOF
[Desktop Entry]
Type=Application
Name=$name
Comment=Foreseerr, with its own player
Exec=$run$binary
Icon=$bundle/foreseerr.png
Categories=AudioVideo;Video;
Terminal=false
StartupWMClass=$app_id
EOF
update-desktop-database "$apps" 2>/dev/null || true
echo "installed $entry"
