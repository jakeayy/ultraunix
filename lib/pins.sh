# shellcheck shell=bash
# Known-good upstream components, verified by SHA-256.
# When the game updates to something not listed here, ultraunix still tries
# to set it up but warns that the download could not be verified.

APPID=1229490

# Unity "Linux Build Support (Mono)" module, as shipped for the macOS editor.
# Key: Unity version. Value: sha256 of the .pkg
declare -A UNITY_PKG_SHA256=(
    [2022.3.29f1]=d201cb96b1a67c8e3d9581b5552dd1ca44ab9425a8af99dcea331dfae2cd5578
)

# Unix flavour of Unity's Mono class libraries (mscorlib, System.*), hosted
# by the BepInEx project. Key: Unity version without the "fN" suffix.
declare -A CORLIBS_SHA256=(
    [2022.3.29]=99226a3dec4d991d83f945f977e5ca45385e81910d244928410384bed4b310df
)

# Steamworks: match the game's steam_api64.dll (git blob id) to the
# Facepunch.Steamworks commit that shipped it, then use the linux64
# libsteam_api.so from that same commit.
# Value: "<facepunch commit> <sha256 of libsteam_api.so>"
declare -A STEAM_REDIST=(
    [2b42812096e86e8c1db29ad4dbbc14eef2069fdf]="8a5f229a2f0750891fd73eab464bf3045dbe2055 f2bdc356e6fdef0cf1bb51e0a71152f26446b7bcb8e2182fcd8c070aa50c3c7a"
)

# Discord Game SDK: sha256 of the game's discord_game_sdk.dll ->
# "<sdk version> <sha256 of discord_game_sdk.zip>"
declare -A DISCORD_SDK=(
    [527768710ddb0953fce5eb1700c2566b6451135d76f1d0610b63907cd5ba94c5]="2.5.6 426eb5fa70647d884f461c63825b63668349efb4bc68a16e70bc4a24e119b92e"
)

# Stockfish (the in-game chess engine). The game ships Stockfish 16.
STOCKFISH_URL=https://github.com/official-stockfish/Stockfish/releases/download/sf_16/stockfish-ubuntu-x86-64.tar
STOCKFISH_SHA256=efca1c60ec11fd9628425f3ee40644ad1618535ddf881c16385a86f7fc9e0983

# BepInEx's native loader ("Doorstop") for Linux, used only when mods are
# present. The managed parts of BepInEx (BepInEx/core) are cross-platform,
# so a Windows BepInEx install or mod-manager profile works as-is; only this
# small library differs. "<url> <sha256> <member in zip>"
DOORSTOP4="https://github.com/BepInEx/BepInEx/releases/download/v5.4.23.5/BepInEx_linux_x64_5.4.23.5.zip e538560be65739f562519ab518a75f9c65b3f57f87457403ae7cde683c12dab7 libdoorstop.so"
DOORSTOP3="https://github.com/BepInEx/BepInEx/releases/download/v5.4.21/BepInEx_unix_5.4.21.0.zip 8e5cec2cda757e5ebffc59d8833379776510c364111b8f5ec0f7c3ba6a6953cf doorstop_libs/libdoorstop_x64.so"
