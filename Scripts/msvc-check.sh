#!/bin/bash
# Vitre on gnustep/tools-windows-msvc's GNUstep: GNUstep's XCTest built
# (with .github/xctest-patches) and installed into it, then make, make
# check, and the Showcase run with the theme, its windows written to out/. Run from MSYS's shell in the
# repository's root, with Windows' Clang and the toolchain's bin on PATH and
# GNUSTEP_ROOT naming the toolchain (C:\GNUstep\x64\Release), as CI does.
set -eo pipefail
root=$(cygpath -u "${GNUSTEP_ROOT:?GNUSTEP_ROOT names the toolchain}")
makefiles=$("$root/bin/gnustep-config" --variable=GNUSTEP_MAKEFILES)
. "$makefiles/GNUstep.sh"
set -u

xctest=${RUNNER_TEMP:-/tmp}/xctest
rm -rf "$xctest"
git clone -q https://github.com/gnustep/tools-xctest "$xctest"
git -C "$xctest" checkout -q "${XCTEST_COMMIT:-master}"
git -C "$xctest" apply "$PWD/.github/xctest-patches/catch-and-finally-apart.patch"
make -C "$xctest" -j"$(nproc)"
make -C "$xctest" install

make -j"$(nproc)"
make check
make -C Showcase -j"$(nproc)"
mkdir -p out
timeout 300 ./Showcase/Showcase.app/Showcase.exe \
  -GSTheme "$(cygpath -w "$PWD/Vitre.theme")" \
  -VitreSnapshot "$(cygpath -w "$PWD/out/showcase.png")"
test -s out/showcase.png && test -s out/showcase-views.png
