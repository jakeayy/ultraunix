#!/usr/bin/env bash
# Install ultraunix for the current user. No root needed; nothing outside
# your home directory is touched, and the Steam game files are never changed.
#
#   ./install.sh              install and download the Linux runtime
#   ./install.sh --no-setup   install only; the runtime downloads on first launch
set -euo pipefail

SRC=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
UU_HOME=${ULTRAUNIX_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/ultraunix}
BIN_DIR=$HOME/.local/bin
APPS_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/applications
FLATPAK_STEAM=$HOME/.var/app/com.valvesoftware.Steam
TOOL_NAME=ultraunix
DO_SETUP=1

for a in "$@"; do
    case "$a" in
        --no-setup) DO_SETUP=0 ;;
        -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

if [ -t 1 ]; then B=$'\e[1m'; G=$'\e[32m'; R=$'\e[31m'; Y=$'\e[33m'; N=$'\e[0m'; else B=; G=; R=; Y=; N=; fi
say() { printf '%s==>%s %s\n' "$B" "$N" "$*"; }
die() { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }

[ "$(id -u)" != 0 ] || die "do not run this as root; ultraunix installs per user"
[ "$(uname -s)" = Linux ] || die "ultraunix only runs on Linux"
[ "$(uname -m)" = x86_64 ] || die "ULTRAKILL needs an x86_64 CPU (found $(uname -m))"

# --- dependencies -------------------------------------------------------------
missing=()
command -v python3 >/dev/null || missing+=(python3)
command -v tar >/dev/null || missing+=(tar)
command -v sha256sum >/dev/null || missing+=("coreutils (sha256sum)")
command -v curl >/dev/null || command -v wget >/dev/null || missing+=(curl)
if [ ${#missing[@]} -gt 0 ]; then
    echo "${R}Missing:${N} ${missing[*]}"
    echo "Install them with your package manager, for example:"
    echo "  Debian/Ubuntu/Mint:  sudo apt install python3 curl tar"
    echo "  Fedora:              sudo dnf install python3 curl tar"
    echo "  Arch/SteamOS:        sudo pacman -S python curl tar"
    echo "  openSUSE:            sudo zypper install python3 curl tar"
    exit 1
fi

# --- copy the app ----------------------------------------------------------------
install_app() { # dest-home
    local home=$1 app=$1/app
    mkdir -p "$home"
    rm -rf "$app.new"
    mkdir -p "$app.new/lib" "$app.new/native/prebuilt"
    install -m 755 "$SRC/ultraunix" "$app.new/ultraunix"
    install -m 755 "$SRC/uninstall.sh" "$app.new/uninstall.sh"
    install -m 644 "$SRC"/lib/*.sh "$app.new/lib/"
    install -m 755 "$SRC"/lib/*.py "$app.new/lib/"
    install -m 755 "$SRC/native/prebuilt/libMaskedOcclusionCullingNative.so" "$app.new/native/prebuilt/"
    install -m 644 "$SRC/LICENSE" "$SRC/native/LICENSE-MaskedOcclusionCulling.txt" "$app.new/"
    rm -rf "$app"; mv "$app.new" "$app"
}

# --- Steam compatibility tool ------------------------------------------------------
install_compat_tool() { # steam-root ultraunix-home
    local root=$1 home=$2 dir=$1/compatibilitytools.d/$TOOL_NAME
    mkdir -p "$dir"
    cat > "$dir/compatibilitytool.vdf" <<'EOF'
"compatibilitytools"
{
  "compat_tools"
  {
    "ultraunix"
    {
      "install_path" "."
      "display_name" "UltraUnix (native ULTRAKILL)"
      "from_oslist" "windows"
      "to_oslist" "linux"
    }
  }
}
EOF
    cat > "$dir/toolmanifest.vdf" <<'EOF'
"manifest"
{
  "version" "2"
  "commandline" "/ultraunix-compat %verb%"
}
EOF
    cat > "$dir/ultraunix-compat" <<EOF
#!/bin/sh
# Steam calls: ultraunix-compat <verb> /path/to/ULTRAKILL.exe [args]
verb=\$1; [ \$# -gt 0 ] && shift
case "\$verb" in
    run|waitforexitandrun)
        export ULTRAUNIX_HOME='$home'
        log='$home/last-run.log'
        if [ -f "\$log" ]; then tail -n 2000 "\$log" > "\$log.tmp" 2>/dev/null && mv "\$log.tmp" "\$log"; fi
        printf '\n===== %s  verb=%s  pid=%s ppid=%s =====\n' "\$(date '+%F %T')" "\$verb" "\$\$" "\$PPID" >> "\$log"
        exec '$home/app/ultraunix' steam "\$@" >> "\$log" 2>&1 ;;
    getcompatpath|getnativepath)
        printf '%s\n' "\$@" ;;
esac
exit 0
EOF
    chmod 755 "$dir/ultraunix-compat"
    echo "installed by ultraunix" > "$dir/.ultraunix"
}

say "installing to $UU_HOME"
install_app "$UU_HOME"

steam_found=0
for root in "$HOME/.local/share/Steam" "$HOME/.steam/root" "$HOME/.steam/steam"; do
    if [ -d "$root/steamapps" ]; then
        root=$(readlink -f "$root")
        case " ${done_roots:-} " in *" $root "*) continue ;; esac
        done_roots="${done_roots:-} $root"
        install_compat_tool "$root" "$UU_HOME"
        say "Steam compatibility tool added to $root/compatibilitytools.d"
        steam_found=1
    fi
done

# Flatpak Steam can only see its own sandbox directory, so it gets a copy there.
if [ -d "$FLATPAK_STEAM/.local/share/Steam/steamapps" ]; then
    fp_home=$FLATPAK_STEAM/data/ultraunix
    install_app "$fp_home"
    install_compat_tool "$FLATPAK_STEAM/.local/share/Steam" "$fp_home"
    say "Steam compatibility tool added for Flatpak Steam"
    steam_found=1
fi
[ "$steam_found" = 1 ] || printf '%swarning:%s no Steam installation found; only the ultraunix command was installed\n' "$Y" "$N"

# --- command and menu entry ------------------------------------------------------
mkdir -p "$BIN_DIR"
ln -sfn "$UU_HOME/app/ultraunix" "$BIN_DIR/ultraunix"
mkdir -p "$APPS_DIR"
cat > "$APPS_DIR/ultraunix-ultrakill.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=ULTRAKILL (native Linux)
Comment=Run ULTRAKILL natively with ultraunix (Steam must be running)
Exec="$UU_HOME/app/ultraunix" run
Icon=steam_icon_1229490
Terminal=false
Categories=Game;
EOF
command -v update-desktop-database >/dev/null && update-desktop-database -q "$APPS_DIR" 2>/dev/null || true

# --- download runtime ------------------------------------------------------------
if [ "$DO_SETUP" = 1 ]; then
    say "preparing the Linux runtime (about 170 MB download, once)"
    if ! ULTRAUNIX_HOME=$UU_HOME "$UU_HOME/app/ultraunix" setup; then
        printf '%swarning:%s setup did not finish; it will be retried on first launch\n' "$Y" "$N"
    elif [ -n "${fp_home:-}" ]; then
        cp -a "$UU_HOME/runtime" "$fp_home/" 2>/dev/null || true
        ULTRAUNIX_HOME=$fp_home "$fp_home/app/ultraunix" setup || true
    fi
fi

cat <<EOF

${G}${B}ultraunix is installed.${N}

Play through Steam (recommended):
  1. Restart Steam so it picks up the new compatibility tool.
  2. Right-click ULTRAKILL > Properties > Compatibility.
  3. Tick "Force the use of a specific Steam Play compatibility tool"
     and choose "${B}UltraUnix (native ULTRAKILL)${N}".
  4. Press Play. Saves, achievements, leaderboards, Steam Cloud and
     Discord Rich Presence all keep working.

Or, with Steam already running, start it directly:
  ultraunix                      (or "ULTRAKILL (native Linux)" in your app menu)

Uninstall any time with:  $UU_HOME/app/uninstall.sh
EOF
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) echo; echo "${Y}note:${N} $BIN_DIR is not in your PATH, so use $UU_HOME/app/ultraunix" ;; esac
