# ultraunix

Run **ULTRAKILL** natively on Linux, without Wine or Proton.

ULTRAKILL is a Unity game built with the Mono scripting backend, and its
shaders already include OpenGL and Vulkan variants. That means the
Windows game data can run on Unity's own **Linux player** once a handful
of Windows-only pieces are swapped for their Linux counterparts. ultraunix
does that swap automatically, without changing a single file in your Steam
install.

- Native Linux player (OpenGL or Vulkan), no translation layer
- Steam works: achievements, leaderboards, Steam Cloud, overlay, playtime
- Discord Rich Presence works
- Saves are shared with the Proton version, so you can switch back and forth at any time
- Shows up in Steam as a compatibility tool, next to Proton
- One-command install and uninstall, no root, no compiler

## Install

```sh
git clone https://github.com/jakeayy/ultraunix.git
cd ultraunix
./install.sh
```

You need ULTRAKILL installed through Steam, plus `bash`, `python3`, `curl`
(or `wget`) and `tar`. Almost every desktop distro and SteamOS ships these
already. The installer downloads about 170 MB of Linux components once,
then:

1. **Restart Steam.**
2. Right-click ULTRAKILL → **Properties → Compatibility**.
3. Tick *Force the use of a specific Steam Play compatibility tool* and pick
   **UltraUnix (native ULTRAKILL)**.
4. Press **Play**.

You can also start the game outside Steam's library with `ultraunix`, or
from the **ULTRAKILL (native Linux)** menu entry. Steam must be running
either way.

## Uninstall

```sh
~/.local/share/ultraunix/app/uninstall.sh
```

This removes everything ultraunix added. Your game and saves are left
alone. Afterwards, set ULTRAKILL's compatibility tool back to Proton in
Steam.

## How it works

ultraunix keeps a separate game folder in `~/.local/share/ultraunix/game`
that is almost entirely symlinks into the Steam install. Only the
platform-specific parts are replaced:

| Windows part | Replaced with | Source |
| --- | --- | --- |
| `ULTRAKILL.exe`, `UnityPlayer.dll`, Mono runtime | Unity Linux player, same Unity version as the game | Unity's official download server |
| Mono class libraries (`mscorlib`, `System.*`) | Unix build of the same libraries | [BepInEx](https://github.com/BepInEx/BepInEx)'s Unity corlib archive |
| `steam_api64.dll` | `libsteam_api.so` from the exact same Steamworks SDK release | Facepunch.Steamworks repository |
| `Facepunch.Steamworks.Win64.dll` | Same assembly with callback structs repacked from 8 to 4 bytes, matching the Linux Steam ABI | patched locally (`lib/fprepack.py`) |
| `discord_game_sdk.dll` | `discord_game_sdk.so`, same SDK version (2.5.6) | Discord's SDK download |
| `MaskedOcclusionCullingNative.dll` | Linux build of Intel's Masked Occlusion Culling with the same C API | `native/` (built from source, shipped prebuilt) |
| Stockfish (chess engine) | Official Stockfish 16 Linux build | Stockfish GitHub releases |
| Addressables `catalog.json` | Same catalog with `\` path separators turned into `/` | generated locally |
| Cybergrind editor | The native Linux build the game already ships | the game itself |

Every download is pinned by SHA-256. When the game updates, ultraunix
notices on the next launch and rebuilds what changed. If an update needs
a component it doesn't know yet, it tells you instead of guessing.

`Saves`, `Preferences`, `Cybergrind` and `Palettes` link straight to the
Steam folder, so Steam Cloud and the Proton version see the same data.

## Options

```sh
ultraunix status                 # what was found and prepared
ultraunix setup                  # re-download / rebuild the runtime now
ULTRAUNIX_GFX=vulkan ultraunix   # force Vulkan (or: glcore)
```

In Steam you can set these in ULTRAKILL's launch options, for example
`ULTRAUNIX_GFX=vulkan %command%`.

Other environment variables: `ULTRAUNIX_GAME_DIR` (use a specific
ULTRAKILL folder) and `ULTRAUNIX_HOME` (where ultraunix keeps its data).

## Troubleshooting

- **Game log:** `~/.config/unity3d/Hakita/ULTRAKILL/Player.log`
- **Launcher log, when started from Steam:** `~/.local/share/ultraunix/last-run.log`
- **"UltraUnix" missing from the Compatibility list:** fully restart Steam
  (Steam → Exit, then open it again).
- **Wayland:** Unity 2022 renders through XWayland. That is normal and needs
  no setup.
- **Flatpak Steam:** the installer adds a copy inside the Flatpak sandbox.
  This setup is supported but less tested than native Steam.

## Status

Tested on Fedora 45 (KDE Plasma, Wayland, AMD Radeon/Mesa) with ULTRAKILL
built on Unity 2022.3.29f1, using native Steam and OpenGL.

| | |
| --- | --- |
| Rendering and gameplay | ✅ works, runs smoothly |
| Launching from Steam through the compatibility tool | ✅ works |
| Steam overlay, achievements, stats and leaderboards | ✅ works |
| Steam Cloud (saves shared with Proton) | ✅ works |
| Discord Rich Presence | ✅ works |
| Cutscene videos (VP8 WebM) | expected to work, not yet tested |
| Chess (Stockfish) and Cybergrind pattern editor | expected to work, not yet tested |
| Vulkan (`ULTRAUNIX_GFX=vulkan`) | not yet tested |
| Flatpak Steam | not yet tested |

Reports from other distros and GPUs are welcome. Please open an issue and
attach `Player.log` and `last-run.log`.

## Legal

ultraunix contains no game files, and none of Unity's, Valve's or
Discord's binaries. Everything is downloaded from its original source on
your machine, and you need your own copy of ULTRAKILL. This project is not
affiliated with or endorsed by New Blood Interactive, Hakita, Unity
Technologies, Valve or Discord.

The ultraunix code is MIT-licensed (see `LICENSE`). The prebuilt
occlusion-culling library contains Intel's Masked Occlusion Culling,
licensed under Apache-2.0 (see `native/LICENSE-MaskedOcclusionCulling.txt`).
