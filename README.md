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
- BepInEx mods work, including mod-manager profiles (r2modman)
- Saves are shared with the Proton version, so you can switch back and forth at any time
- Shows up in Steam as a compatibility tool, next to Proton
- One-command install and uninstall, no root, no compiler

## Contents

- [Install](#install)
- [Mods (BepInEx)](#mods-bepinex)
  - [With a mod manager (r2modman)](#with-a-mod-manager-r2modman)
  - [Manual install](#manual-install)
  - [Turning mods off](#turning-mods-off)
  - [Mod compatibility](#mod-compatibility)
- [Uninstall](#uninstall)
- [Options](#options)
- [How it works](#how-it-works)
- [Troubleshooting](#troubleshooting)
- [Status](#status)
- [Legal](#legal)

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

## Mods (BepInEx)

ULTRAKILL mods are BepInEx plugins written in C#. They aren't tied to
Windows, so the same mods you'd use under Proton work natively. Only
BepInEx's small loader (`winhttp.dll`) is Windows-specific. ultraunix
replaces it with BepInEx's official Linux loader, and downloads that loader
automatically the first time it sees mods.

You don't need the Linux version of BepInEx: the normal Windows BepInEx /
BepInExPack from Thunderstore works as-is.

### With a mod manager (r2modman)

1. Set ULTRAKILL to **UltraUnix** in Steam, as in [Install](#install).
2. Install [r2modman](https://github.com/ebkr/r2modmanPlus) (AppImage,
   Flatpak or your distro's package) and select **ULTRAKILL**.
3. Create a profile and install mods as usual. BepInExPack gets installed
   automatically.
4. Click **Start modded**. r2modman starts the game through Steam and tells
   it where the profile's BepInEx is, and ultraunix loads it from there.
   **Start vanilla** starts the game without mods.

If r2modman asks you to add `WINEDLLOVERRIDES="winhttp=n,b" %command%` to
the launch options, you don't need it with UltraUnix. Leaving it there does
no harm.

### Manual install

1. In Steam, right-click ULTRAKILL → **Manage → Browse local files**.
2. Download BepInEx 5 for Windows (x64) from the
   [BepInEx releases](https://github.com/BepInEx/BepInEx/releases), for
   example `BepInEx_win_x64_5.4.23.5.zip`. Alternatively, use
   **BepInExPack** from
   [Thunderstore](https://thunderstore.io/c/ultrakill/p/BepInEx/BepInExPack/)
   and take the files from its `BepInExPack` folder.
3. Extract it into the ULTRAKILL folder, so that `BepInEx/`,
   `doorstop_config.ini` and `winhttp.dll` sit next to `ULTRAKILL.exe`.
4. Start the game once. BepInEx creates its folders and configs.
5. Put mods (their `.dll` files or folders) into `BepInEx/plugins/` and
   start the game again.

Check that ultraunix sees it:

```sh
$ ultraunix status
...
mods:      BepInEx 5.4.23.5 installed in the game folder (loads on launch)
```

Because the files live in the game folder, the same install also works if
you switch back to Proton.

### Turning mods off

- **For one launch:** set ULTRAKILL's Steam launch options to
  `ULTRAUNIX_MODS=0 %command%`, or run `ULTRAUNIX_MODS=0 ultraunix`.
- **Manual install:** set `enabled = false` in `doorstop_config.ini`, or
  delete the BepInEx files.
- **r2modman:** use **Start vanilla**.

### Mod compatibility

| Kind of mod | On Linux |
| --- | --- |
| Normal C# / Harmony plugins (most ULTRAKILL mods) | ✅ work unchanged |
| BepInEx configs, Configuration Manager (F1) | ✅ work |
| Mods that ship Windows native `.dll` libraries (rare, e.g. some audio/video mods) | ❌ need a Linux build from the mod author |
| Mods that hard-code Windows paths (`C:\…` or `\` separators) | ⚠️ may fail to find their files |

BepInEx's own log is in `BepInEx/LogOutput.log`, either in the game folder
or in your r2modman profile folder. It's the first place to look when a mod
doesn't load.

## Uninstall

```sh
~/.local/share/ultraunix/app/uninstall.sh
```

This removes everything ultraunix added. Your game, saves and mods are left
alone. Afterwards, set ULTRAKILL's compatibility tool back to Proton in
Steam.

## Options

```sh
ultraunix status                 # what was found and prepared
ultraunix setup                  # re-download / rebuild the runtime now
ULTRAUNIX_GFX=vulkan ultraunix   # force Vulkan (or: glcore)
ULTRAUNIX_MODS=0 ultraunix       # start without mods
```

In Steam you can set these in ULTRAKILL's launch options, for example
`ULTRAUNIX_GFX=vulkan %command%`.

Other environment variables: `ULTRAUNIX_GAME_DIR` (use a specific
ULTRAKILL folder) and `ULTRAUNIX_HOME` (where ultraunix keeps its data).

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
| BepInEx loader `winhttp.dll` (only with mods) | BepInEx's Linux Doorstop loader (`libdoorstop.so`), matched to your BepInEx version | BepInEx GitHub releases |

Every download is pinned by SHA-256. When the game updates, ultraunix
notices on the next launch and rebuilds what changed. If an update needs
a component it doesn't know yet, it tells you instead of guessing.

`Saves`, `Preferences`, `Cybergrind`, `Palettes` and `BepInEx` link
straight to the Steam folder, so Steam Cloud and the Proton version see the
same data.

## Troubleshooting

- **Game log:** `~/.config/unity3d/Hakita/ULTRAKILL/Player.log`
- **Launcher log, when started from Steam:** `~/.local/share/ultraunix/last-run.log`
  shows which mods and loader were used for each launch.
- **Mod log:** `BepInEx/LogOutput.log` (game folder or r2modman profile)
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
| BepInEx 5.4.23 (Doorstop 4) via mod-manager launch options | ✅ works, plugins load |
| BepInEx 5.4.21 (Doorstop 3) installed in the game folder | ✅ works, plugins load |
| The r2modman app itself (end to end) | expected to work, not yet tested |
| Cutscene videos (VP8 WebM) | expected to work, not yet tested |
| Chess (Stockfish) and Cybergrind pattern editor | expected to work, not yet tested |
| Vulkan (`ULTRAUNIX_GFX=vulkan`) | not yet tested |
| Flatpak Steam | not yet tested |

Reports from other distros, GPUs and mod setups are welcome. Please open
an issue and attach `Player.log` and `last-run.log`, plus
`BepInEx/LogOutput.log` for mod problems.

## Legal

ultraunix contains no game files, and none of Unity's, Valve's, Discord's
or BepInEx's binaries. Everything is downloaded from its original source
on your machine, and you need your own copy of ULTRAKILL. This project is
not affiliated with or endorsed by New Blood Interactive, Hakita, Unity
Technologies, Valve, Discord or the BepInEx project.

The ultraunix code is MIT-licensed (see `LICENSE`). The prebuilt
occlusion-culling library contains Intel's Masked Occlusion Culling,
licensed under Apache-2.0 (see `native/LICENSE-MaskedOcclusionCulling.txt`).
