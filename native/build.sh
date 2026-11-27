#!/usr/bin/env bash
# Rebuilds native/prebuilt/libMaskedOcclusionCullingNative.so from source.
# End users never need to run this: the prebuilt library is shipped.
# Requires: g++, curl, tar.
set -euo pipefail

MOC_COMMIT=1fd7974456cffa481a1a534328a1d02523d19ce8
MOC_SHA256=4460a68eb3133ffb1c9a8812c24505aa76a42f7df97afaf851789f5bd1cd5fa0

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

curl -fsSL -o "$work/moc.tar.gz" \
    "https://github.com/GameTechDev/MaskedOcclusionCulling/archive/$MOC_COMMIT.tar.gz"
echo "$MOC_SHA256  $work/moc.tar.gz" | sha256sum -c --quiet
tar -xzf "$work/moc.tar.gz" -C "$work"
src="$work/MaskedOcclusionCulling-$MOC_COMMIT"

CXX=${CXX:-g++}
common=(-O2 -fPIC -std=c++14 -fvisibility=hidden -DNDEBUG -I"$src" -include "$here/gcc_compat.h" -w)
$CXX "${common[@]}" -msse4.1 -c "$src/MaskedOcclusionCulling.cpp" -o "$work/moc.o"
$CXX "${common[@]}" -mavx2 -mfma -mbmi -mbmi2 -mlzcnt -mpopcnt -c "$src/MaskedOcclusionCullingAVX2.cpp" -o "$work/avx2.o"
$CXX "${common[@]}" -DUSE_AVX512=1 -mavx512f -mavx512bw -mavx512dq -mavx512vl -mavx2 -mfma -mbmi -mbmi2 -mlzcnt -mpopcnt \
    -c "$src/MaskedOcclusionCullingAVX512.cpp" -o "$work/avx512.o"
$CXX "${common[@]}" -msse4.1 -c "$here/moc_capi.cpp" -o "$work/capi.o"

mkdir -p "$here/prebuilt"
$CXX -shared -o "$here/prebuilt/libMaskedOcclusionCullingNative.so" \
    "$work/moc.o" "$work/avx2.o" "$work/avx512.o" "$work/capi.o" \
    -static-libgcc -Wl,--as-needed -Wl,-z,noexecstack -s
cp "$src/license.txt" "$here/LICENSE-MaskedOcclusionCulling.txt"
echo "built $here/prebuilt/libMaskedOcclusionCullingNative.so"
