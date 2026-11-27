#!/usr/bin/env bash
# Remove ultraunix. Your ULTRAKILL install, saves and settings in the Steam
# folder are never touched.
#
#   ./uninstall.sh          remove everything ultraunix installed
#   ./uninstall.sh --yes    do not ask for confirmation
set -euo pipefail

UU_HOME=${ULTRAUNIX_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/ultraunix}
FP_HOME=$HOME/.var/app/com.valvesoftware.Steam/data/ultraunix
APPS_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/applications
YES=0
for a in "$@"; do
    case "$a" in
        -y|--yes) YES=1 ;;
        -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

say() { printf '==> %s\n' "$*"; }

if [ "$YES" != 1 ] && [ -t 0 ]; then
    printf 'Remove ultraunix (runtime, Steam compatibility tool and menu entry)? [y/N] '
    read -r reply
    case "$reply" in y|Y|yes|YES) ;; *) echo "aborted"; exit 1 ;; esac
fi

# Move anything the game wrote into the ultraunix game folder (rather than
# through a link) back into the Steam folder before deleting it.
rescue_layout() { # ultraunix-home
    local home=$1 layout=$1/game game e b
    [ -d "$layout" ] && [ -f "$home/state/gamedir" ] || return 0
    game=$(cat "$home/state/gamedir")
    [ -d "$game" ] || return 0
    for e in "$layout"/*; do
        [ -e "$e" ] && [ ! -L "$e" ] || continue
        b=${e##*/}
        case "$b" in ULTRAKILL.x86_64|ULTRAKILL_Data|steam_appid.txt|UnityPlayer.so) continue ;; esac
        if [ ! -e "$game/$b" ]; then
            mv "$e" "$game/$b" && say "moved $b back to $game"
        else
            mv "$e" "$game/$b.ultraunix-$(date +%s)" && say "kept $b as $game/$b.ultraunix-*"
        fi
    done
}

remove_home() { # dir
    local home=$1
    [ -d "$home" ] || return 0
    case "$home" in ""|/|"$HOME"|"$HOME/") echo "refusing to delete $home" >&2; return 1 ;; esac
    [ -d "$home/app" ] || [ -d "$home/runtime" ] || [ -d "$home/state" ] ||
        { echo "$home does not look like an ultraunix folder; leaving it" >&2; return 0; }
    rescue_layout "$home"
    rm -rf -- "$home"
    say "removed $home"
}

for root in "$HOME/.local/share/Steam" "$HOME/.steam/root" "$HOME/.steam/steam" \
            "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
    dir=$root/compatibilitytools.d/ultraunix
    if [ -f "$dir/.ultraunix" ]; then
        rm -rf -- "$dir"
        say "removed Steam compatibility tool from $root"
    fi
done

link=$HOME/.local/bin/ultraunix
if [ -L "$link" ] && [ "$(readlink "$link")" = "$UU_HOME/app/ultraunix" ]; then
    rm -f -- "$link"; say "removed $link"
fi
if [ -f "$APPS_DIR/ultraunix-ultrakill.desktop" ]; then
    rm -f -- "$APPS_DIR/ultraunix-ultrakill.desktop"; say "removed menu entry"
fi

remove_home "$FP_HOME"
remove_home "$UU_HOME"

cat <<'EOF'

ultraunix has been removed. Your game files and saves were not touched.
If ULTRAKILL was set to use "UltraUnix" in Steam, switch it back:
  Right-click ULTRAKILL > Properties > Compatibility > choose a Proton version
  (or untick the "Force the use..." box).
EOF
